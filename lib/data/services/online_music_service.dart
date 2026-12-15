import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../domain/models/track.dart';

class ResolvedAudioStream {
  const ResolvedAudioStream({
    required this.uri,
    required this.contentLength,
    this.mimeType = 'audio/mp4',
  });

  final Uri uri;
  final int contentLength;
  final String mimeType;
}

class OnlineMusicService {
  static const _webProxyBase = 'http://127.0.0.1:8081';

  static const String iosYoutubeUserAgent =
      'com.google.ios.youtube/20.10.4 (iPhone16,2; U; CPU iOS 18_3_2 like Mac OS X;)';
  static const String _androidYoutubeUserAgent =
      'com.google.android.youtube/20.10.38 (Linux; U; Android 14) gzip';

  Future<List<Track>> searchYouTube(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    if (kIsWeb) {
      return _searchViaWebProxy(trimmed, provider: 'youtube');
    }

    return _searchInnerTubeDirect(trimmed, provider: 'youtube');
  }

  Future<List<Track>> searchSpotifyStyle(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    if (kIsWeb) {
      return _searchViaWebProxy(trimmed, provider: 'spotify');
    }

    if (trimmed.contains('open.spotify.com')) {
      final single = await resolveSpotifyTrackLink(trimmed);
      return single != null ? [single] : [];
    }

    return _searchInnerTubeDirect('$trimmed official audio', provider: 'spotify');
  }

  Future<List<Track>> _searchInnerTubeDirect(
    String query, {
    required String provider,
  }) async {
    final resp = await http.post(
      Uri.parse('https://www.youtube.com/youtubei/v1/search?prettyPrint=false'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'context': {
          'client': {
            'clientName': 'WEB',
            'clientVersion': '2.20250101.00.00',
            'hl': 'pt',
            'gl': 'BR',
          },
        },
        'query': query,
      }),
    );

    if (resp.statusCode != 200) {
      throw Exception('Busca do YouTube falhou (HTTP ${resp.statusCode}).');
    }

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final results = <Track>[];

    void walk(dynamic node) {
      if (results.length >= 18) return;
      if (node is Map<String, dynamic>) {
        final renderer = node['videoRenderer'];
        if (renderer is Map<String, dynamic>) {
          final videoId = renderer['videoId'] as String?;
          final title = _extractText(renderer['title']);
          final author = _extractText(renderer['ownerText']) ??
              _extractText(renderer['longBylineText']) ??
              'YouTube';
          final lengthText = _extractText(renderer['lengthText']);
          final durationMs = _parseDurationMs(lengthText);

          if (videoId != null && title != null && durationMs > 0) {
            results.add(
              Track(
                id: '${provider == 'spotify' ? 'sp_yt' : 'yt'}_$videoId',
                title: title,
                artist: author.replaceAll(' - Topic', ''),
                album:
                    provider == 'spotify' ? 'Spotify Bridge' : 'YouTube Stream',
                duration: Duration(milliseconds: durationMs),
                artworkUrl: 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg',
                youtubeId: videoId,
                source: provider == 'spotify'
                    ? TrackSource.spotify
                    : TrackSource.youtube,
              ),
            );
          }
          return;
        }
        for (final value in node.values) {
          walk(value);
        }
      } else if (node is List) {
        for (final item in node) {
          walk(item);
        }
      }
    }

