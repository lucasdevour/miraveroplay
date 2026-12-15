import 'dart:async';

import 'package:material_ui/material_ui.dart';

class YouTubeEmbedState {
  const YouTubeEmbedState({
    this.isActive = false,
    this.isPlaying = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.videoId,
  });

  final bool isActive;
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final String? videoId;
}

class YouTubeEmbedService {
  final _positionController = StreamController<Duration>.broadcast();
  final _durationController = StreamController<Duration?>.broadcast();
  final _playingController = StreamController<bool>.broadcast();
  final _completedController = StreamController<void>.broadcast();
  final _errorController = StreamController<int>.broadcast();

  bool get isSupported => false;
  bool get isActive => false;
  String? get currentVideoId => null;

  Stream<Duration> get positionStream => _positionController.stream;
  Stream<Duration?> get durationStream => _durationController.stream;
  Stream<bool> get playingStream => _playingController.stream;
  Stream<void> get completedStream => _completedController.stream;
  Stream<int> get errorStream => _errorController.stream;

  Widget? buildHostWidget() => null;

  Future<void> playVideo(String videoId) async {}
  Future<void> play() async {}
  Future<void> pause() async {}
  Future<void> stop() async {}
  Future<void> seek(Duration position) async {}
  Future<void> setSpeed(double speed) async {}
  Future<void> setVolume(double volume) async {}

  Future<void> dispose() async {
    await _positionController.close();
    await _durationController.close();
    await _playingController.close();
    await _completedController.close();
    await _errorController.close();
  }
}
