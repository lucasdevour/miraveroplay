import 'track.dart';

class MusicPlaylist {
  const MusicPlaylist({
    required this.id,
    required this.name,
    required this.tracks,
    required this.accentHex,
    required this.createdAt,
  });

  final String id;
  final String name;
  final List<Track> tracks;
  final int accentHex;
  final DateTime createdAt;

  MusicPlaylist copyWith({
    String? id,
    String? name,
    List<Track>? tracks,
    int? accentHex,
    DateTime? createdAt,
  }) {
    return MusicPlaylist(
      id: id ?? this.id,
      name: name ?? this.name,
      tracks: tracks ?? this.tracks,
      accentHex: accentHex ?? this.accentHex,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'accentHex': accentHex,
      'createdAt': createdAt.toIso8601String(),
      'tracks': tracks.map((t) => t.toJson()).toList(),
    };
  }

  factory MusicPlaylist.fromJson(Map<String, dynamic> json) {
    final rawTracks = (json['tracks'] as List<dynamic>? ?? []);
    return MusicPlaylist(
      id: json['id'] as String,
      name: json['name'] as String,
      accentHex: json['accentHex'] as int? ?? 0xFF00F0FF,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      tracks: rawTracks
          .map((e) => Track.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
