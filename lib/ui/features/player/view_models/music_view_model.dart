import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../data/services/audio_player_service.dart';
import '../../../../data/services/download_integration_service.dart';
import '../../../../data/services/library_storage_service.dart';
import '../../../../data/services/local_music_service.dart';
import '../../../../data/services/lyrics_service.dart';
import '../../../../data/services/online_music_service.dart';
import '../../../../domain/models/playlist.dart';
import '../../../../domain/models/track.dart';
import '../../../core/theme/cyber_theme.dart';

enum PlayerRepeatMode { off, all, one }

class MusicViewModel extends ChangeNotifier {
  MusicViewModel({
    required this._localService,
    required this._onlineService,
    required this._audioService,
    required this._libraryService,
    required this._lyricsService,
    required this._downloadService,
  });

  static const _modePrefKey = 'neon_pulse_mode';
  static const _themePrefKey = 'miraveroplay_theme_v3';
  static const _playerStylePrefKey = 'neon_pulse_player_style';
  static const _pauseBtKey = 'neon_pulse_pause_bt';
  static const _audioQualityKey = 'neon_pulse_audio_quality';
  static const _audioOutputKey = 'neon_pulse_audio_output';
  static const _downloadServerKey = 'miraveroplay_download_server_url';
  static const _offlineSortPrefKey = 'miraveroplay_offline_sort';

  final LocalMusicService _localService;
  final OnlineMusicService _onlineService;
  final AudioPlayerService _audioService;
  final LibraryStorageService _libraryService;
  final LyricsService _lyricsService;
  final DownloadIntegrationService _downloadService;

  int _navIndex = 0;
  int get navIndex => _navIndex;

  AppThemePreset _themePreset = AppThemePreset.miraveroplay;
  AppThemePreset get themePreset => _themePreset;

  PlayerVisualStyle _playerStyle = PlayerVisualStyle.neonCard;
  PlayerVisualStyle get playerStyle => _playerStyle;

  bool _pauseOnBluetoothDisconnect = true;
  bool get pauseOnBluetoothDisconnect => _pauseOnBluetoothDisconnect;

  String _audioQuality = 'Alta (256 kbps)';
  String get audioQuality => _audioQuality;

  String _selectedAudioOutput = 'Este dispositivo';
  String get selectedAudioOutput => _selectedAudioOutput;

  double _volume = 1.0;
  double get volume => _volume;

  String _downloadServerUrl = DownloadIntegrationService.defaultServerUrl;
  String get downloadServerUrl => _downloadServerUrl;

  final Set<String> _downloadingTrackIds = {};
  bool isDownloading(String trackId) => _downloadingTrackIds.contains(trackId);

  bool isDownloadedOffline(Track track) {
    if (track.isOffline) return true;
    final targetKeys = LocalMusicService.buildCanonicalKeysForTrack(track);
    return _offlineTracks.any((t) {
      if (track.youtubeId != null && t.youtubeId == track.youtubeId) {
        return true;
      }
      if (t.title.toLowerCase() == track.title.toLowerCase()) {
        return true;
      }
      final tKeys = LocalMusicService.buildCanonicalKeysForTrack(t);
      return targetKeys.any(tKeys.contains);
    });
  }

  PlaybackMode _mode = PlaybackMode.offline;
  PlaybackMode get mode => _mode;

  OnlineProvider _onlineProvider = OnlineProvider.youtube;
  OnlineProvider get onlineProvider => _onlineProvider;

  List<Track> _offlineTracks = [];
  List<Track> get offlineTracks => List.unmodifiable(_offlineTracks);

  OfflineSortOrder _offlineSortOrder = OfflineSortOrder.newest;
  OfflineSortOrder get offlineSortOrder => _offlineSortOrder;

  String _offlineFilter = '';
  String get offlineFilter => _offlineFilter;

  List<Track> get sortedOfflineTracks {
    final copy = List<Track>.from(_offlineTracks);
    switch (_offlineSortOrder) {
      case OfflineSortOrder.newest:
        // Mantém a ordem natural (mais recentes primeiro), desempatando por addedAtMs quando disponível
        return copy;
      case OfflineSortOrder.oldest:
        return copy.reversed.toList();
      case OfflineSortOrder.titleAsc:
        copy.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
        return copy;
      case OfflineSortOrder.titleDesc:
        copy.sort(
          (a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()),
        );
        return copy;
      case OfflineSortOrder.artistAsc:
        copy.sort((a, b) {
          final cmp = a.artist.toLowerCase().compareTo(b.artist.toLowerCase());
          if (cmp != 0) return cmp;
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        });
        return copy;
      case OfflineSortOrder.albumAsc:
        copy.sort((a, b) {
          final cmp = a.album.toLowerCase().compareTo(b.album.toLowerCase());
          if (cmp != 0) return cmp;
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        });
        return copy;
    }
  }

