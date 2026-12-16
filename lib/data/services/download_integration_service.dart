import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../domain/models/track.dart';
import 'id3_bytes_parser.dart';
import 'local_music_service.dart';
import 'lyrics_service.dart';
import 'online_music_service.dart';

class DownloadIntegrationService {
  DownloadIntegrationService({
    required this._lyricsService,
    required this._onlineService,
  });

  final LyricsService _lyricsService;
  final OnlineMusicService _onlineService;

  static String get defaultServerUrl =>
      kIsWeb ? 'http://127.0.0.1:8000' : 'http://192.168.0.155:8000';

  Future<bool> testConnection(String serverUrl) async {
    final base = _normalizeBaseUrl(serverUrl);
    try {
      final healthResp = await http
          .get(Uri.parse('$base/health'))
          .timeout(const Duration(seconds: 3));
      if (healthResp.statusCode == 200) return true;
    } catch (_) {}
    try {
      final resp = await http
          .get(Uri.parse('$base/'))
          .timeout(const Duration(seconds: 4));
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

    final lyricsFuture = _lyricsService.fetchLyrics(
      title: sourceTrack.title,
      artist: sourceTrack.artist,
    );

    final coverFuture = _downloadCoverBytes(sourceTrack.artworkUrl);

    Uint8List audioBytes = Uint8List(0);
    String ext = 'mp3';

    try {
      final mp3Resp = await http
          .post(
            Uri.parse('$base/download'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'url': mediaUrl,
              'format_id': 'bestaudio',
              'is_audio': true,
            }),
          )
          .timeout(const Duration(seconds: 25));

      if (mp3Resp.statusCode == 200 && mp3Resp.bodyBytes.isNotEmpty) {
        audioBytes = mp3Resp.bodyBytes;
      }
    } catch (_) {
      // Se o servidor PC site-baixar-musica estiver offline (ex: 4G/5G na rua),
      // faz download direto do stream M4A nativo no iPhone!
    }

    if (audioBytes.isEmpty && !kIsWeb) {
      try {
        final stream = await _onlineService.getAudioStream(sourceTrack);
        audioBytes = await _downloadInChunks(stream);
        ext = 'm4a';
      } catch (e) {
        throw Exception(
          'Para baixar a música completa em MP3 + capa + letra, conecte no Wi-Fi de casa com o servidor site-baixar-musica aberto em $base.',
        );
      }
    }

    if (audioBytes.isEmpty) {
      throw Exception(
        'Não foi possível baixar o áudio. Verifique a conexão ou o servidor de download.',
      );
    }

    final lyrics = await lyricsFuture;
    Uint8List? coverBytes = await coverFuture;

    // Se a capa não veio pela URL, tenta extrair do MP3 embutido pelo FFmpeg
    if (coverBytes == null || coverBytes.isEmpty) {
      final parsedId3 = parseId3FromBytes(audioBytes);
      coverBytes = parsedId3.artworkBytes;
    }

    final repaired = LocalMusicService.repairArtistAndTitle(
      artist: sourceTrack.artist,
      title: sourceTrack.title,
    );
    final cleanArtist = repaired.$1;
    final cleanTitle = repaired.$2;

    final safeBaseName = '$cleanArtist - $cleanTitle'
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .trim();
    final fileName = '${safeBaseName.isEmpty ? "musica" : safeBaseName}.$ext';
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final offlineId =
        'offline_dl_${sourceTrack.youtubeId ?? DateTime.now().microsecondsSinceEpoch}';

    if (kIsWeb) {
      return Track(
        id: offlineId,
        title: cleanTitle,
        artist: cleanArtist,
        album: sourceTrack.album,
        duration: sourceTrack.duration,
        artworkUrl: sourceTrack.artworkUrl,
        artworkBytes: coverBytes,
        fileName: fileName,
        youtubeId: sourceTrack.youtubeId,
        spotifyUrl: sourceTrack.spotifyUrl,
        embeddedLyrics: lyrics,
        addedAtMs: nowMs,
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
      title: cleanTitle,
      artist: cleanArtist,
      album: sourceTrack.album,
      duration: sourceTrack.duration,
      artworkUrl: sourceTrack.artworkUrl,
      artworkPath: artworkPath,
      localPath: audioFile.path,
      fileName: fileName,
      youtubeId: sourceTrack.youtubeId,
      spotifyUrl: sourceTrack.spotifyUrl,
      embeddedLyrics: lyrics,
      addedAtMs: nowMs,
      source: TrackSource.local,
    );
  }

  Future<Uint8List> _downloadInChunks(ResolvedAudioStream stream) async {
    const chunkSize = 512 * 1024; // 512 KB por pedaço
    final builder = BytesBuilder(copy: false);
    final client = http.Client();

    try {
      final total = stream.contentLength;
      if (total <= 0) {
        final resp = await client.get(
          stream.uri,
          headers: const {
            'Range': 'bytes=0-524287',
            'User-Agent': OnlineMusicService.iosYoutubeUserAgent,
          },
        );
        if (resp.statusCode != 200 && resp.statusCode != 206) {
          throw Exception('Falha ao baixar áudio (HTTP ${resp.statusCode}).');
        }
        builder.add(resp.bodyBytes);
        return builder.takeBytes();
      }

      int cursor = 0;
      while (cursor < total) {
        final end = math.min(cursor + chunkSize - 1, total - 1);
        final resp = await client.get(
          stream.uri,
          headers: {
            'Range': 'bytes=$cursor-$end',
            'User-Agent': OnlineMusicService.iosYoutubeUserAgent,
          },
        ).timeout(const Duration(seconds: 20));

        if (resp.statusCode != 200 && resp.statusCode != 206) {
          throw Exception(
            'Falha ao baixar chunk $cursor-$end (HTTP ${resp.statusCode}).',
          );
        }
        if (resp.bodyBytes.isEmpty) break;
        builder.add(resp.bodyBytes);
        cursor += resp.bodyBytes.length;
      }

      return builder.takeBytes();
    } finally {
      client.close();
    }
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
