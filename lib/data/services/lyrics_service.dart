import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class LyricsService {
  Future<String?> fetchLyrics({
    required String title,
    required String artist,
  }) async {
    final cleanTitle = title
        .replaceAll(RegExp(r'\(.*?\)|\[.*?\]'), '')
        .replaceAll(
          RegExp(r'official\s*(video|audio|lyric|music\s*video)',
              caseSensitive: false),
          '',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    final cleanArtist = artist
        .replaceAll(' - Topic', '')
        .replaceAll('Arquivo Local', '')
        .trim();

    // 1) Tenta busca com artista + título; se não achar, tenta só com o título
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

  Future<String?> _queryLrcLib(Map<String, String> params) async {
    final uri = Uri.https('lrclib.net', '/api/search', params);
    try {
      final response = await http.get(
        uri,
        headers: kIsWeb ? null : const {'User-Agent': 'NeonPulse/1.0'},
      );
      if (response.statusCode != 200) return null;

      final list = jsonDecode(response.body) as List<dynamic>;
      if (list.isEmpty) return null;

      for (final item in list) {
        final map = item as Map<String, dynamic>;
        final plain = map['plainLyrics'] as String?;
        final synced = map['syncedLyrics'] as String?;
        if (plain != null && plain.trim().isNotEmpty) return plain.trim();
        if (synced != null && synced.trim().isNotEmpty) {
          return synced.replaceAll(RegExp(r'\[\d+:\d+\.\d+\]\s*'), '').trim();
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
