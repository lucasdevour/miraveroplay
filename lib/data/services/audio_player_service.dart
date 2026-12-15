import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../../domain/models/track.dart';
import 'ios_audio_proxy.dart';
import 'online_music_service.dart';
import 'web_audio_helper.dart';

class AudioPlayerService {
  AudioPlayerService() : _player = AudioPlayer();

  final AudioPlayer _player;
  final LocalIosAudioProxy _iosProxy = LocalIosAudioProxy();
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
      const AudioSessionConfiguration.music().copyWith(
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

  Future<void> playResolvedStream(ResolvedAudioStream stream) async {
    await _player.stop();
    await _player.setVolume(1.0);

    if (kIsWeb) {
      await _player.setUrl(stream.uri.toString());
      unawaited(_player.play());
      return;
    }

    // No iOS/Mobile: usa micro-proxy local (.m4a) que fatia em chunks de 512 KB
    // com Range header — 100% compatível com o AVPlayer nativo da Apple!
    if (stream.contentLength > 0) {
      final localProxyUrl = await _iosProxy.registerStream(
        upstreamUrl: stream.uri,
        contentLength: stream.contentLength,
        mimeType: stream.mimeType,
      );
      await _player.setUrl(localProxyUrl.toString());
      unawaited(_player.play());
      return;
    }

    await _player.setUrl(stream.uri.toString());
    unawaited(_player.play());
  }

  Future<void> playStreamUri(Uri uri) => playResolvedStream(
        ResolvedAudioStream(uri: uri, contentLength: 0),
      );

  Future<void> pause() => _player.pause();

  Future<void> resume() async {
    unawaited(_player.play());
  }

  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  Future<void> stop() => _player.stop();

  Future<void> dispose() async {
    revokeWebAudioBlobUrl(_activeBlobUrl);
    await _iosProxy.dispose();
    await _player.dispose();
  }
}
