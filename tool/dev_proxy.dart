import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

final Map<String, ({Uri url, DateTime expiresAt})> _streamCache = {};

Future<void> main() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8081);
  stdout.writeln('Neon Pulse Dev Proxy (InnerTube + yt-dlp) em http://127.0.0.1:8081');

  await for (final request in server) {
    request.response.headers
      ..set('Access-Control-Allow-Origin', '*')
      ..set('Access-Control-Allow-Methods', 'GET, OPTIONS')
      ..set('Access-Control-Allow-Headers', 'Origin, Content-Type, Range')
      ..set('Access-Control-Expose-Headers', 'Content-Length, Content-Range');

    if (request.method == 'OPTIONS') {
      request.response.statusCode = HttpStatus.noContent;
      await request.response.close();
      continue;
    }

    try {
      final path = request.uri.path;
      if (path == '/search') {
        final query = (request.uri.queryParameters['q'] ?? '').trim();
        final provider = request.uri.queryParameters['provider'] ?? 'youtube';

        if (query.isEmpty) {
          await _sendJson(request.response, []);
          continue;
        }

        if (provider == 'spotify' && query.contains('open.spotify.com')) {
          final track = await _resolveSpotifyLink(query);
          await _sendJson(request.response, track != null ? [track] : []);
          continue;
        }

        final searchTerm =
            provider == 'spotify' ? '$query official audio' : query;
        final list = await _searchInnerTube(searchTerm, provider: provider);
        await _sendJson(request.response, list);
      } else if (path == '/stream') {
        final videoId = request.uri.queryParameters['id'] ?? '';
        if (videoId.isEmpty) {
          request.response.statusCode = HttpStatus.badRequest;
          await request.response.close();
          continue;
        }

        final streamUrl = await _resolveAudioUrlWithYtDlp(videoId);
        final client = http.Client();
        try {
          final upstreamReq = http.Request('GET', streamUrl);
          final rangeHeader = request.headers.value('range');
          if (rangeHeader != null) {
            upstreamReq.headers['Range'] = rangeHeader;
          }
          upstreamReq.headers['User-Agent'] =
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36';

          final upstreamResp = await client.send(upstreamReq);
          request.response.statusCode = upstreamResp.statusCode;

          final contentType =
              upstreamResp.headers['content-type'] ?? 'audio/mp4';
          request.response.headers.set('Content-Type', contentType);
          request.response.headers.set('Accept-Ranges', 'bytes');

          final contentLength = upstreamResp.headers['content-length'];
          if (contentLength != null) {
            request.response.headers.set('Content-Length', contentLength);
          }
          final contentRange = upstreamResp.headers['content-range'];
          if (contentRange != null) {
            request.response.headers.set('Content-Range', contentRange);
          }

          await upstreamResp.stream.pipe(request.response);
        } finally {
          client.close();
        }
      } else {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
      }
    } catch (e) {
      stderr.writeln('Proxy error: $e');
      try {
        request.response.statusCode = HttpStatus.internalServerError;
        request.response.write(jsonEncode({'error': e.toString()}));
        await request.response.close();
      } catch (_) {}
    }
  }
}

Future<List<Map<String, dynamic>>> _searchInnerTube(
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
    throw Exception('InnerTube search falhou (HTTP ${resp.statusCode})');
  }

  final data = jsonDecode(resp.body) as Map<String, dynamic>;
  final results = <Map<String, dynamic>>[];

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

        // Ignora lives sem duração
        if (videoId != null && title != null && durationMs > 0) {
          results.add({
            'id': '${provider == 'spotify' ? 'sp_yt' : 'yt'}_$videoId',
            'title': title,
            'artist': author.replaceAll(' - Topic', ''),
            'album':
                provider == 'spotify' ? 'Spotify Bridge' : 'YouTube Stream',
            'durationMs': durationMs,
            'artworkUrl': 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg',
            'youtubeId': videoId,
            'source': provider == 'spotify' ? 'spotify' : 'youtube',
          });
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

Future<Uri> _resolveAudioUrlWithYtDlp(String videoId) async {
  final cached = _streamCache[videoId];
  if (cached != null && DateTime.now().isBefore(cached.expiresAt)) {
    return cached.url;
  }

  final proc = await Process.run('yt-dlp', [
    '-f',
    'bestaudio[ext=m4a]/bestaudio',
    '-g',
    '--no-warnings',
    '--no-playlist',
    'https://www.youtube.com/watch?v=$videoId',
  ]);

  if (proc.exitCode != 0) {
    throw Exception('yt-dlp falhou: ${proc.stderr}');
  }

  final rawUrl = proc.stdout.toString().trim().split('\n').first.trim();
  if (rawUrl.isEmpty) {
    throw Exception('yt-dlp não retornou URL de áudio.');
  }

  final uri = Uri.parse(rawUrl);
  _streamCache[videoId] = (
    url: uri,
    expiresAt: DateTime.now().add(const Duration(minutes: 45)),
  );
  return uri;
}

Future<Map<String, dynamic>?> _resolveSpotifyLink(String url) async {
  final oembed = Uri.parse(
    'https://open.spotify.com/oembed?url=${Uri.encodeComponent(url)}',
  );
  final resp = await http.get(oembed);
  if (resp.statusCode != 200) return null;

  final data = jsonDecode(resp.body) as Map<String, dynamic>;
  final title = (data['title'] as String? ?? 'Faixa Spotify').trim();
  final thumb = data['thumbnail_url'] as String?;

  String artist = 'Spotify';
  try {
    final page = await http.get(Uri.parse(url));
    if (page.statusCode == 200) {
      final m = RegExp(r'<meta property="og:description" content="([^"]+)"')
          .firstMatch(page.body);
      if (m != null) {
        final part = (m.group(1) ?? '').split('·').first.trim();
        if (part.isNotEmpty) artist = part;
      }
    }
  } catch (_) {}

  String? ytId;
  int durationMs = 0;
  final matches = await _searchInnerTube('$title $artist audio', provider: 'spotify');
  if (matches.isNotEmpty) {
    ytId = matches.first['youtubeId'] as String?;
    durationMs = matches.first['durationMs'] as int? ?? 0;
  }

  return {
    'id': 'sp_${url.hashCode}',
    'title': title,
    'artist': artist,
    'album': 'Spotify → Stream',
    'durationMs': durationMs,
    'artworkUrl': thumb,
    'youtubeId': ytId,
    'spotifyUrl': url,
    'source': 'spotify',
  };
}

Future<void> _sendJson(HttpResponse response, Object data) async {
  response.headers.contentType = ContentType.json;
  response.write(jsonEncode(data));
  await response.close();
}