  List<Track> get filteredOfflineTracks {
    final base = sortedOfflineTracks;
    if (_offlineFilter.trim().isEmpty) return base;
    final q = _offlineFilter.toLowerCase();
    return base
        .where(
          (t) =>
              t.title.toLowerCase().contains(q) ||
              t.artist.toLowerCase().contains(q) ||
              t.album.toLowerCase().contains(q),
        )
        .toList();
  }

  List<Track> get allSelectableTracksForPlaylist {
    final seenIds = <String>{};
    final seenCanonical = <String>{};
    final merged = <Track>[];

    void addAllUnique(Iterable<Track> items) {
      for (final t in items) {
        if (seenIds.contains(t.id)) continue;
        final keys = LocalMusicService.buildCanonicalKeysForTrack(t);
        if (keys.isNotEmpty && keys.any(seenCanonical.contains)) continue;
        seenIds.add(t.id);
        seenCanonical.addAll(keys);
        merged.add(t);
      }
    }

    addAllUnique(sortedOfflineTracks);
    addAllUnique(_favoriteTracks);
    addAllUnique(_listenLaterTracks);
    addAllUnique(_recentTracks);
    addAllUnique(_onlineResults);
    return merged;
  }

  List<Track> _onlineResults = [];
  List<Track> get onlineResults => List.unmodifiable(_onlineResults);

  List<MusicPlaylist> _playlists = [];
  List<MusicPlaylist> get playlists => List.unmodifiable(_playlists);

  List<Track> _listenLaterTracks = [];
  List<Track> get listenLaterTracks => List.unmodifiable(_listenLaterTracks);

  List<Track> _favoriteTracks = [];
  List<Track> get favoriteTracks => List.unmodifiable(_favoriteTracks);

  List<Track> _recentTracks = [];
  List<Track> get recentTracks => List.unmodifiable(_recentTracks);

  List<Track> _queue = [];
  List<Track> get queue => List.unmodifiable(_queue);

  Track? _currentTrack;
  Track? get currentTrack => _currentTrack;

  bool _isPlaying = false;
  bool get isPlaying => _isPlaying;

  bool _isLoadingTrack = false;
  bool get isLoadingTrack => _isLoadingTrack;

  bool _isSearching = false;
  bool get isSearching => _isSearching;

  bool _isImporting = false;
  bool get isImporting => _isImporting;

  bool _isShuffle = false;
  bool get isShuffle => _isShuffle;

  PlayerRepeatMode _repeatMode = PlayerRepeatMode.off;
  PlayerRepeatMode get repeatMode => _repeatMode;

  double _playbackSpeed = 1.0;
  double get playbackSpeed => _playbackSpeed;

  Duration _position = Duration.zero;
  Duration get position => _position;

  Duration _duration = Duration.zero;
  Duration get duration => _duration;

  Duration? _sleepTimerRemaining;
  Duration? get sleepTimerRemaining => _sleepTimerRemaining;
  Timer? _sleepTimer;

  String? _currentLyrics;
  String? get currentLyrics => _currentLyrics;
  List<LrcLine> _currentSyncedLyrics = const [];
  List<LrcLine> get currentSyncedLyrics => _currentSyncedLyrics;

  int get activeLyricIndex {
    if (_currentSyncedLyrics.isEmpty) return -1;
    var active = 0;
    for (var i = 0; i < _currentSyncedLyrics.length; i++) {
      if (_position >= _currentSyncedLyrics[i].timestamp) {
        active = i;
      } else {
        break;
      }
    }
    return active;
  }
  bool _isLoadingLyrics = false;
  bool get isLoadingLyrics => _isLoadingLyrics;

  bool _showYouTubeVideo = false;
  bool get showYouTubeVideo => _showYouTubeVideo && isUsingYouTubeEmbed;
  bool _embedFallbackAttempted = false;
  int _playRequestId = 0;
  bool _isAutoAdvancing = false;

  ActivePlaybackEngine get activeEngine => _audioService.activeEngine;
  bool get isUsingYouTubeEmbed => _audioService.isUsingYouTubeEmbed;

  Widget? buildYouTubeHostWidget() => _audioService.buildYouTubeHostWidget();

  Future<void> toggleYouTubeVideo() async {
    final track = _currentTrack;
    if (track == null || track.youtubeId == null || track.youtubeId!.isEmpty) {
      return;
    }

    if (isUsingYouTubeEmbed) {
      _showYouTubeVideo = !_showYouTubeVideo;
      notifyListeners();
      return;
    }

    // Estava tocando via Servidor PC / áudio nativo -> troca suavemente para o vídeo YouTube no mesmo segundo!
    final resumeAt = _position;
    if (_audioService.isYouTubeEmbedSupported) {
      await _audioService.pause();
      _isLoadingTrack = true;
      _showYouTubeVideo = true;
      notifyListeners();
      try {
        await _audioService.playYouTubeEmbed(track.youtubeId!);
        if (resumeAt > const Duration(seconds: 2)) {
          await Future<void>.delayed(const Duration(milliseconds: 600));
          await _audioService.seek(resumeAt);
        }
      } catch (e) {
        _showYouTubeVideo = false;
        _errorMessage = 'Não foi possível abrir o modo vídeo agora: $e';
      } finally {
        _isLoadingTrack = false;
        notifyListeners();
      }
    }
  }

