import 'dart:typed_data';

enum TrackSource { local, youtube, spotify }

enum PlaybackMode { offline, online }

enum OnlineProvider { youtube, spotify }

enum OfflineSortOrder {
  newest,
  oldest,
  titleAsc,
  titleDesc,
  artistAsc,
  albumAsc,
}

class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.source,
    this.album = 'Single',
    this.duration = Duration.zero,
    this.artworkUrl,
    this.artworkPath,
    this.artworkBytes,
    this.localPath,
    this.fileName,
    this.youtubeId,
    this.spotifyUrl,
    this.embeddedLyrics,
    this.isFavorite = false,
    this.addedAtMs,
    this.webBytes,
  });

  final String id;
  final String title;
  final String artist;
  final String album;
  final Duration duration;
  final String? artworkUrl;
  final String? artworkPath;
  final Uint8List? artworkBytes;
  final String? localPath;
  final String? fileName;
  final String? youtubeId;
  final String? spotifyUrl;
  final String? embeddedLyrics;
  final TrackSource source;
  final bool isFavorite;
  final int? addedAtMs;
  final Uint8List? webBytes;

  bool get isOffline => source == TrackSource.local;

  Track copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    Duration? duration,
    String? artworkUrl,
    String? artworkPath,
    Uint8List? artworkBytes,
    String? localPath,
    String? fileName,
    String? youtubeId,
    String? spotifyUrl,
    String? embeddedLyrics,
    TrackSource? source,
    bool? isFavorite,
    int? addedAtMs,
    Uint8List? webBytes,
  }) {
    return Track(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      duration: duration ?? this.duration,
      artworkUrl: artworkUrl ?? this.artworkUrl,
      artworkPath: artworkPath ?? this.artworkPath,
      artworkBytes: artworkBytes ?? this.artworkBytes,
      localPath: localPath ?? this.localPath,
      fileName: fileName ?? this.fileName,
      youtubeId: youtubeId ?? this.youtubeId,
      spotifyUrl: spotifyUrl ?? this.spotifyUrl,
      embeddedLyrics: embeddedLyrics ?? this.embeddedLyrics,
      source: source ?? this.source,
      isFavorite: isFavorite ?? this.isFavorite,
      addedAtMs: addedAtMs ?? this.addedAtMs,
      webBytes: webBytes ?? this.webBytes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'durationMs': duration.inMilliseconds,
      'artworkUrl': artworkUrl,
      'artworkPath': artworkPath,
      'localPath': localPath,
      'fileName': fileName,
      'youtubeId': youtubeId,
      'spotifyUrl': spotifyUrl,
      'embeddedLyrics': embeddedLyrics,
      'source': source.name,
      'isFavorite': isFavorite,
      'addedAtMs': addedAtMs,
    };
  }

  factory Track.fromJson(Map<String, dynamic> json) {
    return Track(
      id: json['id'] as String,
      title: json['title'] as String,
      artist: json['artist'] as String? ?? 'Artista Desconhecido',
      album: json['album'] as String? ?? 'Local',
      duration: Duration(milliseconds: json['durationMs'] as int? ?? 0),
      artworkUrl: json['artworkUrl'] as String?,
      artworkPath: json['artworkPath'] as String?,
      localPath: json['localPath'] as String?,
      fileName: json['fileName'] as String?,
      youtubeId: json['youtubeId'] as String?,
      spotifyUrl: json['spotifyUrl'] as String?,
      embeddedLyrics: json['embeddedLyrics'] as String?,
      source: TrackSource.values.firstWhere(
        (e) => e.name == json['source'],
        orElse: () => TrackSource.local,
      ),
      isFavorite: json['isFavorite'] as bool? ?? false,
      addedAtMs: json['addedAtMs'] as int?,
    );
  }
}
