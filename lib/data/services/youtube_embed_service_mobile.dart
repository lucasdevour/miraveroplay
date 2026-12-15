import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

/// Player oficial do YouTube (YouTube IFrame API) embutido via WKWebView no iOS.
/// Resolve definitivamente o corte de HTTP 403 em streams diretos quando o usuário
/// está fora do Wi-Fi de casa (4G/5G) ou com o servidor PC desligado.
class YouTubeEmbedService {
  static const String _embedOrigin = 'https://com.miraveroplay.app';

  WebViewController? _controller;
  bool _isActive = false;
  bool _hasLoadedHtml = false;
  bool _isPlayerReady = false;
  String? _pendingVideoId;
  String? _currentVideoId;

  final _positionController = StreamController<Duration>.broadcast();
  final _durationController = StreamController<Duration?>.broadcast();
  final _playingController = StreamController<bool>.broadcast();
  final _completedController = StreamController<void>.broadcast();
  final _errorController = StreamController<int>.broadcast();

  bool get isSupported => Platform.isIOS || Platform.isAndroid;
  bool get isActive => _isActive;
  String? get currentVideoId => _currentVideoId;

  Stream<Duration> get positionStream => _positionController.stream;
  Stream<Duration?> get durationStream => _durationController.stream;
  Stream<bool> get playingStream => _playingController.stream;
  Stream<void> get completedStream => _completedController.stream;
  Stream<int> get errorStream => _errorController.stream;

  WebViewController? _ensureController() {
    if (!isSupported) return null;
    if (_controller != null) return _controller;

    late final PlatformWebViewControllerCreationParams params;
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
        mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
      );
    } else {
      params = const PlatformWebViewControllerCreationParams();
    }

    final controller = WebViewController.fromPlatformCreationParams(params)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF10121C))
      ..addJavaScriptChannel(
        'MiraveroYT',
        onMessageReceived: _onJsMessage,
      );

    _controller = controller;
    return controller;
  }

  Widget? buildHostWidget() {
    final controller = _ensureController();
    if (controller == null) return null;
    return WebViewWidget(controller: controller);
  }

  void _onJsMessage(JavaScriptMessage message) {
    try {
      final data = jsonDecode(message.message) as Map<String, dynamic>;
      final type = data['type'] as String?;

      if (type == 'ready') {
        _isPlayerReady = true;
        final pending = _pendingVideoId;
        if (pending != null && pending.isNotEmpty) {
          _pendingVideoId = null;
          _loadInReadyPlayer(pending);
        }
        return;
      }

      if (type == 'state') {
        final state = (data['state'] as num?)?.toInt() ?? -1;
        // YT.PlayerState: -1 unstarted, 0 ended, 1 playing, 2 paused, 3 buffering, 5 cued
        if (state == 1) {
          _playingController.add(true);
        } else if (state == 2 || state == -1 || state == 5) {
          _playingController.add(false);
        } else if (state == 0) {
          _playingController.add(false);
          _completedController.add(null);
        }
        return;
      }

      if (type == 'progress') {
        final posMs = (data['positionMs'] as num?)?.toInt() ?? 0;
        final durMs = (data['durationMs'] as num?)?.toInt() ?? 0;
        final isPlaying = data['playing'] == true;

        _positionController.add(Duration(milliseconds: posMs < 0 ? 0 : posMs));
        if (durMs > 0) {
          _durationController.add(Duration(milliseconds: durMs));
        }
        _playingController.add(isPlaying);
        return;
      }

      if (type == 'error') {
        final code = (data['code'] as num?)?.toInt() ?? -1;
        _playingController.add(false);
        _errorController.add(code);
      }
    } catch (_) {}
  }

  Future<void> playVideo(String videoId) async {
    final cleanId = videoId.trim();
    if (cleanId.isEmpty) {
      throw Exception('ID do vídeo YouTube inválido.');
    }

    final controller = _ensureController();
    if (controller == null) {
      throw Exception('Player incorporado do YouTube indisponível nesta plataforma.');
    }

    _isActive = true;
    _currentVideoId = cleanId;

    if (_isPlayerReady) {
      await _loadInReadyPlayer(cleanId);
    } else if (_hasLoadedHtml) {
      _pendingVideoId = cleanId;
    } else {
      _hasLoadedHtml = true;
      _pendingVideoId = null;
      await controller.loadHtmlString(
        _buildHtml(cleanId),
        baseUrl: _embedOrigin,
      );
    }
  }

  Future<void> _loadInReadyPlayer(String videoId) async {
    final safeId = jsonEncode(videoId);
    try {
      await _controller?.runJavaScript('window.mvLoadVideo($safeId);');
    } catch (_) {
      _isPlayerReady = false;
      await _controller?.loadHtmlString(
        _buildHtml(videoId),
        baseUrl: _embedOrigin,
      );
    }
  }

  Future<void> play() async {
    if (!_isActive) return;
    await _runJsSafe('window.mvPlay();');
  }

  Future<void> pause() async {
    if (!_isActive) return;
    await _runJsSafe('window.mvPause();');
  }

  Future<void> stop() async {
    _isActive = false;
    _currentVideoId = null;
    _pendingVideoId = null;
    _playingController.add(false);
    await _runJsSafe('window.mvStop();');
  }

  Future<void> seek(Duration position) async {
    if (!_isActive) return;
    final seconds = (position.inMilliseconds / 1000.0).clamp(0.0, 86400.0);
    await _runJsSafe('window.mvSeek($seconds);');
  }

  Future<void> setSpeed(double speed) async {
    if (!_isActive) return;
    final clamped = speed.clamp(0.5, 2.0);
    await _runJsSafe('window.mvSetRate($clamped);');
  }

  Future<void> setVolume(double volume) async {
    if (!_isActive) return;
    final pct = (volume.clamp(0.0, 1.0) * 100).round();
    await _runJsSafe('window.mvSetVolume($pct);');
  }

  Future<void> _runJsSafe(String script) async {
    if (_controller == null) return;
    try {
      await _controller!.runJavaScript(script);
    } catch (_) {}
  }

  String _buildHtml(String initialVideoId) {
    final safeId = Uri.encodeComponent(initialVideoId);
    final safeOrigin = Uri.encodeComponent(_embedOrigin);

    return '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <meta name="referrer" content="strict-origin-when-cross-origin" />
  <style>
    html, body {
      margin: 0;
      padding: 0;
      width: 100%;
      height: 100%;
      overflow: hidden;
      background-color: #10121C;
    }
    #ytplayer {
      width: 100%;
      height: 100%;
      border: 0;
      display: block;
    }
  </style>
