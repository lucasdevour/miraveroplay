import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/playlist.dart';
import '../../domain/models/track.dart';

class LibraryStorageService {
  static const _playlistsKey = 'neon_pulse_playlists_v2';
  static const _listenLaterKey = 'neon_pulse_listen_later_v2';
  static const _favoritesKey = 'neon_pulse_favorites_v2';
  static const _recentKey = 'neon_pulse_recent_v2';

  Future<List<MusicPlaylist>> loadPlaylists() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_playlistsKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => MusicPlaylist.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> savePlaylists(List<MusicPlaylist> playlists) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _playlistsKey,
      jsonEncode(playlists.map((p) => p.toJson()).toList()),
    );
  }

  Future<List<Track>> loadListenLater() => _loadTrackList(_listenLaterKey);
  Future<void> saveListenLater(List<Track> tracks) =>
      _saveTrackList(_listenLaterKey, tracks);

  Future<List<Track>> loadFavorites() => _loadTrackList(_favoritesKey);
  Future<void> saveFavorites(List<Track> tracks) =>
      _saveTrackList(_favoritesKey, tracks);

  Future<List<Track>> loadRecent() => _loadTrackList(_recentKey);
  Future<void> saveRecent(List<Track> tracks) =>
      _saveTrackList(_recentKey, tracks);

  Future<List<Track>> _loadTrackList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => Track.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _saveTrackList(String key, List<Track> tracks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      key,
      jsonEncode(tracks.map((t) => t.toJson()).toList()),
    );
  }
}
