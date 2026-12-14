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

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );

  final lyricsService = LyricsService();
  final viewModel = MusicViewModel(
    localService: LocalMusicService(),
    onlineService: OnlineMusicService(),
    audioService: AudioPlayerService(),
    libraryService: LibraryStorageService(),
    lyricsService: lyricsService,
    downloadService: DownloadIntegrationService(lyricsService: lyricsService),
  );
  await viewModel.init();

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
          home: SplashScreen(viewModel: viewModel),
        );
      },
    );
  }
}