    walk(data);
    return results;
  }

  String? _extractText(dynamic obj) {
    if (obj is Map<String, dynamic>) {
      if (obj['simpleText'] is String) return obj['simpleText'] as String;
      if (obj['runs'] is List) {
        return (obj['runs'] as List)
            .whereType<Map<String, dynamic>>()
            .map((r) => r['text']?.toString() ?? '')
            .join();
      }
    }
    return null;
  }

  int _parseDurationMs(String? text) {
    if (text == null || text.trim().isEmpty) return 0;
    final parts = text.trim().split(':').map(int.tryParse).toList();
    if (parts.any((p) => p == null)) return 0;
    if (parts.length == 2) {
      return (parts[0]! * 60 + parts[1]!) * 1000;
    }
    if (parts.length == 3) {
      return (parts[0]! * 3600 + parts[1]! * 60 + parts[2]!) * 1000;
    }
    return 0;
  }

  Future<List<Track>> _searchViaWebProxy(
    String query, {
    required String provider,
  }) async {
    final uri = Uri.parse(
      '$_webProxyBase/search?q=${Uri.encodeQueryComponent(query)}&provider=$provider',
    );
    final resp = await http.get(uri);
    if (resp.statusCode != 200) {
      throw Exception('Proxy local retornou HTTP ${resp.statusCode}.');
    }
    final list = jsonDecode(resp.body) as List<dynamic>;
    return list
        .map((item) => Track.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Track?> resolveSpotifyTrackLink(String spotifyUrl) async {
    final cleanUrl = spotifyUrl.trim();
    if (!cleanUrl.contains('spotify.com')) {
      throw const FormatException(
        'Cole um link válido do Spotify (ex: https://open.spotify.com/track/...)',
      );
    }

    final oembedUri = Uri.parse(
      'https://open.spotify.com/oembed?url=${Uri.encodeComponent(cleanUrl)}',
    );
    final response = await http.get(oembedUri);
    if (response.statusCode != 200) {
      throw Exception(
        'Não foi possível ler os dados desse link do Spotify (HTTP ${response.statusCode}).',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final rawTitle = (data['title'] as String? ?? 'Faixa Spotify').trim();
    final thumbnail = data['thumbnail_url'] as String?;

    String artist = 'Spotify';
    String title = rawTitle;

    try {
      final pageResp = await http.get(Uri.parse(cleanUrl));
      if (pageResp.statusCode == 200) {
        final match = RegExp(
          r'<meta property="og:description" content="([^"]+)"',
        ).firstMatch(pageResp.body);
        if (match != null) {
          final desc = match.group(1) ?? '';
          final parts = desc.split('·');
          if (parts.isNotEmpty && parts.first.trim().isNotEmpty) {
            artist = parts.first.trim();
          }
        }
      }
    } catch (_) {}

    String? matchedYoutubeId;
    Duration matchedDuration = Duration.zero;
    try {
      final matches = await _searchInnerTubeDirect(
        '$title $artist audio',
        provider: 'spotify',
      );
      if (matches.isNotEmpty) {
        matchedYoutubeId = matches.first.youtubeId;
        matchedDuration = matches.first.duration;
      }
    } catch (e) {
      debugPrint('Falha ao parear Spotify com YouTube: $e');
    }

    return Track(
      id: 'sp_${cleanUrl.hashCode}',
      title: title,
      artist: artist,
      album: 'Spotify → Stream',
      duration: matchedDuration,
      artworkUrl: thumbnail,
      youtubeId: matchedYoutubeId,
      spotifyUrl: cleanUrl,
      source: TrackSource.spotify,
    );
  }

  Future<String> resolveVideoId(Track track) async {
    final existing = track.youtubeId;
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final fallback = await _searchInnerTubeDirect(
      '${track.title} ${track.artist} audio',
      provider: 'youtube',
    );
    final match = fallback.firstWhere(
      (t) => t.youtubeId != null && t.youtubeId!.isNotEmpty,
      orElse: () => throw Exception(
        'Nenhum stream de áudio encontrado para "${track.title}".',
      ),
    );
    return match.youtubeId!;
  }

  /// Quando o dono de um clipe oficial bloqueia reprodução incorporada (Erro 101/150),
  /// busca automaticamente uma versão áudio/letra incorporável da mesma música.
  Future<String?> findEmbeddableAlternativeVideoId(
    Track track, {
    required String excludeVideoId,
  }) async {
    try {
      final results = await _searchInnerTubeDirect(
        '${track.title} ${track.artist} lyrics audio',
        provider: 'youtube',
      );
      for (final item in results) {
        final id = item.youtubeId;
        if (id != null && id.isNotEmpty && id != excludeVideoId) {
          return id;
        }
      }
    } catch (_) {}
    return null;
  }

  /// Verifica em até 1,4s se o servidor PC (site-baixar-musica) está online no Wi-Fi
  /// e suporta streaming nativo (`/stream/<id>.m4a`).
  Future<Uri?> checkPcServerStreamUrl({
    required String serverUrl,
    required String videoId,
  }) async {
    final trimmed = serverUrl.trim();
    if (trimmed.isEmpty) return null;
    final base = trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
    final parsed = Uri.tryParse(base);
    if (parsed == null || !parsed.hasScheme || parsed.host.isEmpty) {
      return null;
    }

    // No iPhone/Mobile, 127.0.0.1 / localhost aponta para o próprio celular, não para o PC.
    if (!kIsWeb &&
        (parsed.host == '127.0.0.1' ||
            parsed.host.toLowerCase() == 'localhost')) {
      return null;
    }

    try {
      final healthResp = await http
          .get(Uri.parse('$base/health'))
          .timeout(const Duration(milliseconds: 1400));
      if (healthResp.statusCode == 200) {
        final data = jsonDecode(healthResp.body);
        if (data is Map<String, dynamic> && data['stream'] == true) {
          return Uri.parse('$base/stream/$videoId.m4a');
        }
      }
    } catch (_) {}
    return null;
  }

  Future<Uri> getAudioStreamUrl(Track track) async {
    final resolved = await getAudioStream(track);
    return resolved.uri;
  }

  Future<ResolvedAudioStream> getAudioStream(Track track) async {
    String? videoId = track.youtubeId;

    if (kIsWeb) {
      if (videoId == null || videoId.isEmpty) {
        throw Exception('ID do stream não encontrado para "${track.title}".');
      }
      return ResolvedAudioStream(
        uri: Uri.parse('$_webProxyBase/stream?id=$videoId'),
        contentLength: 0,
      );
    }

    if (videoId == null || videoId.isEmpty) {
      final fallback = await _searchInnerTubeDirect(
        '${track.title} ${track.artist} audio',
        provider: 'youtube',
      );
      if (fallback.isEmpty) {
        throw Exception(
          'Nenhum stream de áudio encontrado para "${track.title}".',
        );
      }
      videoId = fallback.first.youtubeId;
    }

    // 1) Tenta cliente nativo IOS_20 (retorna audio/mp4 compatível direto com AVPlayer do iPhone)
    final iosStream = await _fetchInnerTubeAudioStream(
      videoId: videoId!,
      userAgent: iosYoutubeUserAgent,
      clientNameHeader: '5',
      clientPayload: const {
        'clientName': 'IOS',
        'clientVersion': '20.10.4',
        'deviceMake': 'Apple',
        'deviceModel': 'iPhone16,2',
        'osName': 'iPhone',
        'osVersion': '18.3.2.22D82',
        'hl': 'pt',
        'gl': 'BR',
      },
    );
    if (iosStream != null) return iosStream;

    // 2) Fallback automático para cliente ANDROID_20
    final androidStream = await _fetchInnerTubeAudioStream(
      videoId: videoId,
      userAgent: _androidYoutubeUserAgent,
      clientNameHeader: '3',
      clientPayload: const {
        'clientName': 'ANDROID',
        'clientVersion': '20.10.38',
        'androidSdkVersion': 34,
        'osName': 'Android',
        'osVersion': '14',
        'hl': 'pt',
        'gl': 'BR',
      },
    );
    if (androidStream != null) return androidStream;

    throw Exception(
      'Stream de áudio temporariamente indisponível para "${track.title}".',
    );
  }

  Future<ResolvedAudioStream?> _fetchInnerTubeAudioStream({
    required String videoId,
    required String userAgent,
    required String clientNameHeader,
    required Map<String, dynamic> clientPayload,
  }) async {
    try {
      final resp = await http
          .post(
            Uri.parse(
              'https://www.youtube.com/youtubei/v1/player?prettyPrint=false',
            ),
            headers: {
              'Content-Type': 'application/json',
              'User-Agent': userAgent,
              'X-Youtube-Client-Name': clientNameHeader,
            },
            body: jsonEncode({
              'context': {'client': clientPayload},
              'videoId': videoId,
              'contentCheckOk': true,
              'racyCheckOk': true,
            }),
          )
          .timeout(const Duration(seconds: 12));

      if (resp.statusCode != 200) return null;

      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final streamingData = data['streamingData'] as Map<String, dynamic>?;
      if (streamingData == null) return null;

      final adaptive =
          (streamingData['adaptiveFormats'] as List<dynamic>?) ?? const [];

      ResolvedAudioStream? bestMp4;
      int bestMp4Bitrate = -1;
      ResolvedAudioStream? fallbackAudio;
      int fallbackBitrate = -1;

      for (final raw in adaptive) {
        if (raw is! Map<String, dynamic>) continue;
        final url = raw['url'] as String?;
        if (url == null || url.isEmpty || !url.startsWith('http')) continue;

        final mime = (raw['mimeType'] as String? ?? '').toLowerCase();
        final bitrate = (raw['bitrate'] as num?)?.toInt() ?? 0;
        final contentLen =
            int.tryParse(raw['contentLength']?.toString() ?? '') ?? 0;

        if (mime.startsWith('audio/mp4')) {
          if (bitrate > bestMp4Bitrate) {
            bestMp4Bitrate = bitrate;
            bestMp4 = ResolvedAudioStream(
              uri: Uri.parse(url),
              contentLength: contentLen,
              mimeType: 'audio/mp4',
            );
          }
        } else if (mime.startsWith('audio/')) {
          if (bitrate > fallbackBitrate) {
            fallbackBitrate = bitrate;
            fallbackAudio = ResolvedAudioStream(
              uri: Uri.parse(url),
              contentLength: contentLen,
              mimeType: mime.split(';').first,
            );
          }
        }
      }

      if (bestMp4 != null) return bestMp4;
      if (fallbackAudio != null) return fallbackAudio;

      final hls = streamingData['hlsManifestUrl'] as String?;
      if (hls != null && hls.startsWith('http')) {
        return ResolvedAudioStream(
          uri: Uri.parse(hls),
          contentLength: 0,
          mimeType: 'application/x-mpegURL',
        );
      }
    } catch (e) {
      debugPrint('InnerTube player error ($clientNameHeader): $e');
    }
    return null;
  }

  void dispose() {}
}
