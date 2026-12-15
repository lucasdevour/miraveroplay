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

  @override
  void initState() {
    super.initState();
    _youtubeHostWidget = widget.viewModel.buildYouTubeHostWidget();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        return MaterialApp(
          title: 'Miraveroplay',
          debugShowCheckedModeBanner: false,
          theme: CyberTheme.buildTheme(viewModel.themePreset),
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
      },
    );
  }
}

class _YouTubeEmbedHostOverlay extends StatelessWidget {
  const _YouTubeEmbedHostOverlay({
    required this.viewModel,
    required this.hostWidget,
  });

  final MusicViewModel viewModel;
  final Widget hostWidget;

  @override
  Widget build(BuildContext context) {
    final isActive = viewModel.isUsingYouTubeEmbed;
    final showVideo = viewModel.showYouTubeVideo;
    final topPad = MediaQuery.paddingOf(context).top;
    final palette = CyberColors.paletteFor(viewModel.themePreset);

    // Mantém o WKWebView montado dentro da tela com tamanho válido (240x135)
    // para que o iOS nunca suspenda o áudio do Player Oficial do YouTube.
    return Positioned(
      top: topPad + 64,
      right: 16,
      child: IgnorePointer(
        ignoring: !showVideo,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: showVideo ? 1.0 : (isActive ? 0.01 : 0.0),
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: 240,
              height: 135,
              decoration: BoxDecoration(
                color: palette.bgDeep,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: palette.primary.withValues(alpha: 0.55),
                  width: 1.5,
                ),
                boxShadow: showVideo
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.65),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : null,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12.5),
                child: Stack(
                  children: [
                    Positioned.fill(child: hostWidget),
                    if (showVideo)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: GestureDetector(
                          onTap: () => viewModel.setShowYouTubeVideo(false),
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.72),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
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
