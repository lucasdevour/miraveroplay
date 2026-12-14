import 'package:flutter_test/flutter_test.dart';
import 'package:neon_pulse/domain/models/track.dart';

void main() {
  test('Track serializes and deserializes correctly', () {
    const track = Track(
      id: 'local_1',
      title: 'Nightcall',
      artist: 'Kavinsky',
      source: TrackSource.local,
      localPath: '/offline_music/nightcall.mp3',
      duration: Duration(minutes: 4, seconds: 18),
      isFavorite: true,
    );

    final json = track.toJson();
    final restored = Track.fromJson(json);

    expect(restored.id, track.id);
    expect(restored.title, track.title);
    expect(restored.artist, track.artist);
    expect(restored.source, TrackSource.local);
    expect(restored.isOffline, isTrue);
    expect(restored.isFavorite, isTrue);
    expect(restored.duration, track.duration);
  });
}
