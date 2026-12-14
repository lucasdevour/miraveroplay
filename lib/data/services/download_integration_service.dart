import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../domain/models/track.dart';
import 'id3_bytes_parser.dart';
import 'lyrics_service.dart';

class DownloadIntegrationService {
  DownloadIntegrationService({required this._lyricsService});

  final LyricsService _lyricsService;

  static const String defaultServerUrl = 'http://127.0.0.1:8000';

  Future<bool> testConnection(String serverUrl) async {
    final base = _normalizeBaseUrl(serverUrl);
    try {
      final resp = await http
          .get(Uri.parse('$base/'))
          .timeout(const Duration(seconds: 5));
      return resp.statusCode < 500;
    } catch (_) {
      return false;
    }
  }

  /// Baixa APENAS o áudio MP3 pelo backend site-baixar-musica,
  /// junto com a capa original e a letra completa, e retorna um Track Offline.
  Future<Track> downloadAudioWithCoverAndLyrics({
    required Track sourceTrack,
    required String serverUrl,
  }) async {
    final base = _normalizeBaseUrl(serverUrl);
    final mediaUrl = _resolveMediaUrl(sourceTrack);
    if (mediaUrl == null) {
      throw Exception('Esta faixa não possui link de origem para download.');
    }

    // Dispara download do MP3, capa e letra em paralelo!
    final mp3Future = http
        .post(
          Uri.parse('$base/download'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'url': mediaUrl,
            'format_id': 'bestaudio',
            'is_audio': true,
          }),
        )
        .timeout(const Duration(minutes: 4));

    final lyricsFuture = _lyricsService.fetchLyrics(
      title: sourceTrack.title,
      artist: sourceTrack.artist,
    );

    final coverFuture = _downloadCoverBytes(sourceTrack.artworkUrl);

    final mp3Resp = await mp3Future;
    if (mp3Resp.statusCode != 200) {
      String detail = 'HTTP ${mp3Resp.statusCode}';
      try {
        final decoded = jsonDecode(mp3Resp.body);
        if (decoded is Map && decoded['detail'] != null) {
          detail = decoded['detail'].toString();
        }
      } catch (_) {}
      throw Exception('Servidor de download falhou: $detail');
    }

    final audioBytes = mp3Resp.bodyBytes;
    if (audioBytes.isEmpty) {
      throw Exception('O servidor retornou um arquivo de áudio vazio.');
    }

    final lyrics = await lyricsFuture;
    Uint8List? coverBytes = await coverFuture;

    // Se a capa não veio pela URL, tenta extrair do MP3 embutido pelo FFmpeg
    if (coverBytes == null || coverBytes.isEmpty) {
      final parsedId3 = parseId3FromBytes(audioBytes);
      coverBytes = parsedId3.artworkBytes;
    }

    final safeBaseName = '${sourceTrack.artist} - ${sourceTrack.title}'
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .trim();
    final fileName = '${safeBaseName.isEmpty ? "musica" : safeBaseName}.mp3';
    final offlineId =
        'offline_dl_${sourceTrack.youtubeId ?? DateTime.now().microsecondsSinceEpoch}';

    if (kIsWeb) {
      return Track(
        id: offlineId,
        title: sourceTrack.title,
        artist: sourceTrack.artist,
        album: sourceTrack.album,
        duration: sourceTrack.duration,
        artworkUrl: sourceTrack.artworkUrl,
        artworkBytes: coverBytes,
        fileName: fileName,
        youtubeId: sourceTrack.youtubeId,
        spotifyUrl: sourceTrack.spotifyUrl,
        embeddedLyrics: lyrics,
        source: TrackSource.local,
        webBytes: audioBytes,
      );
    }

    // iOS / Mobile / Desktop: grava MP3 + capa permanentemente na pasta do app
    final docs = await getApplicationDocumentsDirectory();
    final musicDir =
        Directory('${docs.path}${Platform.pathSeparator}offline_music');
    if (!await musicDir.exists()) {
      await musicDir.create(recursive: true);
    }
    final audioFile = File('${musicDir.path}${Platform.pathSeparator}$fileName');
    await audioFile.writeAsBytes(audioBytes, flush: true);

    String? artworkPath;
    if (coverBytes != null && coverBytes.isNotEmpty) {
      final artDir =
          Directory('${docs.path}${Platform.pathSeparator}offline_artwork');
      if (!await artDir.exists()) {
        await artDir.create(recursive: true);
      }
      final artFile =
          File('${artDir.path}${Platform.pathSeparator}$offlineId.jpg');
      await artFile.writeAsBytes(coverBytes, flush: true);
      artworkPath = artFile.path;
    }

    return Track(
      id: offlineId,
      title: sourceTrack.title,
      artist: sourceTrack.artist,
      album: sourceTrack.album,
      duration: sourceTrack.duration,
      artworkUrl: sourceTrack.artworkUrl,
      artworkPath: artworkPath,
      localPath: audioFile.path,
      fileName: fileName,
      youtubeId: sourceTrack.youtubeId,
      spotifyUrl: sourceTrack.spotifyUrl,
      embeddedLyrics: lyrics,
      source: TrackSource.local,
    );
  }

  Future<Uint8List?> _downloadCoverBytes(String? artworkUrl) async {
    if (artworkUrl == null || artworkUrl.isEmpty) return null;
    try {
      final resp = await http
          .get(Uri.parse(artworkUrl))
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
        return resp.bodyBytes;
      }
    } catch (_) {}
    return null;
  }

  String? _resolveMediaUrl(Track track) {
    if (track.youtubeId != null && track.youtubeId!.isNotEmpty) {
      return 'https://www.youtube.com/watch?v=${track.youtubeId}';
    }
    if (track.spotifyUrl != null && track.spotifyUrl!.isNotEmpty) {
      return track.spotifyUrl;
    }
    return null;
  }

  String _normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return defaultServerUrl;
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }
}
