import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/track.dart';
import 'id3_bytes_parser.dart';

class OfflineImportResult {
  const OfflineImportResult({
    required this.imported,
    required this.skippedDuplicates,
    this.canceled = false,
  });

  final List<Track> imported;
  final int skippedDuplicates;
  final bool canceled;
}

class LocalMusicService {
  static const _storageKey = 'neon_pulse_offline_tracks_v1';
  static const _audioExtensions = ['mp3', 'm4a', 'wav', 'flac', 'aac', 'ogg'];

  static final RegExp _leadingTimestampRegex = RegExp(r'^(?:\d{9,}[_\-\s]+)+');
  static final RegExp _trailingCopyRegex = RegExp(
    r'\s*(?:\(\d+\)|-\s*c[oó]pia|-\s*copy|\bcopy\s*\d*)$',
    caseSensitive: false,
  );
  static final RegExp _spacedDashRegex = RegExp(r'\s+[-–—]\s+');
  static final RegExp _compactEnDashRegex = RegExp(r'^([^–—]{2,45})[–—](.+)$');

  Future<List<Track>> loadSavedTracks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    final List<Track> rawTracks = [];

    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as List<dynamic>;
      for (final item in decoded) {
        final track = Track.fromJson(item as Map<String, dynamic>);
        if (kIsWeb) {
          continue;
        }
        if (track.localPath != null && File(track.localPath!).existsSync()) {
          rawTracks.add(track);
        }
      }
    }

    bool modified = false;
    final List<Track> tracks = [];
    final Set<String> seenKeys = {};
    final Set<String> seenFingerprints = {};
    final int baseFallbackEpoch = 1700000000000;

    for (var i = 0; i < rawTracks.length; i++) {
      var track = repairTrackMetadata(rawTracks[i]);
      if (track.title != rawTracks[i].title ||
          track.artist != rawTracks[i].artist) {
        modified = true;
      }

      if (track.addedAtMs == null) {
        int fallbackMs = baseFallbackEpoch + (rawTracks.length - i) * 1000;
        if (!kIsWeb && track.localPath != null) {
          try {
            fallbackMs = File(track.localPath!)
                .lastModifiedSync()
                .millisecondsSinceEpoch;
          } catch (_) {}
        }
        track = track.copyWith(addedAtMs: fallbackMs);
        modified = true;
      }

      final keys = buildCanonicalKeysForTrack(track);
      String? fp;
      if (!kIsWeb && track.localPath != null) {
        fp = await computeFileAudioFingerprint(track.localPath!);
      }

      final isDup = keys.any(seenKeys.contains) ||
          (fp != null && seenFingerprints.contains(fp));

      if (isDup) {
        modified = true;
        // Se era uma cópia duplicada gerada com prefixo numérico (ex: 1797431606091_...),
        // remove apenas a cópia redundante mantendo o arquivo original intacto.
        if (!kIsWeb && track.localPath != null) {
          final baseName =
              track.localPath!.split(Platform.pathSeparator).last;
          if (_leadingTimestampRegex.hasMatch(baseName)) {
            final alreadyReferenced = tracks.any(
              (kept) => kept.localPath == track.localPath,
            );
            if (!alreadyReferenced) {
              try {
                final f = File(track.localPath!);
                if (await f.exists()) {
                  await f.delete();
                }
              } catch (_) {}
            }
          }
        }
        continue;
      }

      seenKeys.addAll(keys);
      if (fp != null) seenFingerprints.add(fp);
      tracks.add(track);
    }

    if (!kIsWeb) {
      final scanned = await _scanAppDocumentsFolder(
        existing: tracks,
        seenKeys: seenKeys,
        seenFingerprints: seenFingerprints,
      );
      if (scanned.isNotEmpty) {
        tracks.addAll(scanned);
        modified = true;
      }
    }

    if (modified) {
      await saveTracks(tracks);
    }

    return tracks;
  }

  Future<void> saveTracks(List<Track> tracks) async {
    if (kIsWeb) return;
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(tracks.map((t) => t.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  Future<OfflineImportResult> pickAndImportAudioFiles({
    List<Track> existingTracks = const [],
  }) async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: _audioExtensions,
    );

    if (files.isEmpty) {
      return const OfflineImportResult(
        imported: [],
        skippedDuplicates: 0,
        canceled: true,
      );
    }

    final Set<String> seenKeys = {};
    final Set<String> seenFingerprints = {};

    for (final existing in existingTracks) {
      seenKeys.addAll(buildCanonicalKeysForTrack(existing));
      if (!kIsWeb && existing.localPath != null) {
        final fp = await computeFileAudioFingerprint(existing.localPath!);
        if (fp != null) seenFingerprints.add(fp);
      } else if (kIsWeb && existing.webBytes != null) {
        seenFingerprints.add(_computeBytesFingerprint(existing.webBytes!));
      }
    }

    final List<Track> imported = [];
    int skippedDuplicates = 0;
    final nowBase = DateTime.now().millisecondsSinceEpoch;

    for (var idx = 0; idx < files.length; idx++) {
      final picked = files[idx];
      final parsed = parseFileName(picked.name);
      final id =
          'local_${DateTime.now().microsecondsSinceEpoch}_${picked.name.hashCode}';

      if (kIsWeb) {
        final bytes = await picked.xFile.readAsBytes();
        if (bytes.isEmpty) continue;
        final fp = _computeBytesFingerprint(bytes);
        final id3 = parseId3FromBytes(bytes);
        final repaired = repairArtistAndTitle(
          artist: id3.artist ?? parsed.$1,
          title: id3.title ?? parsed.$2,
          fileName: picked.name,
        );
        final candidateKeys = buildCanonicalKeys(
          artist: repaired.$1,
          title: repaired.$2,
          fileName: picked.name,
        );

        if (seenFingerprints.contains(fp) ||
            candidateKeys.any(seenKeys.contains)) {
          skippedDuplicates++;
          continue;
        }

        seenFingerprints.add(fp);
        seenKeys.addAll(candidateKeys);

        imported.add(
          Track(
            id: id,
            title: repaired.$2,
            artist: repaired.$1,
            album: id3.album ?? 'Biblioteca Offline',
            artworkBytes: id3.artworkBytes,
            fileName: cleanDisplayFileName(picked.name),
            source: TrackSource.local,
            addedAtMs: nowBase + (files.length - idx),
            webBytes: bytes,
          ),
        );
      } else {
        final sourcePath = picked.path;
        if (sourcePath == null) continue;
        final sourceFile = File(sourcePath);
        if (!await sourceFile.exists()) continue;

        final fp = await computeFileAudioFingerprint(sourcePath);

        // Lê metadados leves antes de copiar para identificar duplicatas com 100% de precisão
        String rawTitle = parsed.$2;
        String rawArtist = parsed.$1;
        try {
          final preMeta = readMetadata(sourceFile, getImage: false);
          if (preMeta.title != null && preMeta.title!.trim().isNotEmpty) {
            rawTitle = preMeta.title!.trim();
          }
          if (preMeta.artist != null && preMeta.artist!.trim().isNotEmpty) {
            rawArtist = preMeta.artist!.trim();
          }
        } catch (_) {}

        final repairedPre = repairArtistAndTitle(
          artist: rawArtist,
          title: rawTitle,
          fileName: picked.name,
          localPath: sourcePath,
        );

        final candidateKeys = buildCanonicalKeys(
          artist: repairedPre.$1,
          title: repairedPre.$2,
          fileName: picked.name,
          localPath: sourcePath,
        );

        final isDuplicate = (fp != null && seenFingerprints.contains(fp)) ||
            candidateKeys.any(seenKeys.contains);

        if (isDuplicate) {
          skippedDuplicates++;
          continue;
        }

        final cleanName = cleanDisplayFileName(picked.name);
        final savedPath = await _copyToOfflineDirectory(
          sourcePath: sourcePath,
          fileName: cleanName,
        );

        final track = await _buildLocalTrackWithMetadata(
          id: id,
          savedPath: savedPath,
          originalFileName: cleanName,
          fallbackArtist: parsed.$1,
          fallbackTitle: parsed.$2,
          addedAtMs: nowBase + (files.length - idx),
        );

        if (fp != null) seenFingerprints.add(fp);
        seenKeys.addAll(candidateKeys);
        seenKeys.addAll(buildCanonicalKeysForTrack(track));
        imported.add(track);
      }
    }

    return OfflineImportResult(
      imported: imported,
      skippedDuplicates: skippedDuplicates,
    );
  }

  Future<void> deleteLocalTrack(Track track) async {
    if (kIsWeb) return;
    if (track.localPath != null) {
      final file = File(track.localPath!);
      if (await file.exists()) {
        await file.delete();
      }
    }
    if (track.artworkPath != null) {
      final artFile = File(track.artworkPath!);
      if (await artFile.exists()) {
        await artFile.delete();
      }
    }
  }

  Future<Track> _buildLocalTrackWithMetadata({
    required String id,
    required String savedPath,
    required String originalFileName,
    required String fallbackArtist,
    required String fallbackTitle,
    required int addedAtMs,
  }) async {
    String title = fallbackTitle;
    String artist = fallbackArtist;
    String album = 'Biblioteca Offline';
    Duration duration = Duration.zero;
    String? artworkPath;
    String? embeddedLyrics;

    try {
      final meta = readMetadata(File(savedPath), getImage: true);
      if (meta.title != null && meta.title!.trim().isNotEmpty) {
        title = meta.title!.trim();
      }
      if (meta.artist != null && meta.artist!.trim().isNotEmpty) {
        artist = meta.artist!.trim();
      }
      if (meta.album != null && meta.album!.trim().isNotEmpty) {
        album = meta.album!.trim();
      }
      if (meta.duration != null) {
        duration = meta.duration!;
      }
      if (meta.lyrics != null && meta.lyrics!.trim().isNotEmpty) {
        embeddedLyrics = meta.lyrics!.trim();
      }
      if (meta.pictures.isNotEmpty) {
        final bytes = meta.pictures.first.bytes;
        if (bytes.isNotEmpty) {
          artworkPath = await _saveArtworkBytes(id: id, bytes: bytes);
        }
      }
    } catch (e) {
      debugPrint('Metadados ID3 indisponíveis para $savedPath: $e');
    }

    // Fallback de capa para ID3v2.3/v2.4 direto dos bytes caso o leitor não extraia
    if (artworkPath == null) {
      try {
        final raf = await File(savedPath).open();
        try {
          final headerLen = math.min(await raf.length(), 512 * 1024);
          final headBytes = await raf.read(headerLen);
          final id3 = parseId3FromBytes(headBytes);
          if (id3.artworkBytes != null && id3.artworkBytes!.isNotEmpty) {
            artworkPath = await _saveArtworkBytes(
              id: id,
              bytes: id3.artworkBytes!,
            );
          }
        } finally {
          await raf.close();
        }
      } catch (_) {}
    }

    final repaired = repairArtistAndTitle(
      artist: artist,
      title: title,
      fileName: originalFileName,
      localPath: savedPath,
    );

    return Track(
      id: id,
      title: repaired.$2,
      artist: repaired.$1,
      album: album,
      duration: duration,
      artworkPath: artworkPath,
      localPath: savedPath,
      fileName: originalFileName,
      embeddedLyrics: embeddedLyrics,
      addedAtMs: addedAtMs,
      source: TrackSource.local,
    );
  }

  Future<String> _saveArtworkBytes({
    required String id,
    required Uint8List bytes,
  }) async {
    final docs = await getApplicationDocumentsDirectory();
    final artDir =
        Directory('${docs.path}${Platform.pathSeparator}offline_artwork');
    if (!await artDir.exists()) {
      await artDir.create(recursive: true);
    }
    final file = File('${artDir.path}${Platform.pathSeparator}$id.img');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<String> _copyToOfflineDirectory({
    required String sourcePath,
    required String fileName,
  }) async {
    final dir = await _getOfflineMusicDirectory();
    final sanitizedName = cleanDisplayFileName(fileName)
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    var targetFile = File('${dir.path}${Platform.pathSeparator}$sanitizedName');

    // Se o arquivo selecionado já está dentro de offline_music, não duplica no disco
    if (File(sourcePath).absolute.path == targetFile.absolute.path) {
      return targetFile.path;
    }

    if (await targetFile.exists()) {
      final dotIdx = sanitizedName.lastIndexOf('.');
      final base =
          dotIdx != -1 ? sanitizedName.substring(0, dotIdx) : sanitizedName;
      final ext = dotIdx != -1 ? sanitizedName.substring(dotIdx) : '';
      var counter = 2;
      while (await targetFile.exists()) {
        targetFile = File(
          '${dir.path}${Platform.pathSeparator}$base ($counter)$ext',
        );
        counter++;
      }
    }

    await File(sourcePath).copy(targetFile.path);
    return targetFile.path;
  }

  Future<List<Track>> _scanAppDocumentsFolder({
    required List<Track> existing,
    required Set<String> seenKeys,
    required Set<String> seenFingerprints,
  }) async {
    final existingPaths = existing.map((e) => e.localPath).toSet();
    final List<Track> found = [];

    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final offlineDir = await _getOfflineMusicDirectory();
      final dirsToScan = [docsDir, offlineDir];

      for (final dir in dirsToScan) {
        if (!await dir.exists()) continue;
        await for (final entity in dir.list(followLinks: false)) {
          if (entity is! File) continue;
          final path = entity.path;
          if (existingPaths.contains(path)) continue;

          final lower = path.toLowerCase();
          final isAudio =
              _audioExtensions.any((ext) => lower.endsWith('.$ext'));
          if (!isAudio) continue;

          final fileName = path.split(Platform.pathSeparator).last;
          final parsed = parseFileName(fileName);
          existingPaths.add(path);

          final fp = await computeFileAudioFingerprint(path);
          if (fp != null && seenFingerprints.contains(fp)) {
            continue;
          }

          int addedMs = DateTime.now().millisecondsSinceEpoch;
          try {
            addedMs = (await entity.lastModified()).millisecondsSinceEpoch;
          } catch (_) {}

          final track = await _buildLocalTrackWithMetadata(
            id: 'local_scan_${path.hashCode}',
            savedPath: path,
            originalFileName: fileName,
            fallbackArtist: parsed.$1,
            fallbackTitle: parsed.$2,
            addedAtMs: addedMs,
          );

          final keys = buildCanonicalKeysForTrack(track);
          if (keys.any(seenKeys.contains)) {
            continue;
          }

          if (fp != null) seenFingerprints.add(fp);
          seenKeys.addAll(keys);
          found.add(track);
        }
      }
    } catch (_) {
      // Ignora erros de permissão em diretórios inacessíveis.
    }

    return found;
  }

  Future<Directory> _getOfflineMusicDirectory() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}${Platform.pathSeparator}offline_music');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Remove prefixos numéricos de timestamp (ex: `1797431606091_Laufey - Lover Girl.mp3` -> `Laufey - Lover Girl.mp3`).
  static String cleanDisplayFileName(String fileName) {
    final stripped = fileName.trim().replaceFirst(_leadingTimestampRegex, '');
    return stripped.isEmpty ? fileName.trim() : stripped;
  }

  /// Extrai `(Artista, Título)` de nomes de arquivos tratando `-`, `–` (en-dash), `—` (em-dash),
  /// prefixos numéricos de download e artistas duplicados no início ou fim.
  static (String artist, String title) parseFileName(String fileName) {
    var base = fileName.replaceFirst(RegExp(r'\.[^.]+$'), '').trim();
    base = base.replaceFirst(_leadingTimestampRegex, '').trim();
    base = base.replaceFirst(_trailingCopyRegex, '').trim();
    final cleaned = base
        .replaceAll('_', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (cleaned.isEmpty) {
      return ('Arquivo Local', 'Sem Título');
    }

    if (_spacedDashRegex.hasMatch(cleaned)) {
      final parts = cleaned
          .split(_spacedDashRegex)
          .map((p) => p.trim())
          .where((p) => p.isNotEmpty)
          .toList();

      if (parts.length >= 3) {
        // Caso: "Madds Buckley – The Red Means I Love You - Madds Buckley"
        if (parts.first.toLowerCase() == parts.last.toLowerCase()) {
          final artist = parts.first;
          final title = parts.sublist(1, parts.length - 1).join(' - ').trim();
          if (artist.isNotEmpty && title.isNotEmpty) {
            return (artist, title);
          }
        }
        // Caso: "Madds Buckley - Madds Buckley – The Red Means I Love You"
        if (parts[0].toLowerCase() == parts[1].toLowerCase()) {
          final artist = parts[0];
          final title = parts.sublist(2).join(' - ').trim();
          if (artist.isNotEmpty && title.isNotEmpty) {
            return (artist, title);
          }
        }
      }

      if (parts.length >= 2) {
        final artist = parts.first;
        final title = parts.sublist(1).join(' - ').trim();
        if (artist.isNotEmpty && title.isNotEmpty) {
          return (artist, title);
        }
      }
    }

    final compactMatch = _compactEnDashRegex.firstMatch(cleaned);
    if (compactMatch != null) {
      final a = compactMatch.group(1)!.trim();
      final t = compactMatch.group(2)!.trim();
      if (a.isNotEmpty && t.isNotEmpty) {
        return (a, t);
      }
    }

    return ('Arquivo Local', cleaned);
  }

  /// Corrige inversões entre Artista e Nome da Música (como `title = "Madds Buckley"` e
  /// `artist = "Madds Buckley – The Red Means I Love You"`), remove prefixos repetidos e timestamps.
  static (String artist, String title) repairArtistAndTitle({
    required String artist,
    required String title,
    String? fileName,
    String? localPath,
  }) {
    var cleanArtist = artist
        .replaceFirst(_leadingTimestampRegex, '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    var cleanTitle = title
        .replaceFirst(_leadingTimestampRegex, '')
        .replaceFirst(_trailingCopyRegex, '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (cleanTitle.isEmpty && (fileName != null || localPath != null)) {
      final rawName =
          fileName ?? localPath!.split(RegExp(r'[\\/]')).last;
      final parsed = parseFileName(rawName);
      cleanArtist = cleanArtist.isEmpty ? parsed.$1 : cleanArtist;
      cleanTitle = parsed.$2;
    }

    // 1) Caso exato reportado: Title ficou com o nome da artista ("Madds Buckley")
    //    enquanto Artist ficou com "Madds Buckley – The Red Means I Love You"
    if (_spacedDashRegex.hasMatch(cleanArtist) && cleanTitle.isNotEmpty) {
      final aParts = cleanArtist
          .split(_spacedDashRegex)
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (aParts.length >= 2) {
        if (aParts.first.toLowerCase() == cleanTitle.toLowerCase()) {
          final realArtist = aParts.first;
          var rest = aParts.sublist(1);
          if (rest.length >= 2 &&
              rest.last.toLowerCase() == realArtist.toLowerCase()) {
            rest = rest.sublist(0, rest.length - 1);
          }
          final realTitle = rest.join(' - ').trim();
          if (realTitle.isNotEmpty) {
            cleanArtist = realArtist;
            cleanTitle = realTitle;
          }
        } else if (aParts.last.toLowerCase() == cleanTitle.toLowerCase()) {
          final realArtist = aParts.last;
          final realTitle =
              aParts.sublist(0, aParts.length - 1).join(' - ').trim();
          if (realTitle.isNotEmpty) {
            cleanArtist = realArtist;
            cleanTitle = realTitle;
          }
        }
      }
    }

    // 2) Quando o título repete o nome do artista ("Madds Buckley – The Red Means I Love You"
    //    com artist = "Madds Buckley"), limpa a repetição deixando só o nome da música.
    if (!_isUnknownArtist(cleanArtist) &&
        _spacedDashRegex.hasMatch(cleanTitle)) {
      final tParts = cleanTitle
          .split(_spacedDashRegex)
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (tParts.length >= 2) {
        if (tParts.first.toLowerCase() == cleanArtist.toLowerCase()) {
          var rest = tParts.sublist(1);
          if (rest.length >= 2 &&
              rest.last.toLowerCase() == cleanArtist.toLowerCase()) {
            rest = rest.sublist(0, rest.length - 1);
          }
          final stripped = rest.join(' - ').trim();
          if (stripped.isNotEmpty) {
            cleanTitle = stripped;
          }
        } else if (tParts.last.toLowerCase() == cleanArtist.toLowerCase() &&
            !_looksLikeSubtitleTag(tParts.last)) {
          final stripped =
              tParts.sublist(0, tParts.length - 1).join(' - ').trim();
          if (stripped.isNotEmpty) {
            cleanTitle = stripped;
          }
        }
      }
    }

    // 3) Quando o artista veio genérico ("Arquivo Local") mas o título ou nome do arquivo
    //    tem "Artista – Música" (ex: com travessão `–` que antes não era separado).
    if (_isUnknownArtist(cleanArtist)) {
      if (_spacedDashRegex.hasMatch(cleanTitle)) {
        final tParts = cleanTitle
            .split(_spacedDashRegex)
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (tParts.length >= 2 && !_looksLikeSubtitleTag(tParts.first)) {
          cleanArtist = tParts.first;
          cleanTitle = tParts.sublist(1).join(' - ').trim();
        }
      } else if (fileName != null || localPath != null) {
        final rawName =
            fileName ?? localPath!.split(RegExp(r'[\\/]')).last;
        final parsed = parseFileName(rawName);
        if (!_isUnknownArtist(parsed.$1)) {
          cleanArtist = parsed.$1;
          if (cleanTitle.toLowerCase().startsWith(
                '${parsed.$1.toLowerCase()} ',
              )) {
            cleanTitle = parsed.$2;
          }
        }
      }
    }

    return (
      cleanArtist.isEmpty ? 'Arquivo Local' : cleanArtist,
      cleanTitle.isEmpty ? 'Sem Título' : cleanTitle,
    );
  }

  static Track repairTrackMetadata(Track track) {
    final repaired = repairArtistAndTitle(
      artist: track.artist,
      title: track.title,
      fileName: track.fileName,
      localPath: track.localPath,
    );
    if (repaired.$1 == track.artist && repaired.$2 == track.title) {
      return track;
    }
    return track.copyWith(
      artist: repaired.$1,
      title: repaired.$2,
    );
  }

  static bool _isUnknownArtist(String artist) {
    final lower = artist.trim().toLowerCase();
    return lower.isEmpty ||
        lower == 'arquivo local' ||
        lower == 'artista desconhecido' ||
        lower == 'unknown artist' ||
        lower == 'unknown' ||
        lower == 'local';
  }

  static bool _looksLikeSubtitleTag(String segment) {
    final lower = segment.toLowerCase();
    return lower.contains('(official') ||
        lower.contains('[official') ||
        lower.contains('(lyrics') ||
        lower.contains('[lyrics') ||
        lower.contains('(paroles') ||
        lower.contains('(tradu') ||
        lower.contains('[leg') ||
        lower.contains('audio)');
  }

  static Set<String> buildCanonicalKeysForTrack(Track track) {
    final repaired = repairTrackMetadata(track);
    return buildCanonicalKeys(
      artist: repaired.artist,
      title: repaired.title,
      fileName: repaired.fileName,
      localPath: repaired.localPath,
      youtubeId: repaired.youtubeId,
    );
  }

  static Set<String> buildCanonicalKeys({
    required String artist,
    required String title,
    String? fileName,
    String? localPath,
    String? youtubeId,
  }) {
    final keys = <String>{};
    if (youtubeId != null && youtubeId.trim().isNotEmpty) {
      keys.add('yt:${youtubeId.trim()}');
    }

    final normTitle = _normalizeKeyToken(title);
    final normArtist = _normalizeKeyToken(artist);

    if (normTitle.isNotEmpty) {
      if (!_isUnknownArtist(artist) && normArtist.isNotEmpty) {
        keys.add('meta:$normArtist::$normTitle');
      }
      // Se o título normalizado tem tamanho suficiente, evita duplicar o mesmo arquivo com/sem artista genérico
      if (normTitle.length >= 6 && _isUnknownArtist(artist)) {
        keys.add('title_local:$normTitle');
      }
    }

    final rawName = fileName ?? localPath?.split(RegExp(r'[\\/]')).last;
    if (rawName != null && rawName.trim().isNotEmpty) {
      final parsedFn = parseFileName(rawName);
      final fnArtist = _normalizeKeyToken(parsedFn.$1);
      final fnTitle = _normalizeKeyToken(parsedFn.$2);
      if (!_isUnknownArtist(parsedFn.$1) &&
          fnArtist.isNotEmpty &&
          fnTitle.isNotEmpty) {
        keys.add('meta:$fnArtist::$fnTitle');
      }
      final baseNoExt = rawName
          .replaceFirst(RegExp(r'\.[^.]+$'), '')
          .replaceFirst(_leadingTimestampRegex, '')
          .replaceFirst(_trailingCopyRegex, '');
      final normFn = _normalizeKeyToken(baseNoExt);
      if (normFn.length >= 5) {
        keys.add('fn:$normFn');
      }
    }

    return keys;
  }

  static String _normalizeKeyToken(String input) {
    return input
        .toLowerCase()
        .replaceFirst(_leadingTimestampRegex, '')
        .replaceFirst(_trailingCopyRegex, '')
        .replaceAll(RegExp(r'[-–—_]+'), ' ')
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Gera uma assinatura rápida (< 1 ms) baseada no tamanho exato em bytes e
  /// 3 fatias de áudio do arquivo para impedir reimportação de arquivos idênticos.
  Future<String?> computeFileAudioFingerprint(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      final raf = await file.open();
      try {
        final len = await raf.length();
        if (len <= 0) return null;
        const sliceSize = 16 * 1024;
        if (len <= sliceSize * 3) {
          final all = await raf.read(len);
          return 'sz:${len}_h:${_fnv1a64(all)}';
        }
        await raf.setPosition(len ~/ 4);
        final mid1 = await raf.read(sliceSize);
        await raf.setPosition((len * 3) ~/ 4);
        final mid2 = await raf.read(sliceSize);
        await raf.setPosition(len - sliceSize);
        final tail = await raf.read(sliceSize);
        return 'sz:${len}_h:${_fnv1a64(mid1)}_${_fnv1a64(mid2)}_${_fnv1a64(tail)}';
      } finally {
        await raf.close();
      }
    } catch (_) {
      return null;
    }
  }

  static String _computeBytesFingerprint(Uint8List bytes) {
    final len = bytes.length;
    const sliceSize = 16 * 1024;
    if (len <= sliceSize * 3) {
      return 'sz:${len}_h:${_fnv1a64(bytes)}';
    }
    final mid1 = Uint8List.sublistView(bytes, len ~/ 4, (len ~/ 4) + sliceSize);
    final mid2 = Uint8List.sublistView(
      bytes,
      (len * 3) ~/ 4,
      ((len * 3) ~/ 4) + sliceSize,
    );
    final tail = Uint8List.sublistView(bytes, len - sliceSize, len);
    return 'sz:${len}_h:${_fnv1a64(mid1)}_${_fnv1a64(mid2)}_${_fnv1a64(tail)}';
  }

  static String _fnv1a64(Uint8List data) {
    var hash = 0xcbf29ce484222325;
    for (var i = 0; i < data.length; i++) {
      hash ^= data[i];
      hash = (hash * 0x100000001b3) & 0x7fffffffffffffff;
    }
    return hash.toRadixString(16);
  }
}
