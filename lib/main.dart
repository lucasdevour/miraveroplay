import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/services/audio_player_service.dart';
import 'data/services/download_integration_service.dart';
import 'data/services/library_storage_service.dart';
import 'data/services/local_music_service.dart';
import 'data/services/lyrics_service.dart';
import 'data/services/online_music_service.dart';
import 'ui/core/theme/cyber_theme.dart';
import 'ui/features/player/view_models/music_view_model.dart';
import 'ui/features/splash/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );

  final lyricsService = LyricsService();
  final onlineService = OnlineMusicService();
  final viewModel = MusicViewModel(
    localService: LocalMusicService(),
    onlineService: onlineService,
    audioService: AudioPlayerService(),
    libraryService: LibraryStorageService(),
    lyricsService: lyricsService,
    downloadService: DownloadIntegrationService(
      lyricsService: lyricsService,
      onlineService: onlineService,
    ),
  );
  runApp(MiraveroplayApp(viewModel: viewModel));
}

class MiraveroplayApp extends StatefulWidget {
  const MiraveroplayApp({super.key, required this.viewModel});

  final MusicViewModel viewModel;

  @override
  State<MiraveroplayApp> createState() => _MiraveroplayAppState();
}

class _MiraveroplayAppState extends State<MiraveroplayApp> {
  Widget? _youtubeHostWidget;
  late AppThemePreset _lastThemePreset;
  late ThemeData _cachedTheme;

  @override
  void initState() {
    super.initState();
    _youtubeHostWidget = widget.viewModel.buildYouTubeHostWidget();
    _lastThemePreset = widget.viewModel.themePreset;
    _cachedTheme = CyberTheme.buildTheme(_lastThemePreset);
    widget.viewModel.addListener(_onThemeCheck);
  }

  void _onThemeCheck() {
    final next = widget.viewModel.themePreset;
    if (next != _lastThemePreset) {
      setState(() {
        _lastThemePreset = next;
        _cachedTheme = CyberTheme.buildTheme(next);
      });
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_onThemeCheck);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return MaterialApp(
      title: 'Miraveroplay',
      debugShowCheckedModeBanner: false,
      theme: _cachedTheme,
      builder: (context, child) {
        final host = _youtubeHostWidget;
        if (host == null) return child ?? const SizedBox.shrink();
        return Stack(
          children: [
            ?child,
            _YouTubeEmbedHostOverlay(
              viewModel: viewModel,
              hostWidget: host,
            ),
          ],
        );
      },
      home: _StartupGate(viewModel: viewModel),
    );
  }
}

class _YouTubeEmbedHostOverlay extends StatefulWidget {
  const _YouTubeEmbedHostOverlay({
    required this.viewModel,
    required this.hostWidget,
  });

  final MusicViewModel viewModel;
  final Widget hostWidget;

  @override
  State<_YouTubeEmbedHostOverlay> createState() =>
      _YouTubeEmbedHostOverlayState();
}

class _YouTubeEmbedHostOverlayState extends State<_YouTubeEmbedHostOverlay> {
  bool _isFullscreen = false;
  late bool _lastActive;
  late bool _lastShowVideo;
  late AppThemePreset _lastTheme;

  @override
  void initState() {
    super.initState();
    _lastActive = widget.viewModel.isUsingYouTubeEmbed;
    _lastShowVideo = widget.viewModel.showYouTubeVideo;
    _lastTheme = widget.viewModel.themePreset;
    widget.viewModel.addListener(_onOverlayStateChanged);
  }