</head>
<body>
  <iframe
    id="ytplayer"
    src="https://www.youtube.com/embed/$safeId?enablejsapi=1&autoplay=1&playsinline=1&controls=1&rel=0&fs=0&modestbranding=1&iv_load_policy=3&origin=$safeOrigin"
    frameborder="0"
    referrerpolicy="strict-origin-when-cross-origin"
    allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture"
  ></iframe>
  <script>
    var player = null;
    var ready = false;
    var progressTimer = null;

    function post(payload) {
      try {
        if (window.MiraveroYT) {
          window.MiraveroYT.postMessage(JSON.stringify(payload));
        }
      } catch (e) {}
    }

    function startProgressLoop() {
      if (progressTimer) clearInterval(progressTimer);
      progressTimer = setInterval(function() {
        if (!player || !ready) return;
        try {
          var state = player.getPlayerState ? player.getPlayerState() : -1;
          var cur = player.getCurrentTime ? player.getCurrentTime() : 0;
          var dur = player.getDuration ? player.getDuration() : 0;
          post({
            type: 'progress',
            positionMs: Math.round((cur || 0) * 1000),
            durationMs: Math.round((dur || 0) * 1000),
            playing: state === 1
          });
        } catch (e) {}
      }, 500);
    }

    function onYouTubeIframeAPIReady() {
      player = new YT.Player('ytplayer', {
        events: {
          'onReady': function(event) {
            ready = true;
            post({ type: 'ready' });
            try {
              event.target.unMute();
              event.target.setVolume(100);
              event.target.playVideo();
            } catch (e) {}
            startProgressLoop();
          },
          'onStateChange': function(event) {
            post({ type: 'state', state: event.data });
          },
          'onError': function(event) {
            post({ type: 'error', code: event.data });
          }
        }
      });
    }

    window.mvLoadVideo = function(videoId) {
      if (player && ready && player.loadVideoById) {
        player.loadVideoById({ videoId: videoId, startSeconds: 0 });
        try {
          player.unMute();
          player.playVideo();
        } catch (e) {}
      }
    };

    window.mvPlay = function() {
      if (player && ready && player.playVideo) {
        player.unMute();
        player.playVideo();
      }
    };

    window.mvPause = function() {
      if (player && ready && player.pauseVideo) {
        player.pauseVideo();
      }
    };

    window.mvStop = function() {
      if (player && ready && player.stopVideo) {
        player.stopVideo();
      }
    };

    window.mvSeek = function(seconds) {
      if (player && ready && player.seekTo) {
        player.seekTo(seconds, true);
      }
    };

    window.mvSetRate = function(rate) {
      if (player && ready && player.setPlaybackRate) {
        player.setPlaybackRate(rate);
      }
    };

    window.mvSetVolume = function(pct) {
      if (player && ready && player.setVolume) {
        player.setVolume(pct);
      }
    };

    var tag = document.createElement('script');
    tag.src = 'https://www.youtube.com/iframe_api';
    document.head.appendChild(tag);
  </script>
</body>
</html>
''';
  }

  Future<void> dispose() async {
    _isActive = false;
    _currentVideoId = null;
    await _positionController.close();
    await _durationController.close();
    await _playingController.close();
    await _completedController.close();
    await _errorController.close();
  }
}
