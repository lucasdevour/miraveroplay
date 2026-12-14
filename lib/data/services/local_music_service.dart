import 'dart:convert';
import 'dart:io';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/track.dart';
import 'id3_bytes_parser.dart';

class LocalMusicService {
  static const _storageKey = 'neon_pulse_offline_tracks_v1';
  static const _audioExtensions = ['mp3', 'm4a', 'wav', 'flac', 'aac', 'ogg'];

  Future<List<Track>> loadSavedTracks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    final List<Track> tracks = [];

    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as List<dynamic>;
      for (final item in decoded) {
        final track = Track.fromJson(item as Map<String, dynamic>);
        if (kIsWeb) {
          continue;
        }
        if (track.localPath != null && File(track.localPath!).existsSync()) {
          tracks.add(track);
        }
      }
    }

    if (!kIsWeb) {
      final scanned = await _scanAppDocumentsFolder(existing: tracks);
      if (scanned.isNotEmpty) {
        tracks.addAll(scanned);
        await saveTracks(tracks);
      }
    }

    return tracks;
  }

  Future<void> saveTracks(List<Track> tracks) async {
    if (kIsWeb) return;
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(tracks.map((t) => t.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  Future<List<Track>> pickAndImportAudioFiles() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: _audioExtensions,
    );

    if (files.isEmpty) {
      return [];
    }

    final List<Track> imported = [];

    for (final picked in files) {
      final parsed = _parseFileName(picked.name);
      final id =
          'local_${DateTime.now().microsecondsSinceEpoch}_${picked.name.hashCode}';

      if (kIsWeb) {
        final bytes = await picked.xFile.readAsBytes();
        if (bytes.isEmpty) continue;
        final id3 = parseId3FromBytes(bytes);
        imported.add(
          Track(
            id: id,
            title: id3.title ?? parsed.$2,
            artist: id3.artist ?? parsed.$1,
            album: id3.album ?? 'Biblioteca Offline',
            artworkBytes: id3.artworkBytes,
            fileName: picked.name,
            source: TrackSource.local,
            webBytes: bytes,
          ),
        );
      } else {
        final sourcePath = picked.path;
        if (sourcePath == null) continue;

        final savedPath = await _copyToOfflineDirectory(
          sourcePath: sourcePath,
          fileName: picked.name,
        );

        final track = await _buildLocalTrackWithMetadata(
          id: id,
          savedPath: savedPath,
          fallbackArtist: parsed.$1,
          fallbackTitle: parsed.$2,
        );
        imported.add(track);
      }
    }

    return imported;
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
    required String fallbackArtist,
    required String fallbackTitle,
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

    return Track(
      id: id,
      title: title,
      artist: artist,
      album: album,
      duration: duration,
      artworkPath: artworkPath,
      localPath: savedPath,
      embeddedLyrics: embeddedLyrics,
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
    final sanitizedName = fileName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    var targetFile = File('${dir.path}${Platform.pathSeparator}$sanitizedName');

    if (await targetFile.exists()) {
      final stamp = DateTime.now().millisecondsSinceEpoch;
      targetFile = File(
        '${dir.path}${Platform.pathSeparator}${stamp}_$sanitizedName',
      );
    }

    await File(sourcePath).copy(targetFile.path);
    return targetFile.path;
  }

  Future<List<Track>> _scanAppDocumentsFolder({
    required List<Track> existing,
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
          final isAudio = _audioExtensions.any((ext) => lower.endsWith('.$ext'));
          if (!isAudio) continue;

          final fileName = path.split(Platform.pathSeparator).last;
          final parsed = _parseFileName(fileName);
          existingPaths.add(path);

          final track = await _buildLocalTrackWithMetadata(
            id: 'local_scan_${path.hashCode}',
            savedPath: path,
            fallbackArtist: parsed.$1,
            fallbackTitle: parsed.$2,
          );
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

  (String artist, String title) _parseFileName(String fileName) {
    final withoutExt = fileName.replaceFirst(RegExp(r'\.[^.]+$'), '').trim();
    final cleaned = withoutExt.replaceAll('_', ' ');
    if (cleaned.contains(' - ')) {
      final parts = cleaned.split(' - ');
      final artist = parts.first.trim();
      final title = parts.sublist(1).join(' - ').trim();
      if (artist.isNotEmpty && title.isNotEmpty) {
        return (artist, title);
      }
    }
    return ('Arquivo Local', cleaned.isEmpty ? 'Sem Título' : cleaned);
  }
}
