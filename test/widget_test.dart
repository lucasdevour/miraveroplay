import 'package:flutter_test/flutter_test.dart';
import 'package:neon_pulse/data/services/local_music_service.dart';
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
      addedAtMs: 1730000000000,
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
    expect(restored.addedAtMs, 1730000000000);
  });

  test('Repairs swapped artist/title with en-dash (Madds Buckley case)', () {
    final fixed = LocalMusicService.repairArtistAndTitle(
      artist: 'Madds Buckley – The Red Means I Love You',
      title: 'Madds Buckley',
    );
    expect(fixed.$1, 'Madds Buckley');
    expect(fixed.$2, 'The Red Means I Love You');

    final fromFile = LocalMusicService.parseFileName(
      'Madds Buckley – The Red Means I Love You - Madds Buckley.mp3',
    );
    expect(fromFile.$1, 'Madds Buckley');
    expect(fromFile.$2, 'The Red Means I Love You');
  });

  test('Parses leading timestamps, en-dashes, and detects duplicates', () {
    final jvke = LocalMusicService.parseFileName(
      '1797431605997_JVKE – this is what falling in love feels like (Remix).mp3',
    );
    expect(jvke.$1, 'JVKE');
    expect(jvke.$2, 'this is what falling in love feels like (Remix)');

    final keysOriginal = LocalMusicService.buildCanonicalKeys(
      artist: 'Laufey',
      title: 'Lover Girl',
      fileName: 'Laufey - Lover Girl.mp3',
    );
    final keysStamped = LocalMusicService.buildCanonicalKeys(
      artist: 'Arquivo Local',
      title: '1797431606091_Laufey - Lover Girl',
      fileName: '1797431606091_Laufey - Lover Girl (1).mp3',
    );

    expect(keysOriginal.intersection(keysStamped).isNotEmpty, isTrue);

    final preserved = LocalMusicService.repairArtistAndTitle(
      artist: 'Barbara Pravi',
      title: 'Voilà (Paroles/Lyrics) - mq',
    );
    expect(preserved.$1, 'Barbara Pravi');
    expect(preserved.$2, 'Voilà (Paroles/Lyrics) - mq');
  });
}
