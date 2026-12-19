import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models/track.dart';
import 'ios_audio_proxy.dart';
import 'online_music_service.dart';
import 'web_audio_helper.dart';
import 'youtube_embed_service.dart';

enum ActivePlaybackEngine {
  none,
  offlineNative,
  pcServerNative,
  youtubeOfficialEmbed,
  webProxy,
}

class AudioPlayerService {
  AudioPlayerService() : _player = AudioPlayer();

  final AudioPlayer _player;
  final LocalIosAudioProxy _iosProxy = LocalIosAudioProxy();
  final YouTubeEmbedService _youtubeEmbed = YouTubeEmbedService();
  AudioSession? _audioSession;

  String? _activeBlobUrl;
  bool _useYoutubeEmbed = false;
  double _currentVolume = 1.0;
  ActivePlaybackEngine _activeEngine = ActivePlaybackEngine.none;
  ProcessingState? _lastProcessingState;
  bool _completionEmittedForCurrentSource = false;

  final _positionController = StreamController<Duration>.broadcast();
  final _durationController = StreamController<Duration?>.broadcast();
  final _playingController = StreamController<bool>.broadcast();
  final _completedController = StreamController<void>.broadcast();
  final _volumeController = StreamController<double>.broadcast();
  final _playbackErrorController = StreamController<Object>.broadcast();

  final List<StreamSubscription<dynamic>> _internalSubs = [];

  AudioPlayer get player => _player;
  ActivePlaybackEngine get activeEngine => _activeEngine;
  bool get isUsingYouTubeEmbed => _useYoutubeEmbed;
  bool get isYouTubeEmbedSupported => _youtubeEmbed.isSupported;
  String? get activeYouTubeVideoId => _youtubeEmbed.currentVideoId;

  Stream<Duration> get positionStream => _positionController.stream;
  Stream<Duration?> get durationStream => _durationController.stream;
  Stream<bool> get playingStream => _playingController.stream;
  Stream<void> get completedStream => _completedController.stream;
  Stream<double> get volumeStream => _volumeController.stream;
  Stream<int> get youtubeErrorStream => _youtubeEmbed.errorStream;
  Stream<Object> get playbackErrorStream => _playbackErrorController.stream;
  double get currentVolume => _currentVolume;

  Widget? buildYouTubeHostWidget() => _youtubeEmbed.buildHostWidget();

  Future<void> init({VoidCallback? onBecomingNoisy}) async {
    final session = await AudioSession.instance;
    _audioSession = session;
    await session.configure(
      const AudioSessionConfiguration.music().copyWith(
        androidWillPauseWhenDucked: true,
      ),
    );
    if (onBecomingNoisy != null) {
      _internalSubs.add(
        session.becomingNoisyEventStream.listen((_) => onBecomingNoisy()),
      );
    }
    _internalSubs.add(
      session.interruptionEventStream.listen((event) {
        if (event.begin) {
          switch (event.type) {
            case AudioInterruptionType.duck:
              break;
            case AudioInterruptionType.pause:
            case AudioInterruptionType.unknown:
              unawaited(pause());
              break;
          }
        } else {
          switch (event.type) {
            case AudioInterruptionType.duck:
              break;
            case AudioInterruptionType.pause:
              unawaited(resume());
              break;
            case AudioInterruptionType.unknown:
              break;
          }
        }
      }),
    );
    await _player.setVolume(1.0);

    _internalSubs.addAll([
      _player.positionStream.listen((pos) {
        if (!_useYoutubeEmbed) _positionController.add(pos);
      }),
      _player.durationStream.listen((dur) {
        if (!_useYoutubeEmbed) _durationController.add(dur);
      }),
      _player.playingStream.listen((playing) {
        if (!_useYoutubeEmbed) _playingController.add(playing);
      }),
      _player.playerStateStream.listen((state) {
        if (_useYoutubeEmbed) {
          _lastProcessingState = state.processingState;
          return;
        }
        final prev = _lastProcessingState;
        _lastProcessingState = state.processingState;
        if (state.processingState != ProcessingState.completed) {
          _completionEmittedForCurrentSource = false;
        } else if (prev != ProcessingState.completed &&
            !_completionEmittedForCurrentSource) {
          _completionEmittedForCurrentSource = true;
          _completedController.add(null);
        }
      }),
      _player.playbackEventStream.listen(
        (_) {},
        onError: (Object e, StackTrace st) {
          if (!_useYoutubeEmbed) {
            _playbackErrorController.add(e);
          }
        },
      ),
      _player.volumeStream.listen((vol) {
        if (!_useYoutubeEmbed) {
          _currentVolume = vol;
          _volumeController.add(vol);
        }
      }),
      _youtubeEmbed.positionStream.listen((pos) {
        if (_useYoutubeEmbed) _positionController.add(pos);
      }),
      _youtubeEmbed.durationStream.listen((dur) {
        if (_useYoutubeEmbed) _durationController.add(dur);
      }),
      _youtubeEmbed.playingStream.listen((playing) {
        if (_useYoutubeEmbed) _playingController.add(playing);
      }),
      _youtubeEmbed.completedStream.listen((_) {
        if (_useYoutubeEmbed) _completedController.add(null);
      }),
    ]);
  }

  Future<void> setVolume(double volume) async {
    final clamped = volume.clamp(0.0, 1.0);
    _currentVolume = clamped;
    _volumeController.add(clamped);
    if (_useYoutubeEmbed) {
      await _youtubeEmbed.setVolume(clamped);
    } else {
      await _player.setVolume(clamped);
    }
  }

