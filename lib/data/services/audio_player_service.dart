import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../../domain/models/track.dart';
import 'web_audio_helper.dart';

class AudioPlayerService {
  AudioPlayerService() : _player = AudioPlayer();

  final AudioPlayer _player;
  String? _activeBlobUrl;

  AudioPlayer get player => _player;

  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  Stream<bool> get playingStream => _player.playingStream;
  Stream<double> get volumeStream => _player.volumeStream;
  double get currentVolume => _player.volume;

  Future<void> init({VoidCallback? onBecomingNoisy}) async {
    final session = await AudioSession.instance;
    await session.configure(
      const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playback,
        avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions(
          0x00000004 | 0x00000020 | 0x00000040, // allowBluetooth | allowBluetoothA2dp | allowAirPlay
        ),
        avAudioSessionMode: AVAudioSessionMode.defaultMode,
        androidAudioAttributes: AndroidAudioAttributes(
          contentType: AndroidAudioContentType.music,
          usage: AndroidAudioUsage.media,
        ),
        androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
        androidWillPauseWhenDucked: true,
      ),
    );
    if (onBecomingNoisy != null) {
      session.becomingNoisyEventStream.listen((_) => onBecomingNoisy());
    }
    await _player.setVolume(1.0);
  }

  Future<void> setVolume(double volume) => _player.setVolume(volume.clamp(0.0, 1.0));

  Future<void> playLocalTrack(Track track) async {
    await _player.stop();
    await _player.setVolume(1.0);

    if (kIsWeb) {
      final bytes = track.webBytes;
      if (bytes == null) {
        throw Exception('Arquivo offline indisponível na sessão do navegador.');
      }
      revokeWebAudioBlobUrl(_activeBlobUrl);
      final blobUrl = createWebAudioBlobUrl(bytes, fileName: track.fileName);
      if (blobUrl == null) {
        throw Exception('Não foi possível criar URL de áudio no navegador.');
      }
      _activeBlobUrl = blobUrl;
      await _player.setUrl(blobUrl);
      // No just_audio, play() só completa quando a faixa termina ou pausa!
      unawaited(_player.play());
      return;
    }

    final path = track.localPath;
    if (path == null || path.isEmpty) {
      throw Exception('Caminho do arquivo offline não encontrado.');
    }
    await _player.setFilePath(path);
    unawaited(_player.play());
  }

  Future<void> playStreamUri(Uri uri) async {
    await _player.stop();
    await _player.setVolume(1.0);

    if (kIsWeb) {
      await _player.setUrl(uri.toString());
      unawaited(_player.play());
      return;
    }

    await _player.setAudioSource(
      AudioSource.uri(
        uri,
        headers: const {
          'User-Agent':
              'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15',
        },
      ),
    );
    unawaited(_player.play());
  }

  Future<void> pause() => _player.pause();

  Future<void> resume() async {
    unawaited(_player.play());
  }

  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  Future<void> stop() => _player.stop();

  Future<void> dispose() {
    revokeWebAudioBlobUrl(_activeBlobUrl);
    return _player.dispose();
  }
}