  void _onOverlayStateChanged() {
    final vm = widget.viewModel;
    final active = vm.isUsingYouTubeEmbed;
    final show = vm.showYouTubeVideo;
    final theme = vm.themePreset;
    if (active != _lastActive || show != _lastShowVideo || theme != _lastTheme) {
      setState(() {
        _lastActive = active;
        _lastShowVideo = show;
        _lastTheme = theme;
        if (!show) _isFullscreen = false;
      });
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_onOverlayStateChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    final isActive = _lastActive;
    final showVideo = _lastShowVideo;
    final size = MediaQuery.sizeOf(context);
    final topPad = MediaQuery.paddingOf(context).top;
    final palette = CyberColors.paletteFor(_lastTheme);

    final double videoWidth = showVideo
        ? (_isFullscreen ? size.width : (size.width - 24).clamp(260, 560))
        : 240;
    final double videoHeight = showVideo
        ? (_isFullscreen ? size.height : videoWidth * 9 / 16)
        : 135;

    final double topPos = showVideo
        ? (_isFullscreen ? 0 : topPad + 72)
        : topPad + 64;
    final double rightPos = showVideo
        ? (_isFullscreen ? 0 : (size.width - videoWidth) / 2)
        : 16;

    return Stack(
      children: [
        if (showVideo)
          Positioned.fill(
            child: GestureDetector(
              onTap: () {
                setState(() => _isFullscreen = false);
                viewModel.setShowYouTubeVideo(false);
              },
              child: Container(
                color: Colors.black.withValues(alpha: _isFullscreen ? 1.0 : 0.72),
              ),
            ),
          ),
        AnimatedPositioned(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          top: topPos,
          right: rightPos,
          child: IgnorePointer(
            ignoring: !showVideo,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 180),
              opacity: showVideo ? 1.0 : (isActive ? 0.01 : 0.0),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: videoWidth,
                  height: videoHeight,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(_isFullscreen ? 0 : 16),
                    border: _isFullscreen
                        ? null
                        : Border.all(
                            color: palette.primary.withValues(alpha: 0.45),
                            width: 1.2,
                          ),
                    boxShadow: showVideo && !_isFullscreen
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.75),
                              blurRadius: 28,
                              offset: const Offset(0, 12),
                            ),
                          ]
                        : null,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(_isFullscreen ? 0 : 15),
                    child: Stack(
                      children: [
                        Positioned.fill(child: widget.hostWidget),
                        if (showVideo)
                          Positioned(
                            top: _isFullscreen ? topPad + 12 : 8,
                            right: 8,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _OverlayActionButton(
                                  icon: _isFullscreen
                                      ? Icons.fullscreen_exit_rounded
                                      : Icons.fullscreen_rounded,
                                  onTap: () => setState(
                                    () => _isFullscreen = !_isFullscreen,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _OverlayActionButton(
                                  icon: Icons.close_rounded,
                                  onTap: () {
                                    setState(() => _isFullscreen = false);
                                    viewModel.setShowYouTubeVideo(false);
                                  },
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OverlayActionButton extends StatelessWidget {
  const _OverlayActionButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.75),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24),
        ),
        child: Icon(icon, size: 19, color: Colors.white),
      ),
    );
  }
}

class _StartupGate extends StatefulWidget {
  const _StartupGate({required this.viewModel});

  final MusicViewModel viewModel;

  @override
  State<_StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<_StartupGate> {
  late Future<void> _initialization;

  @override
  void initState() {
    super.initState();
    _initialization = widget.viewModel.init();
  }

  void _retry() {
    setState(() {
      _initialization = widget.viewModel.init();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _StartupError(error: snapshot.error!, onRetry: _retry);
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const _StartupLoading();
        }
        return SplashScreen(viewModel: widget.viewModel);
      },
    );
  }
}

class _StartupLoading extends StatelessWidget {
  const _StartupLoading();

  @override
  Widget build(BuildContext context) {
    final palette = CyberColors.paletteFor(AppThemePreset.miraveroplay);
    return Scaffold(
      backgroundColor: palette.bgDeep,
      body: Center(
        child: CircularProgressIndicator(color: palette.primary),
      ),
    );
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = CyberColors.paletteFor(AppThemePreset.miraveroplay);
    return Scaffold(
      backgroundColor: palette.bgDeep,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, color: palette.primary, size: 48),
                const SizedBox(height: 16),
                const Text(
                  'Não foi possível iniciar o Miraveroplay',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                SelectableText(
                  error.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: onRetry,
                  child: const Text('Tentar novamente'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
