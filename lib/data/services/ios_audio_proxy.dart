import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'online_music_service.dart';

class _ProxiedStreamEntry {
  const _ProxiedStreamEntry({
    required this.upstreamUrl,
    required this.contentLength,
    required this.mimeType,
  });

  final Uri upstreamUrl;
  final int contentLength;
  final String mimeType;
}

/// Micro servidor HTTP local que roda DENTRO do próprio app no iOS.
/// Entrega uma URL terminada em `.m4a` (nativa pro AVPlayer) e traduz
/// qualquer leitura do AVPlayer em requisições chunked de 512 KB com header
/// `Range: bytes=start-end` (evitando 100% o HTTP 403 / (-1) unknown error).
class LocalIosAudioProxy {
  static const int _chunkSize = 512 * 1024; // 512 KB por chunk

  HttpServer? _server;
  final Map<String, _ProxiedStreamEntry> _entries = {};
  int _counter = 0;

  Future<void> _ensureStarted() async {
    if (kIsWeb || _server != null) return;
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server!.listen(_handleRequest);
  }

  Future<Uri> registerStream({
    required Uri upstreamUrl,
    required int contentLength,
    String mimeType = 'audio/mp4',
  }) async {
    await _ensureStarted();
    final token = 't${++_counter}_${DateTime.now().millisecondsSinceEpoch}';
    // Mantém apenas as últimas 5 entradas em memória
    if (_entries.length > 5) {
      _entries.remove(_entries.keys.first);
    }
    _entries[token] = _ProxiedStreamEntry(
      upstreamUrl: upstreamUrl,
      contentLength: contentLength,
      mimeType: mimeType,
    );
    final port = _server!.port;
    return Uri.parse('http://127.0.0.1:$port/$token.m4a');
  }

  Future<void> _handleRequest(HttpRequest request) async {
    final segments = request.uri.pathSegments;
    if (segments.isEmpty) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }

    final rawName = segments.first;
    final token = rawName.endsWith('.m4a')
        ? rawName.substring(0, rawName.length - 4)
        : rawName;
    final entry = _entries[token];

    if (entry == null) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }

    final total = entry.contentLength;
    int start = 0;
    int end = total > 0 ? total - 1 : _chunkSize - 1;
    bool isRangeRequest = false;

    final rangeHeader = request.headers.value(HttpHeaders.rangeHeader);
    if (rangeHeader != null && rangeHeader.startsWith('bytes=')) {
      isRangeRequest = true;
      final rangePart = rangeHeader.substring(6).split(',').first.trim();
      final bounds = rangePart.split('-');
      final parsedStart = int.tryParse(bounds[0].trim());
      final parsedEnd =
          bounds.length > 1 ? int.tryParse(bounds[1].trim()) : null;

      if (parsedStart != null) {
        start = parsedStart.clamp(0, math.max(0, total - 1));
      }
      if (parsedEnd != null) {
        end = total > 0 ? parsedEnd.clamp(start, total - 1) : parsedEnd;
      } else if (total > 0) {
        end = total - 1;
      }
    }

    final lengthToSend = (end - start) + 1;

    request.response.headers
      ..set(HttpHeaders.contentTypeHeader, entry.mimeType)
      ..set(HttpHeaders.acceptRangesHeader, 'bytes')
      ..set(HttpHeaders.contentLengthHeader, lengthToSend.toString());

    if (isRangeRequest && total > 0) {
      request.response.statusCode = HttpStatus.partialContent;
      request.response.headers.set(
        HttpHeaders.contentRangeHeader,
        'bytes $start-$end/$total',
      );
    } else {
      request.response.statusCode = HttpStatus.ok;
    }

    if (request.method == 'HEAD') {
      await request.response.close();
      return;
    }

    final client = http.Client();
    try {
      int cursor = start;
      while (cursor <= end) {
        final chunkEnd = math.min(cursor + _chunkSize - 1, end);
        final chunkResp = await client.get(
          entry.upstreamUrl,
          headers: {
            'Range': 'bytes=$cursor-$chunkEnd',
            'User-Agent': OnlineMusicService.iosYoutubeUserAgent,
          },
        ).timeout(const Duration(seconds: 15));

        if (chunkResp.statusCode != 200 && chunkResp.statusCode != 206) {
          break;
        }
        if (chunkResp.bodyBytes.isEmpty) {
          break;
        }

        request.response.add(chunkResp.bodyBytes);
        await request.response.flush();
        cursor += chunkResp.bodyBytes.length;
      }
    } catch (_) {
      // Cliente (AVPlayer) fechou a conexão ou deu seek para outra posição — normal!
    } finally {
      client.close();
      try {
        await request.response.close();
      } catch (_) {}
    }
  }

  Future<void> dispose() async {
    _entries.clear();
    await _server?.close(force: true);
    _server = null;
  }
}
