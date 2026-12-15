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

class MiraveroplayApp extends StatelessWidget {
  const MiraveroplayApp({super.key, required this.viewModel});

  final MusicViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        return MaterialApp(
          title: 'Miraveroplay',
          debugShowCheckedModeBanner: false,
          theme: CyberTheme.buildTheme(viewModel.themePreset),
          home: _StartupGate(viewModel: viewModel),
        );
      },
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