  void setShowYouTubeVideo(bool value) {
    if (_showYouTubeVideo == value) return;
    _showYouTubeVideo = value;
    notifyListeners();
  }

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _statusMessage;
  String? get statusMessage => _statusMessage;

  final List<StreamSubscription<dynamic>> _subscriptions = [];

  bool isFavorite(String trackId) =>
      _favoriteTracks.any((t) => t.id == trackId);

  bool isSavedForLater(String trackId) =>
      _listenLaterTracks.any((t) => t.id == trackId);

  Future<void> init() async {
    await _audioService.init(
      onBecomingNoisy: () {
        if (_pauseOnBluetoothDisconnect && _isPlaying) {
          _audioService.pause();
          _statusMessage = 'Bluetooth desconectado — reprodução pausada.';
          notifyListeners();
        }
      },
    );

    final prefs = await SharedPreferences.getInstance();
    final savedMode = prefs.getString(_modePrefKey);
    if (savedMode == PlaybackMode.online.name) {
      _mode = PlaybackMode.online;
    }

    final savedTheme = prefs.getString(_themePrefKey);
    if (savedTheme != null) {
      _themePreset = AppThemePreset.values.firstWhere(
        (e) => e.name == savedTheme,
        orElse: () => AppThemePreset.miraveroplay,
      );
    }

    final savedStyle = prefs.getString(_playerStylePrefKey);
    if (savedStyle != null) {
      _playerStyle = PlayerVisualStyle.values.firstWhere(
        (e) => e.name == savedStyle,
        orElse: () => PlayerVisualStyle.neonCard,
      );
    }

    _pauseOnBluetoothDisconnect = prefs.getBool(_pauseBtKey) ?? true;
    _audioQuality = prefs.getString(_audioQualityKey) ?? 'Alta (256 kbps)';
    _selectedAudioOutput =
        prefs.getString(_audioOutputKey) ?? 'Este dispositivo';
    final savedServer = prefs.getString(_downloadServerKey);
    if (!kIsWeb &&
        (savedServer == null ||
            savedServer.trim().isEmpty ||
            savedServer.trim() == 'http://127.0.0.1:8000' ||
            savedServer.trim() == 'http://192.168.0.155:8000')) {
      _downloadServerUrl = DownloadIntegrationService.defaultServerUrl;
      await prefs.setString(_downloadServerKey, _downloadServerUrl);
    } else {
      _downloadServerUrl =
          savedServer ?? DownloadIntegrationService.defaultServerUrl;
    }

    final savedSort = prefs.getString(_offlineSortPrefKey);
    if (savedSort != null) {
      _offlineSortOrder = OfflineSortOrder.values.firstWhere(
        (e) => e.name == savedSort,
        orElse: () => OfflineSortOrder.newest,
      );
    }

    _offlineTracks = await _localService.loadSavedTracks();
    _playlists = await _libraryService.loadPlaylists();
    _listenLaterTracks = await _libraryService.loadListenLater();
    _favoriteTracks = await _libraryService.loadFavorites();
    _recentTracks = await _libraryService.loadRecent();

    await _repairSavedCollectionsMetadata();

    // Na Web, arquivos locais importados ficam só na memória da sessão:
    // remove entradas locais antigas sem bytes para evitar erro ao clicar após F5.
    if (kIsWeb) {
      _recentTracks =
          _recentTracks.where((t) => !t.isOffline || t.webBytes != null).toList();
      _favoriteTracks = _favoriteTracks
          .where((t) => !t.isOffline || t.webBytes != null)
          .toList();
      _listenLaterTracks = _listenLaterTracks
          .where((t) => !t.isOffline || t.webBytes != null)
          .toList();
      _playlists = _playlists
          .map(
            (p) => p.copyWith(
              tracks: p.tracks
                  .where((t) => !t.isOffline || t.webBytes != null)
                  .toList(),
            ),
          )
          .toList();
    }

    _subscriptions.add(
      _audioService.positionStream.listen((pos) {
        _position = pos;
        notifyListeners();
      }),
    );

    _subscriptions.add(
      _audioService.durationStream.listen((dur) {
        if (dur != null) {
          _duration = dur;
          notifyListeners();
        }
      }),
    );

    _subscriptions.add(
      _audioService.playingStream.listen((playing) {
        _isPlaying = playing;
        notifyListeners();
      }),
    );

    _subscriptions.add(
      _audioService.completedStream.listen((_) {
        _handleTrackCompleted();
      }),
    );

    _subscriptions.add(
      _audioService.youtubeErrorStream.listen((code) {
        _handleYouTubeEmbedError(code);
      }),
    );

    _subscriptions.add(
      _audioService.playbackErrorStream.listen((err) {
        _handleNativePlaybackError(err);
      }),
    );

    notifyListeners();
  }

