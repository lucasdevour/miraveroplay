import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../../domain/models/track.dart';

class OnlineMusicService {
  OnlineMusicService() : _yt = YoutubeExplode();

  static const _webProxyBase = 'http://127.0.0.1:8081';

  final YoutubeExplode _yt;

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
      Uri.parse('https://www.youtube.com/youtubei/v1/search'),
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

  Future<Uri> getAudioStreamUrl(Track track) async {
    String? videoId = track.youtubeId;

    if (kIsWeb) {
      if (videoId == null || videoId.isEmpty) {
        throw Exception('ID do stream não encontrado para "${track.title}".');
      }
      return Uri.parse('$_webProxyBase/stream?id=$videoId');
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

    final manifest = await _yt.videos.streamsClient.getManifest(videoId!);
    final audioStreams = manifest.audioOnly;
    if (audioStreams.isEmpty) {
      throw Exception('Stream de áudio indisponível para esta faixa.');
    }

    final mp4Audio = audioStreams
        .where((s) => s.container.name.toLowerCase() == 'mp4')
        .toList();

    final bestStream = mp4Audio.isNotEmpty
        ? mp4Audio.withHighestBitrate()
        : audioStreams.withHighestBitrate();

    return bestStream.url;
  }

  void dispose() {
    _yt.close();
  }
}
