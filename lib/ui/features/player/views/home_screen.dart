import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/track.dart';
import '../../../core/theme/cyber_theme.dart';
import '../../../core/widgets/cyber_widgets.dart';
import '../view_models/music_view_model.dart';
import '../widgets/track_actions_sheet.dart';
import 'library_tab.dart';
import 'now_playing_screen.dart';
import 'playlist_detail_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.viewModel});

  final MusicViewModel viewModel;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _onlineSearchController = TextEditingController();
  final TextEditingController _offlineSearchController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_onViewModelChanged);
  }

  void _onViewModelChanged() {
    if (!mounted) return;
    final error = widget.viewModel.errorMessage;
    final status = widget.viewModel.statusMessage;
    if (error != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: const Color(0xFF2B1024),
          ),
        );
      widget.viewModel.clearMessages();
    } else if (status != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(status)));
      widget.viewModel.clearMessages();
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_onViewModelChanged);
    _onlineSearchController.dispose();
    _offlineSearchController.dispose();
    super.dispose();
  }

  void _openNowPlaying() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (_, _, _) => NowPlayingScreen(viewModel: widget.viewModel),
        transitionsBuilder: (_, animation, _, child) {
          final slide = Tween<Offset>(
            begin: const Offset(0, 0.16),
            end: Offset.zero,
          ).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          );
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(position: slide, child: child),
          );
        },
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(viewModel: widget.viewModel),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final palette = CyberColors.paletteFor(vm.themePreset);
        final isOffline = vm.mode == PlaybackMode.offline;

        return Scaffold(
          backgroundColor: palette.bgDeep,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  children: [
                    // Topo limpo: Ícone Miraveroplay + apenas Offline e Online
                    _buildSpotifyTopBar(vm, palette),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: switch (vm.navIndex) {
                          0 => _buildSpotifyHomeTab(vm, palette),
                          1 => isOffline
                              ? _buildOfflineSearchView(vm, palette)
                              : _buildOnlineSearchView(vm, palette),
                          3 => _buildPlaylistsTab(vm, palette),
                          _ => LibraryTab(
                              key: const ValueKey('library_tab'),
                              viewModel: vm,
                            ),
                        },
                      ),
                    ),
                    if (vm.currentTrack != null)
                      _buildSpotifyMiniPlayer(vm, palette),
                    _buildSpotifyBottomNav(vm, palette),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSpotifyTopBar(MusicViewModel vm, AppThemePalette palette) {
    final isOffline = vm.mode == PlaybackMode.offline;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          GestureDetector(
            onTap: _openSettings,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/images/miraveroplay_icon.png',
                width: 36,
                height: 36,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: 34,
              child: Row(
                children: [
                  _SpotifyPill(
                    label: 'Offline',
                    selected: isOffline,
                    activeColor: palette.primary,
                    surfaceColor: palette.bgCard,
                    onTap: () => vm.setMode(PlaybackMode.offline),
                  ),
                  const SizedBox(width: 8),
                  _SpotifyPill(
                    label: 'Online',
                    selected: !isOffline,
                    activeColor: palette.primary,
                    surfaceColor: palette.bgCard,
                    onTap: () => vm.setMode(PlaybackMode.online),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- ABA 0: INÍCIO (ESTILO PRINT 1 DO SPOTIFY) ----------

  Widget _buildSpotifyHomeTab(MusicViewModel vm, AppThemePalette palette) {
    final isOffline = vm.mode == PlaybackMode.offline;

    return ListView(
      key: const ValueKey('spotify_home_tab'),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
      children: [
        // Grid rápido 2x2 estilo Spotify (topo da Home)
        GridView.count(
          shrinkWrap: true,
          crossAxisCount: 2,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 3.1,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _SpotifyQuickTile(
              title: 'Todas as Músicas',
              icon: Icons.library_music_rounded,
              color: palette.primary,
              bgColor: palette.bgCard,
              onTap: () {
                vm.setMode(PlaybackMode.offline);
                vm.setNavIndex(2);
              },
            ),
            _SpotifyQuickTile(
              title: 'Playlists',
              icon: Icons.queue_music_rounded,
              color: const Color(0xFF8B5CF6),
              bgColor: palette.bgCard,
              onTap: () => vm.setNavIndex(3),
            ),
            _SpotifyQuickTile(
              title: 'Favoritas',
              icon: Icons.favorite_rounded,
              color: const Color(0xFFEC4899),
              bgColor: palette.bgCard,
              onTap: () => vm.setNavIndex(2),
            ),
            _SpotifyQuickTile(
              title: isOffline ? 'Importar MP3' : 'Buscar Online',
              icon: isOffline ? Icons.folder_open_rounded : Icons.search_rounded,
              color: const Color(0xFF06B6D4),
              bgColor: palette.bgCard,
              onTap: isOffline
                  ? vm.importOfflineMusic
                  : () => vm.setNavIndex(1),
            ),
          ],
        ),

        // Carrossel "Ouvidas recentemente"
        if (vm.recentTracks.isNotEmpty) ...[
          const SizedBox(height: 24),
          const Text(
            'Ouvidas recentemente',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 196,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: vm.recentTracks.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                final track = vm.recentTracks[index];
                return GestureDetector(
                  onTap: () => vm.playTrack(track, contextQueue: vm.recentTracks),
                  child: SizedBox(
                    width: 142,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CyberArtwork(track: track, size: 142, borderRadius: 8),
                        const SizedBox(height: 8),
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white60,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],

        // Carrossel "Suas Playlists"
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Suas playlists',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.3,
              ),
            ),
            TextButton(
              onPressed: () => showCreatePlaylistDialog(context, vm),
              child: Text(
                '+ Criar',
                style: TextStyle(
                  color: palette.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (vm.playlists.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: palette.bgSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.queue_music_rounded, color: palette.primary, size: 30),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Crie playlists personalizadas misturando suas músicas offline e online.',
                    style: TextStyle(fontSize: 13, color: Colors.white70),
                  ),
                ),
                TextButton(
                  onPressed: () => showCreatePlaylistDialog(context, vm),
                  child: Text(
                    'Criar',
                    style: TextStyle(
                      color: palette.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 190,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: vm.playlists.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                final pl = vm.playlists[index];
                final color = Color(pl.accentHex);
                return GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PlaylistDetailScreen(
                          viewModel: vm,
                          playlistId: pl.id,
                        ),
                      ),
                    );
                  },
                  child: SizedBox(
                    width: 142,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 142,
                          height: 142,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [color, palette.bgCard],
                            ),
                          ),
                          child: pl.tracks.isNotEmpty
                              ? CyberArtwork(
                                  track: pl.tracks.first,
                                  size: 142,
                                  borderRadius: 8,
                                )
                              : const Icon(
                                  Icons.queue_music_rounded,
                                  color: Colors.white,
                                  size: 48,
                                ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          pl.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Playlist · ${pl.tracks.length} faixas',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white60,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

        // Salvas para ouvir depois
        if (vm.listenLaterTracks.isNotEmpty) ...[
          const SizedBox(height: 24),
          const Text(
            'Salvas para ouvir depois',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          ...vm.listenLaterTracks.take(5).map(
                (track) => _SpotifyTrackTile(
                  track: track,
                  viewModel: vm,
                  palette: palette,
                  onTap: () => vm.playTrack(
                    track,
                    contextQueue: vm.listenLaterTracks,
                  ),
                ),
              ),
        ],
      ],
    );
  }

  // ---------- ABA 1: BUSCAR (OFFLINE / ONLINE) ----------

  Widget _buildOfflineSearchView(MusicViewModel vm, AppThemePalette palette) {
    final tracks = vm.filteredOfflineTracks;

    return Column(
      key: const ValueKey('offline_search_view'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: _SpotifySearchInput(
                  controller: _offlineSearchController,
                  hintText: 'Filtrar músicas offline...',
                  bgColor: palette.bgCard,
                  onChanged: vm.setOfflineFilter,
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: palette.primary,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                ),
                onPressed: vm.isImporting ? null : vm.importOfflineMusic,
                icon: const Icon(Icons.add_rounded, size: 19),
                label: const Text(
                  'Importar',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        if (vm.offlineTracks.isNotEmpty)
          _buildOfflineSortRow(vm, palette, tracks.length),
        Expanded(
          child: tracks.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.library_music_rounded,
                          size: 48,
                          color: palette.primary,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Nenhuma música offline ainda',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Importe arquivos MP3, M4A, WAV ou FLAC do seu celular para ouvir sem internet.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white60, fontSize: 13),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: palette.primary,
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                          ),
                          onPressed: vm.importOfflineMusic,
                          child: const Text(
                            'Escolher músicas',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: tracks.length,
                  itemBuilder: (context, index) {
                    final track = tracks[index];
                    return _SpotifyTrackTile(
                      track: track,
                      viewModel: vm,
                      palette: palette,
                      onTap: () => vm.playTrack(track, contextQueue: tracks),
                      removeContextLabel: 'Apagar arquivo Offline',
                      onRemoveFromContext: () => vm.removeOfflineTrack(track),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildOnlineSearchView(MusicViewModel vm, AppThemePalette palette) {
    final isSpotify = vm.onlineProvider == OnlineProvider.spotify;

    return Column(
      key: const ValueKey('online_search_view'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Column(
            children: [
              Row(
                children: [
                  _SpotifyPill(
                    label: 'YouTube',
                    selected: !isSpotify,
                    activeColor: palette.primary,
                    surfaceColor: palette.bgCard,
                    onTap: () => vm.setOnlineProvider(OnlineProvider.youtube),
                  ),
                  const SizedBox(width: 8),
                  _SpotifyPill(
                    label: 'Spotify Link / Busca',
                    selected: isSpotify,
                    activeColor: palette.primary,
                    surfaceColor: palette.bgCard,
                    onTap: () => vm.setOnlineProvider(OnlineProvider.spotify),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _SpotifySearchInput(
                      controller: _onlineSearchController,
                      hintText: isSpotify
                          ? 'Cole link do Spotify ou digite a música...'
                          : 'O que você quer ouvir?',
                      bgColor: Colors.white,
                      lightBackground: true,
                      onSubmitted: vm.searchOnline,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: vm.isSearching
                        ? null
                        : () => vm.searchOnline(_onlineSearchController.text),
                    child: Container(
                      height: 46,
                      width: 46,
                      decoration: BoxDecoration(
                        color: palette.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: vm.isSearching
                          ? const Padding(
                              padding: EdgeInsets.all(13),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.black,
                              ),
                            )
                          : const Icon(
                              Icons.search_rounded,
                              color: Colors.black,
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: vm.onlineResults.isEmpty
              ? ListView(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                  children: [
                    const Text(
                      'Navegar por categorias',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isSpotify
                          ? 'Toque em um estilo ou cole um link do Spotify acima.'
                          : 'Toque em um estilo para descobrir músicas no YouTube.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white60,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.95,
                      children: [
                        for (final cat in const <(String, String, Color)>[
                          ('Pop', 'pop hits 2026', Color(0xFFEC4899)),
                          ('Treino', 'workout music gym hits', Color(0xFFEF4444)),
                          ('Foco & Lo-Fi', 'lofi hip hop study beats', Color(0xFF6366F1)),
                          ('Eletrônica', 'electronic dance music hits', Color(0xFF06B6D4)),
                          ('Rock', 'classic rock hits', Color(0xFF8B5CF6)),
                          ('Chill', 'chill vibes acoustic', Color(0xFF10B981)),
                          ('Indie', 'indie alternative hits', Color(0xFFF59E0B)),
                          ('Sertanejo', 'sertanejo mais tocadas', Color(0xFFF97316)),
                          ('Funk', 'funk brasil hits', Color(0xFF3B82F6)),
                          ('MPB & Brasil', 'mpb melhores musicas', Color(0xFF14B8A6)),
                        ])
                          GestureDetector(
                            onTap: () {
                              _onlineSearchController.text = cat.$1;
                              vm.searchOnline(cat.$2);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    cat.$3,
                                    Color.lerp(cat.$3, palette.bgDeep, 0.55)!,
                                  ],
                                ),
                              ),
                              child: Align(
                                alignment: Alignment.topLeft,
                                child: Text(
                                  cat.$1,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: vm.onlineResults.length,
                  itemBuilder: (context, index) {
                    final track = vm.onlineResults[index];
                    return _SpotifyTrackTile(
                      track: track,
                      viewModel: vm,
                      palette: palette,
                      onTap: () =>
                          vm.playTrack(track, contextQueue: vm.onlineResults),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ---------- MINI PLAYER & BOTTOM NAV (MODELO SPOTIFY PRINT 1 E 3) ----------

  Widget _buildSpotifyMiniPlayer(MusicViewModel vm, AppThemePalette palette) {
    final track = vm.currentTrack!;
    final totalMs = vm.duration.inMilliseconds.clamp(1, 1 << 30);
    final progress = (vm.position.inMilliseconds / totalMs).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
      child: GestureDetector(
        onTap: _openNowPlaying,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Container(
            color: Color.lerp(palette.bgCard, palette.primary, 0.18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 7, 4, 7),
                  child: Row(
                    children: [
                      Hero(
                        tag: 'artwork_${track.id}',
                        child: CyberArtwork(
                          track: track,
                          size: 42,
                          borderRadius: 6,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              track.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Salvar em Playlist',
                        onPressed: () =>
                            showAddToPlaylistSheet(context, vm, track),
                        icon: const Icon(
                          Icons.add_circle_outline_rounded,
                          size: 22,
                          color: Colors.white70,
                        ),
                      ),
                      IconButton(
                        onPressed: vm.togglePlayPause,
                        icon: vm.isLoadingTrack
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                vm.isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                size: 30,
                                color: Colors.white,
                              ),
                      ),
                    ],
                  ),
                ),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 2,
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOfflineSortRow(
    MusicViewModel vm,
    AppThemePalette palette,
    int visibleCount,
  ) {
    const options = <(OfflineSortOrder, String)>[
      (OfflineSortOrder.newest, 'Mais recentes'),
      (OfflineSortOrder.titleAsc, 'A–Z'),
      (OfflineSortOrder.titleDesc, 'Z–A'),
      (OfflineSortOrder.artistAsc, 'Artista'),
      (OfflineSortOrder.albumAsc, 'Álbum'),
      (OfflineSortOrder.oldest, 'Mais antigas'),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            child: Row(
              children: [
                const Icon(
                  Icons.swap_vert_rounded,
                  size: 16,
                  color: Colors.white60,
                ),
                const SizedBox(width: 5),
                Text(
                  '$visibleCount ${visibleCount == 1 ? "música" : "músicas"} · Classificar:',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white60,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 32,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: options.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final item = options[index];
                final selected = vm.offlineSortOrder == item.$1;
                return _SpotifyPill(
                  label: item.$2,
                  selected: selected,
                  activeColor: palette.primary,
                  surfaceColor: palette.bgCard,
                  onTap: () => vm.setOfflineSortOrder(item.$1),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ---------- ABA 3: PLAYLIST (TODAS AS PLAYLISTS + BOTÃO CRIAR PLAYLIST) ----------

  Widget _buildPlaylistsTab(MusicViewModel vm, AppThemePalette palette) {
    return Column(
      key: const ValueKey('playlists_dedicated_tab'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Suas Playlists',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      '${vm.playlists.length} ${vm.playlists.length == 1 ? "playlist criada" : "playlists criadas"}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white60,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: palette.primary,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                ),
                onPressed: () => showCreatePlaylistDialog(context, vm),
                icon: const Icon(Icons.add_rounded, size: 19),
                label: const Text(
                  'Criar playlist',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: vm.playlists.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.queue_music_rounded,
                          size: 52,
                          color: palette.primary,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Nenhuma playlist criada ainda',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Crie playlists para academia, foco ou viagem e adicione suas músicas Offline ou Online.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white60, fontSize: 13),
                        ),
                        const SizedBox(height: 18),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: palette.primary,
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 12,
                            ),
                          ),
                          onPressed: () =>
                              showCreatePlaylistDialog(context, vm),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text(
                            'Criar primeira playlist',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  itemCount: vm.playlists.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final pl = vm.playlists[index];
                    final accent = Color(pl.accentHex);
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PlaylistDetailScreen(
                              viewModel: vm,
                              playlistId: pl.id,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: palette.bgCard,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [accent, palette.bgSurface],
                                ),
                              ),
                              child: pl.tracks.isNotEmpty
                                  ? CyberArtwork(
                                      track: pl.tracks.first,
                                      size: 58,
                                      borderRadius: 8,
                                    )
                                  : const Icon(
                                      Icons.queue_music_rounded,
                                      color: Colors.white,
                                      size: 28,
                                    ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    pl.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Playlist · ${pl.tracks.length} ${pl.tracks.length == 1 ? "música" : "músicas"}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white60,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (pl.tracks.isNotEmpty)
                              IconButton(
                                tooltip: 'Tocar playlist',
                                onPressed: () => vm.playTrack(
                                  pl.tracks.first,
                                  contextQueue: pl.tracks,
                                ),
                                icon: Icon(
                                  Icons.play_circle_fill_rounded,
                                  color: palette.primary,
                                  size: 36,
                                ),
                              ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: Colors.white54,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildSpotifyBottomNav(MusicViewModel vm, AppThemePalette palette) {
    return Container(
      padding: const EdgeInsets.only(top: 6, bottom: 8),
      decoration: BoxDecoration(
        color: palette.bgDeep.withValues(alpha: 0.96),
        border: const Border(
          top: BorderSide(color: Colors.white10, width: 0.6),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _SpotifyNavItem(
            icon: Icons.home_filled,
            label: 'Início',
            selected: vm.navIndex == 0,
            onTap: () => vm.setNavIndex(0),
          ),
          _SpotifyNavItem(
            icon: Icons.search_rounded,
            label: 'Buscar',
            selected: vm.navIndex == 1,
            onTap: () => vm.setNavIndex(1),
          ),
          _SpotifyNavItem(
            icon: Icons.library_music_rounded,
            label: 'Sua Biblioteca',
            selected: vm.navIndex == 2,
            onTap: () => vm.setNavIndex(2),
          ),
          _SpotifyNavItem(
            icon: Icons.queue_music_rounded,
            label: 'Playlist',
            selected: vm.navIndex == 3,
            onTap: () => vm.setNavIndex(3),
          ),
          _SpotifyNavItem(
            icon: Icons.settings_outlined,
            label: 'Ajustes',
            selected: false,
            onTap: _openSettings,
          ),
        ],
      ),
    );
  }
}

class _SpotifyPill extends StatelessWidget {
  const _SpotifyPill({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.surfaceColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final Color surfaceColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? activeColor : surfaceColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? Colors.black : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _SpotifyQuickTile extends StatelessWidget {
  const _SpotifyQuickTile({
    required this.title,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Container(
          color: bgColor,
          child: Row(
            children: [
              Container(
                width: 48,
                height: double.infinity,
                color: color.withValues(alpha: 0.25),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpotifyTrackTile extends StatelessWidget {
  const _SpotifyTrackTile({
    required this.track,
    required this.viewModel,
    required this.palette,
    required this.onTap,
    this.onRemoveFromContext,
    this.removeContextLabel,
  });

  final Track track;
  final MusicViewModel viewModel;
  final AppThemePalette palette;
  final VoidCallback onTap;
  final VoidCallback? onRemoveFromContext;
  final String? removeContextLabel;

  @override
  Widget build(BuildContext context) {
    final isCurrent = viewModel.currentTrack?.id == track.id;
    final isLater = viewModel.isSavedForLater(track.id);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: CyberArtwork(track: track, size: 48, borderRadius: 6),
      title: Row(
        children: [
          if (isCurrent) ...[
            AnimatedEqualizer(
              isPlaying: viewModel.isPlaying,
              color: palette.primary,
              size: 14,
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              track.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: isCurrent ? palette.primary : Colors.white,
              ),
            ),
          ),
        ],
      ),
      subtitle: Text(
        '${track.isOffline ? "Offline" : (track.source == TrackSource.spotify ? "Spotify" : "YouTube")} · ${track.artist}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12, color: Colors.white60),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!track.isOffline)
            viewModel.isDownloading(track.id)
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: palette.primary,
                      ),
                    ),
                  )
                : IconButton(
                    tooltip: viewModel.isDownloadedOffline(track)
                        ? 'Baixada'
                        : 'Baixar',
                    onPressed: () => viewModel.downloadTrackToOffline(track),
                    icon: Icon(
                      viewModel.isDownloadedOffline(track)
                          ? Icons.download_done_rounded
                          : Icons.download_for_offline_outlined,
                      size: 21,
                      color: viewModel.isDownloadedOffline(track)
                          ? palette.primary
                          : Colors.white60,
                    ),
                  ),
          IconButton(
            tooltip: 'Ouvir Depois',
            onPressed: () => viewModel.toggleListenLater(track),
            icon: Icon(
              isLater ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              size: 20,
              color: isLater ? palette.primary : Colors.white54,
            ),
          ),
          IconButton(
            onPressed: () => showTrackActionsSheet(
              context,
              viewModel,
              track,
              onRemoveFromContext: onRemoveFromContext,
              removeContextLabel: removeContextLabel,
            ),
            icon: const Icon(Icons.more_horiz_rounded, color: Colors.white54),
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _SpotifySearchInput extends StatelessWidget {
  const _SpotifySearchInput({
    required this.controller,
    required this.hintText,
    required this.bgColor,
    this.lightBackground = false,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hintText;
  final Color bgColor;
  final bool lightBackground;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final fg = lightBackground ? Colors.black87 : Colors.white;
    final hint = lightBackground ? Colors.black54 : Colors.white54;

    return TextField(
      controller: controller,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textInputAction: TextInputAction.search,
      style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        prefixIcon: Icon(Icons.search_rounded, color: hint, size: 20),
        hintText: hintText,
        hintStyle: TextStyle(color: hint, fontSize: 14),
        filled: true,
        fillColor: bgColor,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _SpotifyNavItem extends StatelessWidget {
  const _SpotifyNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : Colors.white54;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 24, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