  Future<void> _activateSessionAndPlay() async {
    _completionEmittedForCurrentSource = false;
    try {
      await _audioSession?.setActive(true);
    } catch (_) {}
    unawaited(
      _player.play().catchError((Object e) {
        if (!_useYoutubeEmbed) {
          _playbackErrorController.add(e);
        }
      }),
    );
  }

  Future<void> playLocalTrack(Track track) async {
    await _youtubeEmbed.stop();
    _useYoutubeEmbed = false;
    _activeEngine = ActivePlaybackEngine.offlineNative;
    _completionEmittedForCurrentSource = false;
    await _player.stop();
    await _player.setVolume(_currentVolume);

    if (kIsWeb) {
      final bytes = track.webBytes;
      if (bytes == null) {
        throw Exception('Arquivo offline indisponível na sessão do navegador.');
      }
      revokeWebAudioBlobUrl(_activeBlobUrl);
      final blobUrl = createWebAudioBlobUrl(bytes, fileName: track.fileName);
      if (blobUrl == null) {
        throw Exception('Não foi possível criar URL de áudio no navegador.');
      }
      _activeBlobUrl = blobUrl;
      await _player.setUrl(blobUrl);
      await _activateSessionAndPlay();
      return;
    }

    final path = track.localPath;
    if (path == null || path.isEmpty) {
      throw Exception('Caminho do arquivo offline não encontrado.');
    }
    await _player.setFilePath(path);
    await _activateSessionAndPlay();
  }

  /// Reproduz áudio nativo vindo do servidor PC (`site-baixar-musica/stream/<id>.m4a`).
  /// Funciona 100% no AVPlayer do iOS inclusive com tela bloqueada e Bluetooth.
  Future<void> playPcServerStream(Uri streamUrl) async {
    await _youtubeEmbed.stop();
    _useYoutubeEmbed = false;
    _activeEngine = ActivePlaybackEngine.pcServerNative;
    _completionEmittedForCurrentSource = false;
    await _player.stop();
    await _player.setVolume(_currentVolume);
    await _player.setUrl(streamUrl.toString());
    await _activateSessionAndPlay();
  }

  /// Reproduz pelo Player Oficial do YouTube (IFrame API em WKWebView) no iOS/Android.
  /// Toca 100% da música em Wi-Fi ou 4G/5G sem depender do PC e sem corte HTTP 403.
  Future<void> playYouTubeEmbed(String videoId) async {
    await _player.stop();
    _useYoutubeEmbed = true;
    _activeEngine = ActivePlaybackEngine.youtubeOfficialEmbed;
    await _youtubeEmbed.playVideo(videoId);
    await _youtubeEmbed.setVolume(_currentVolume);
  }

  Future<void> playResolvedStream(ResolvedAudioStream stream) async {
    await _youtubeEmbed.stop();
    _useYoutubeEmbed = false;
    _activeEngine = kIsWeb
        ? ActivePlaybackEngine.webProxy
        : ActivePlaybackEngine.pcServerNative;
    _completionEmittedForCurrentSource = false;
    await _player.stop();
    await _player.setVolume(_currentVolume);

    if (kIsWeb) {
      await _player.setUrl(stream.uri.toString());
      await _activateSessionAndPlay();
      return;
    }

    if (stream.contentLength > 0) {
      final localProxyUrl = await _iosProxy.registerStream(
        upstreamUrl: stream.uri,
        contentLength: stream.contentLength,
        mimeType: stream.mimeType,
      );
      await _player.setUrl(localProxyUrl.toString());
      await _activateSessionAndPlay();
      return;
    }

    await _player.setUrl(stream.uri.toString());
    await _activateSessionAndPlay();
  }

  Future<void> playStreamUri(Uri uri) => playResolvedStream(
        ResolvedAudioStream(uri: uri, contentLength: 0),
      );

  Future<void> pause() async {
    if (_useYoutubeEmbed) {
      await _youtubeEmbed.pause();
    } else {
      await _player.pause();
    }
  }

  Future<void> resume() async {
    if (_useYoutubeEmbed) {
      await _youtubeEmbed.play();
    } else {
      await _activateSessionAndPlay();
    }
  }

  Future<void> seek(Duration position) async {
    if (_useYoutubeEmbed) {
      await _youtubeEmbed.seek(position);
    } else {
      await _player.seek(position);
    }
  }

  Future<void> setSpeed(double speed) async {
    if (_useYoutubeEmbed) {
      await _youtubeEmbed.setSpeed(speed);
    } else {
      await _player.setSpeed(speed);
    }
  }

  Future<void> stop() async {
    _useYoutubeEmbed = false;
    _activeEngine = ActivePlaybackEngine.none;
    await _youtubeEmbed.stop();
    await _player.stop();
  }

  Future<void> dispose() async {
    for (final sub in _internalSubs) {
      await sub.cancel();
    }
    await _positionController.close();
    await _durationController.close();
    await _playingController.close();
    await _completedController.close();
    await _volumeController.close();
    await _playbackErrorController.close();
    revokeWebAudioBlobUrl(_activeBlobUrl);
    await _youtubeEmbed.dispose();
    await _iosProxy.dispose();
    await _player.dispose();
    await _positionController.close();
    await _durationController.close();
    await _playingController.close();
    await _completedController.close();
    await _volumeController.close();
  }
}
