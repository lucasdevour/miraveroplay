import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class LrcLine {
  const LrcLine({required this.timestamp, required this.text});

  final Duration timestamp;
  final String text;
}

class LyricsResult {
  const LyricsResult({required this.plainText, this.syncedLines = const []});

  final String plainText;
  final List<LrcLine> syncedLines;

  bool get isSynced => syncedLines.isNotEmpty;
}

class LyricsService {
  static final RegExp _lrcLineRegex = RegExp(
    r'\[(\d{1,2}):(\d{2})(?:[.:](\d{1,3}))?\]\s*(.*)',
  );

  static List<LrcLine> parseLrcLines(String rawLrc) {
    final lines = <LrcLine>[];
    for (final raw in rawLrc.split('\n')) {
      final match = _lrcLineRegex.firstMatch(raw.trim());
      if (match == null) continue;
      final minutes = int.tryParse(match.group(1) ?? '0') ?? 0;
      final seconds = int.tryParse(match.group(2) ?? '0') ?? 0;
      final fracStr = (match.group(3) ?? '0').padRight(3, '0');
      final millis = int.tryParse(fracStr.substring(0, 3)) ?? 0;
      final text = (match.group(4) ?? '').trim();
      if (text.isEmpty) continue;
      lines.add(
        LrcLine(
          timestamp: Duration(
            minutes: minutes,
            seconds: seconds,
            milliseconds: millis,
          ),
          text: text,
        ),
      );
    }
    lines.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return lines;
  }

  Future<String?> fetchLyrics({
    required String title,
    required String artist,
  }) async {
    final result = await fetchLyricsDetailed(title: title, artist: artist);
    return result?.plainText;
  }

  Future<LyricsResult?> fetchLyricsDetailed({
    required String title,
    required String artist,
  }) async {
    final cleanArtist = artist
        .replaceAll(' - Topic', '')
        .replaceAll('Arquivo Local', '')
        .trim();

    var cleanTitle = title
        .replaceAll(RegExp(r'\(.*?\)|\[.*?\]'), '')
        .replaceAll(
          RegExp(
            r'official\s*(video|audio|lyric|music\s*video)',
            caseSensitive: false,
          ),
          '',
        )
        .replaceAll(RegExp(r'\s*\|.*$'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    // Remove "- Artista" do final ou "Artista -" do início quando vem do YouTube
    if (cleanArtist.isNotEmpty) {
      final escaped = RegExp.escape(cleanArtist);
      cleanTitle = cleanTitle
          .replaceAll(
            RegExp(r'\s*[-–—]\s*' + escaped + r'$', caseSensitive: false),
            '',
          )
          .replaceAll(
            RegExp(r'^' + escaped + r'\s*[-–—]\s*', caseSensitive: false),
            '',
          )
          .trim();
    }
    if (cleanTitle.contains(' - ')) {
      final parts = cleanTitle.split(' - ');
      if (parts.first.trim().length >= 2 && parts.last.trim().length >= 2) {
        cleanTitle = parts.first.trim();
      }
    }

    final queries = <Map<String, String>>[
      if (cleanArtist.isNotEmpty)
        {'track_name': cleanTitle, 'artist_name': cleanArtist},
      {'q': cleanArtist.isNotEmpty ? '$cleanTitle $cleanArtist' : cleanTitle},
      {'q': cleanTitle},
    ];

    for (final params in queries) {
      final found = await _queryLrcLib(params);
      if (found != null) return found;
    }
    return null;
  }

  Future<LyricsResult?> _queryLrcLib(Map<String, String> params) async {
    final uri = Uri.https('lrclib.net', '/api/search', params);
    try {
      final response = await http
          .get(
            uri,
            headers: kIsWeb ? null : const {'User-Agent': 'Miraveroplay/1.0'},
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;

      final list = jsonDecode(response.body) as List<dynamic>;
      if (list.isEmpty) return null;

      for (final item in list) {
        final map = item as Map<String, dynamic>;
        final synced = map['syncedLyrics'] as String?;
        final plain = map['plainLyrics'] as String?;

        if (synced != null && synced.trim().isNotEmpty) {
          final parsed = parseLrcLines(synced);
          final cleaned = synced
              .replaceAll(RegExp(r'\[\d+:\d+(?:[.:]\d+)?\]\s*'), '')
              .trim();
          return LyricsResult(
            plainText: (plain != null && plain.trim().isNotEmpty)
                ? plain.trim()
                : cleaned,
            syncedLines: parsed,
          );
        }
        if (plain != null && plain.trim().isNotEmpty) {
          return LyricsResult(plainText: plain.trim());
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