  void setNavIndex(int index) {
    if (_navIndex == index) return;
    _navIndex = index;
    notifyListeners();
  }

  Future<void> setThemePreset(AppThemePreset preset) async {
    if (_themePreset == preset) return;
    _themePreset = preset;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themePrefKey, preset.name);
  }

  Future<void> setPlayerStyle(PlayerVisualStyle style) async {
    if (_playerStyle == style) return;
    _playerStyle = style;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_playerStylePrefKey, style.name);
  }

  Future<void> setPauseOnBluetoothDisconnect(bool enabled) async {
    _pauseOnBluetoothDisconnect = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_pauseBtKey, enabled);
  }

  Future<void> setAudioQuality(String quality) async {
    _audioQuality = quality;
    _statusMessage = 'Qualidade de áudio: $quality';
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_audioQualityKey, quality);
  }

  Future<void> selectAudioOutput(String deviceName) async {
    _selectedAudioOutput = deviceName;
    _statusMessage = 'Saída de áudio: $deviceName';
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_audioOutputKey, deviceName);
  }

  Future<void> setVolume(double value) async {
    _volume = value.clamp(0.0, 1.0);
    await _audioService.setVolume(_volume);
    notifyListeners();
  }

  Future<void> clearRecentHistory() async {
    _recentTracks = [];
    await _libraryService.saveRecent([]);
    _statusMessage = 'Histórico recente limpo!';
    notifyListeners();
  }

  Future<void> setDownloadServerUrl(String url) async {
    final clean = url.trim().isEmpty
        ? DownloadIntegrationService.defaultServerUrl
        : url.trim();
    _downloadServerUrl = clean;
    _statusMessage = 'Servidor de download salvo: $clean';
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_downloadServerKey, clean);
  }

  Future<bool> testDownloadServerConnection() async {
    final ok = await _downloadService.testConnection(_downloadServerUrl);
    if (ok) {
      _statusMessage = 'Servidor site-baixar-musica conectado com sucesso!';
    } else {
      _errorMessage =
          'Não foi possível conectar em $_downloadServerUrl. Verifique se o site-baixar-musica (iniciar.bat) está rodando.';
    }
    notifyListeners();
    return ok;
  }

  Future<void> downloadTrackToOffline(Track track) async {
    if (track.isOffline || isDownloadedOffline(track)) {
      _statusMessage = '"${track.title}" já está salva na sua biblioteca Offline!';
      notifyListeners();
      return;
    }
    if (_downloadingTrackIds.contains(track.id)) return;

    _downloadingTrackIds.add(track.id);
    _errorMessage = null;
    _statusMessage = 'Baixando "${track.title}" (MP3 + capa + letra)...';
    notifyListeners();

    try {
      final offlineTrack =
          await _downloadService.downloadAudioWithCoverAndLyrics(
        sourceTrack: track,
        serverUrl: _downloadServerUrl,
      );

      _offlineTracks = [offlineTrack, ..._offlineTracks];
      await _localService.saveTracks(_offlineTracks);

      final hasLyrics = offlineTrack.embeddedLyrics != null &&
          offlineTrack.embeddedLyrics!.isNotEmpty;
      _statusMessage = hasLyrics
          ? '"${track.title}" salva no Offline (MP3 + capa + letra)!'
          : '"${track.title}" salva no Offline (MP3 + capa)!';
    } catch (e) {
      _errorMessage =
          'Erro ao baixar "${track.title}": $e\n(Verifique se o servidor site-baixar-musica está rodando em $_downloadServerUrl)';
    } finally {
      _downloadingTrackIds.remove(track.id);
      notifyListeners();
    }
  }

  Future<void> setMode(PlaybackMode newMode) async {
    if (_mode == newMode) return;
    _mode = newMode;
    _errorMessage = null;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_modePrefKey, newMode.name);
  }

  void setOnlineProvider(OnlineProvider provider) {
    if (_onlineProvider == provider) return;
    _onlineProvider = provider;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> setOfflineSortOrder(OfflineSortOrder order) async {
    if (_offlineSortOrder == order) return;
    _offlineSortOrder = order;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_offlineSortPrefKey, order.name);
  }

  Future<void> _repairSavedCollectionsMetadata() async {
    // Mapeia chaves canônicas das músicas offline válidas para religar referências caso
    // alguma cópia duplicada com prefixo numérico tenha sido limpa.
    final offlineByKey = <String, Track>{};
    for (final t in _offlineTracks) {
      for (final k in LocalMusicService.buildCanonicalKeysForTrack(t)) {
        offlineByKey.putIfAbsent(k, () => t);
      }
    }

    Track repairOne(Track item, void Function() markDirty) {
      var fixed = LocalMusicService.repairTrackMetadata(item);
      if (fixed.title != item.title || fixed.artist != item.artist) {
        markDirty();
      }
      if (fixed.isOffline && !kIsWeb) {
        final keys = LocalMusicService.buildCanonicalKeysForTrack(fixed);
        for (final k in keys) {
          final canonical = offlineByKey[k];
          if (canonical != null && canonical.localPath != fixed.localPath) {
            fixed = fixed.copyWith(
              localPath: canonical.localPath,
              artworkPath: fixed.artworkPath ?? canonical.artworkPath,
            );
            markDirty();
            break;
          }
        }
      }
      return fixed;
    }

    bool playlistsDirty = false;
    _playlists = _playlists.map((pl) {
      final updatedTracks = pl.tracks
          .map((t) => repairOne(t, () => playlistsDirty = true))
          .toList();
      return pl.copyWith(tracks: updatedTracks);
    }).toList();
    if (playlistsDirty) {
      await _libraryService.savePlaylists(_playlists);
    }

    bool laterDirty = false;
    _listenLaterTracks = _listenLaterTracks
        .map((t) => repairOne(t, () => laterDirty = true))
        .toList();
    if (laterDirty) {
      await _libraryService.saveListenLater(_listenLaterTracks);
    }

    bool favDirty = false;
    _favoriteTracks = _favoriteTracks
        .map((t) => repairOne(t, () => favDirty = true))
        .toList();
    if (favDirty) {
      await _libraryService.saveFavorites(_favoriteTracks);
    }

    bool recentDirty = false;
    _recentTracks = _recentTracks
        .map((t) => repairOne(t, () => recentDirty = true))
        .toList();
    if (recentDirty) {
      await _libraryService.saveRecent(_recentTracks);
    }
  }

  void setOfflineFilter(String query) {
    _offlineFilter = query;
    notifyListeners();
  }

  void clearMessages() {
    _errorMessage = null;
    _statusMessage = null;
    notifyListeners();
  }

  // ---------- OFFLINE ----------

  Future<void> importOfflineMusic() async {
    _isImporting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _localService.pickAndImportAudioFiles(
        existingTracks: _offlineTracks,
      );
      if (result.canceled) {
        return;
      }

      if (result.imported.isNotEmpty) {
        _offlineTracks = [...result.imported, ..._offlineTracks];
        await _localService.saveTracks(_offlineTracks);
        final countLabel =
            '${result.imported.length} ${result.imported.length == 1 ? "nova música importada" : "novas músicas importadas"}';
        if (result.skippedDuplicates > 0) {
          final dupLabel =
              '${result.skippedDuplicates} ${result.skippedDuplicates == 1 ? "duplicada ignorada" : "duplicadas ignoradas"}';
          _statusMessage = '$countLabel ($dupLabel)!';
        } else {
          _statusMessage = '$countLabel para o modo Offline!';
        }
      } else if (result.skippedDuplicates > 0) {
        _statusMessage = result.skippedDuplicates == 1
            ? 'Essa música já está na sua biblioteca (duplicada ignorada).'
            : 'Todas as ${result.skippedDuplicates} músicas selecionadas já estavam na sua biblioteca (nenhuma duplicada importada).';
      }
    } catch (e) {
      _errorMessage = 'Erro ao importar músicas: $e';
    } finally {
      _isImporting = false;
      notifyListeners();
    }
  }

  Future<void> removeOfflineTrack(Track track) async {
    await _localService.deleteLocalTrack(track);
    _offlineTracks = _offlineTracks.where((t) => t.id != track.id).toList();
    await _localService.saveTracks(_offlineTracks);

    if (_currentTrack?.id == track.id) {
      await _audioService.stop();
      _currentTrack = null;
      _position = Duration.zero;
      _duration = Duration.zero;
    }

    notifyListeners();
  }

  // ---------- ONLINE ----------

  Future<void> searchOnline(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    _isSearching = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (_onlineProvider == OnlineProvider.youtube) {
        _onlineResults = await _onlineService.searchYouTube(trimmed);
      } else {
        _onlineResults = await _onlineService.searchSpotifyStyle(trimmed);
      }

      if (_onlineResults.isEmpty) {
        _errorMessage = 'Nenhuma música encontrada para "$trimmed".';
      }
    } catch (e) {
      _errorMessage = 'Falha na busca online: $e';
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  // ---------- PLAYLISTS & OUVIR DEPOIS & FAVORITOS ----------

  Future<void> createPlaylist(String name, int accentHex) async {
    final clean = name.trim();
    if (clean.isEmpty) return;

    final playlist = MusicPlaylist(
      id: 'pl_${DateTime.now().microsecondsSinceEpoch}',
      name: clean,
      tracks: const [],
      accentHex: accentHex,
      createdAt: DateTime.now(),
    );

    _playlists = [playlist, ..._playlists];
    await _libraryService.savePlaylists(_playlists);
    _statusMessage = 'Playlist "$clean" criada!';
    notifyListeners();
  }

  Future<void> deletePlaylist(String playlistId) async {
    _playlists = _playlists.where((p) => p.id != playlistId).toList();
    await _libraryService.savePlaylists(_playlists);
    _statusMessage = 'Playlist removida.';
    notifyListeners();
  }

  bool isTrackInPlaylist(MusicPlaylist playlist, Track track) {
    if (playlist.tracks.any((t) => t.id == track.id)) return true;
    final targetKeys = LocalMusicService.buildCanonicalKeysForTrack(track);
    if (targetKeys.isEmpty) return false;
    return playlist.tracks.any(
      (t) => LocalMusicService.buildCanonicalKeysForTrack(t)
          .any(targetKeys.contains),
    );
  }

  Future<void> addTrackToPlaylist(String playlistId, Track track) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx == -1) return;

    final playlist = _playlists[idx];
    if (isTrackInPlaylist(playlist, track)) {
      _statusMessage = 'Essa música já está em "${playlist.name}".';
      notifyListeners();
      return;
    }

    final updated = playlist.copyWith(tracks: [...playlist.tracks, track]);
    _playlists = List<MusicPlaylist>.from(_playlists)..[idx] = updated;
    await _libraryService.savePlaylists(_playlists);
    _statusMessage = 'Adicionada à playlist "${playlist.name}"!';
    notifyListeners();
  }

  Future<void> removeTrackFromPlaylist(String playlistId, String trackId) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx == -1) return;

    final playlist = _playlists[idx];
    final updated = playlist.copyWith(
      tracks: playlist.tracks.where((t) => t.id != trackId).toList(),
    );
    _playlists = List<MusicPlaylist>.from(_playlists)..[idx] = updated;
    await _libraryService.savePlaylists(_playlists);
    notifyListeners();
  }

  Future<void> toggleListenLater(Track track) async {
    final exists = isSavedForLater(track.id);
    if (exists) {
      _listenLaterTracks =
          _listenLaterTracks.where((t) => t.id != track.id).toList();
      _statusMessage = 'Removida de "Ouvir Depois".';
    } else {
      _listenLaterTracks = [track, ..._listenLaterTracks];
      _statusMessage = 'Salva em "Ouvir Depois"!';
    }
    await _libraryService.saveListenLater(_listenLaterTracks);
    notifyListeners();
  }

  Future<void> toggleFavorite(Track track) async {
    final exists = isFavorite(track.id);
    if (exists) {
      _favoriteTracks =
          _favoriteTracks.where((t) => t.id != track.id).toList();
      _statusMessage = 'Removida das Favoritas.';
    } else {
      _favoriteTracks = [
        track.copyWith(isFavorite: true),
        ..._favoriteTracks,
      ];
      _statusMessage = 'Adicionada às Favoritas!';
    }
    await _libraryService.saveFavorites(_favoriteTracks);
    notifyListeners();
  }

  // ---------- FILA & REPRODUÇÃO ----------

  void addToQueue(Track track) {
    if (_queue.any((t) => t.id == track.id)) {
      _statusMessage = 'Já está na fila de reprodução.';
    } else {
      _queue = [..._queue, track];
      _statusMessage = '"${track.title}" adicionada à fila!';
    }
    notifyListeners();
  }

  void playNextInQueue(Track track) {
    final updated = _queue.where((t) => t.id != track.id).toList();
    if (_currentTrack == null) {
      updated.insert(0, track);
    } else {
      final currentIdx = updated.indexWhere((t) => t.id == _currentTrack!.id);
      updated.insert(currentIdx == -1 ? 0 : currentIdx + 1, track);
    }
    _queue = updated;
    _statusMessage = '"${track.title}" vai tocar a seguir!';
    notifyListeners();
  }

  void removeFromQueue(String trackId) {
    if (_currentTrack?.id == trackId) return;
    _queue = _queue.where((t) => t.id != trackId).toList();
    notifyListeners();
  }

  Future<void> playTrack(
    Track track, {
    List<Track>? contextQueue,
    bool autoAdvance = false,
    int remainingSkips = 0,
  }) async {
    if (_mode == PlaybackMode.offline && !track.isOffline) {
      _errorMessage =
          'Você está no Modo Offline. Alterne para ONLINE no topo para ouvir esta faixa em streaming.';
      notifyListeners();
      return;
    }

    if (contextQueue != null && contextQueue.isNotEmpty) {
      _queue = List<Track>.from(contextQueue);
    } else if (!_queue.any((t) => t.id == track.id)) {
      _queue = [track];
    }

    final requestId = ++_playRequestId;
    _currentTrack = track;
    _position = Duration.zero;
    _duration = track.duration;
    _isLoadingTrack = true;
    _currentLyrics = null;
    _currentSyncedLyrics = const [];
    _errorMessage = null;
    _embedFallbackAttempted = false;
    notifyListeners();

    await _recordRecent(track);
    if (requestId != _playRequestId) return;

    Future<void> startSelectedEngine() async {
      if (track.isOffline) {
        _showYouTubeVideo = false;
        await _audioService.playLocalTrack(track);
      } else if (kIsWeb) {
        final stream = await _onlineService.getAudioStream(track);
        if (requestId != _playRequestId) return;
        await _audioService.playResolvedStream(stream);
      } else {
        // MODO HÍBRIDO (iOS/Mobile):
        // 1) Tenta servidor PC (site-baixar-musica) no Wi-Fi -> áudio nativo com tela bloqueada!
        // 2) Se fora de casa (4G/5G) ou PC desligado -> Player Oficial do YouTube (sem corte 403!)
        final videoId = await _onlineService.resolveVideoId(track);
        if (requestId != _playRequestId) return;
        bool playedViaPc = false;

        final pcStreamUrl = await _onlineService.checkPcServerStreamUrl(
          serverUrl: _downloadServerUrl,
          videoId: videoId,
        );
        if (requestId != _playRequestId) return;
        if (pcStreamUrl != null) {
          try {
            _showYouTubeVideo = false;
            await _audioService.playPcServerStream(pcStreamUrl);
            playedViaPc = true;
          } catch (_) {
            playedViaPc = false;
          }
        }

        if (!playedViaPc && requestId == _playRequestId) {
          if (_audioService.isYouTubeEmbedSupported) {
            await _audioService.playYouTubeEmbed(videoId);
          } else {
            final stream = await _onlineService.getAudioStream(track);
            if (requestId != _playRequestId) return;
            await _audioService.playResolvedStream(stream);
          }
        }
      }
    }

    try {
      try {
        await startSelectedEngine();
      } catch (firstErr) {
        if (requestId != _playRequestId) return;
        final msg = firstErr.toString().toLowerCase();
        final isInterrupted =
            msg.contains('interrupted') || msg.contains('aborted');
        if (isInterrupted) return;
        // Retry once after brief pause (handles transient Bluetooth route/session switches)
        await Future<void>.delayed(const Duration(milliseconds: 350));
        if (requestId != _playRequestId) return;
        await startSelectedEngine();
      }

      if (requestId != _playRequestId) return;
      if (_playbackSpeed != 1.0) {
        await _audioService.setSpeed(_playbackSpeed);
      }
    } catch (e) {
      if (requestId != _playRequestId) return;
      final msg = e.toString().toLowerCase();
      if (msg.contains('interrupted') || msg.contains('aborted')) {
        return;
      }
      if (autoAdvance && remainingSkips > 0 && _queue.length > 1) {
        _isLoadingTrack = false;
        notifyListeners();
        await playNext(
          autoAdvance: true,
          remainingSkips: remainingSkips - 1,
        );
        return;
      }
      _errorMessage = 'Não foi possível reproduzir "${track.title}": $e';
    } finally {
      if (requestId == _playRequestId) {
        _isLoadingTrack = false;
        notifyListeners();
      }
    }
  }

  Future<void> _recordRecent(Track track) async {
    final without = _recentTracks.where((t) => t.id != track.id).toList();
    _recentTracks = [track, ...without].take(20).toList();
    await _libraryService.saveRecent(_recentTracks);
  }

  Future<void> togglePlayPause() async {
    if (_currentTrack == null) return;
    if (_isPlaying) {
      await _audioService.pause();
    } else {
      await _audioService.resume();
    }
  }

  Future<void> seek(Duration position) => _audioService.seek(position);

  Future<void> setPlaybackSpeed(double speed) async {
    _playbackSpeed = speed;
    await _audioService.setSpeed(speed);
    _statusMessage = 'Velocidade ajustada para ${speed}x';
    notifyListeners();
  }

  void toggleShuffle() {
    _isShuffle = !_isShuffle;
    notifyListeners();
  }

  void cycleRepeatMode() {
    _repeatMode = switch (_repeatMode) {
      PlayerRepeatMode.off => PlayerRepeatMode.all,
      PlayerRepeatMode.all => PlayerRepeatMode.one,
      PlayerRepeatMode.one => PlayerRepeatMode.off,
    };
    notifyListeners();
  }

  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepTimerRemaining = duration;

    if (duration == null) {
      _statusMessage = 'Sleep Timer desativado.';
      notifyListeners();
      return;
    }

    _statusMessage = 'Sleep Timer ativado: ${duration.inMinutes} min.';
    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_sleepTimerRemaining == null) {
        timer.cancel();
        return;
      }
      final next = _sleepTimerRemaining! - const Duration(seconds: 1);
      if (next <= Duration.zero) {
        timer.cancel();
        _sleepTimer = null;
        _sleepTimerRemaining = null;
        _audioService.pause();
        _statusMessage = 'Sleep Timer finalizado — música pausada.';
      } else {
        _sleepTimerRemaining = next;
      }
      notifyListeners();
    });
    notifyListeners();
  }

  Future<void> loadLyricsForCurrentTrack() async {
    final track = _currentTrack;
    if (track == null || _isLoadingLyrics) return;

    if (track.embeddedLyrics != null && track.embeddedLyrics!.isNotEmpty) {
      _currentLyrics = track.embeddedLyrics;
      _currentSyncedLyrics = LyricsService.parseLrcLines(track.embeddedLyrics!);
      notifyListeners();
      return;
    }

    _isLoadingLyrics = true;
    notifyListeners();

    try {
      final result = await _lyricsService.fetchLyricsDetailed(
        title: track.title,
        artist: track.artist,
      );
      // Ignora resposta atrasada caso o usuário já tenha trocado de música
      if (_currentTrack?.id != track.id) return;
      if (result != null) {
        _currentLyrics = result.plainText;
        _currentSyncedLyrics = result.syncedLines;
      } else {
        _currentLyrics = 'Letra não encontrada para "${track.title}".';
        _currentSyncedLyrics = const [];
      }
    } finally {
      if (_currentTrack?.id == track.id) {
        _isLoadingLyrics = false;
        notifyListeners();
      }
    }
  }

  Future<void> playNext({
    bool autoAdvance = false,
    int? remainingSkips,
  }) async {
    if (_queue.isEmpty || _currentTrack == null) return;

    final skips = remainingSkips ??
        (autoAdvance ? min(_queue.length - 1, 5) : 0);

    if (_isShuffle && _queue.length > 1) {
      final random = Random();
      Track nextTrack;
      do {
        nextTrack = _queue[random.nextInt(_queue.length)];
      } while (nextTrack.id == _currentTrack!.id);
      await playTrack(
        nextTrack,
        autoAdvance: autoAdvance,
        remainingSkips: skips,
      );
      return;
    }

    final idx = _queue.indexWhere((t) => t.id == _currentTrack!.id);
    if (idx == _queue.length - 1 && _repeatMode == PlayerRepeatMode.off) {
      await _audioService.pause();
      await seek(Duration.zero);
      return;
    }
    final nextIndex = (idx + 1) % _queue.length;
    await playTrack(
      _queue[nextIndex],
      autoAdvance: autoAdvance,
      remainingSkips: skips,
    );
  }

  Future<void> playPrevious() async {
    if (_queue.isEmpty || _currentTrack == null) return;

    if (_position.inSeconds > 3) {
      await seek(Duration.zero);
      return;
    }

    final idx = _queue.indexWhere((t) => t.id == _currentTrack!.id);
    final prevIndex = (idx - 1 + _queue.length) % _queue.length;
    await playTrack(_queue[prevIndex]);
  }

  Future<void> _handleYouTubeEmbedError(int code) async {
    final track = _currentTrack;
    if (track == null || !isUsingYouTubeEmbed) return;

    if ((code == 101 || code == 150) && !_embedFallbackAttempted) {
      _embedFallbackAttempted = true;
      final excludeId =
          _audioService.activeYouTubeVideoId ?? track.youtubeId ?? '';
      final altId = await _onlineService.findEmbeddableAlternativeVideoId(
        track,
        excludeVideoId: excludeId,
      );
      if (altId != null) {
        _statusMessage =
            'Clipe oficial restrito — carregando versão de áudio alternativa...';
        notifyListeners();
        await _audioService.playYouTubeEmbed(altId);
        return;
      }
    }

    _errorMessage =
        'O YouTube restringiu a reprodução incorporada deste vídeo (código $code). Tente outra faixa ou conecte ao servidor do PC no Wi-Fi.';
    notifyListeners();
  }

  Future<void> _handleNativePlaybackError(Object err) async {
    final msg = err.toString().toLowerCase();
    if (msg.contains('interrupted') || msg.contains('aborted')) {
      return;
    }
    if (_currentTrack == null || _isLoadingTrack) return;
    if (_queue.length > 1) {
      await playNext(autoAdvance: true, remainingSkips: min(_queue.length - 1, 3));
      return;
    }
    _errorMessage = 'Erro na reprodução de "${_currentTrack!.title}": $err';
    notifyListeners();
  }

  Future<void> _handleTrackCompleted() async {
    if (_isLoadingTrack || _isAutoAdvancing) return;
    _isAutoAdvancing = true;
    try {
      if (_repeatMode == PlayerRepeatMode.one && _currentTrack != null) {
        await seek(Duration.zero);
        await _audioService.resume();
      } else if (_queue.length > 1 || _repeatMode == PlayerRepeatMode.all) {
        await playNext(autoAdvance: true);
      } else {
        _isPlaying = false;
        notifyListeners();
      }
    } finally {
      _isAutoAdvancing = false;
    }
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _audioService.dispose();
    _onlineService.dispose();
    super.dispose();
  }
}
