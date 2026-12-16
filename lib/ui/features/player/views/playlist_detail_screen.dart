import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/track.dart';
import '../../../core/theme/cyber_theme.dart';
import '../../../core/widgets/cyber_widgets.dart';
import '../view_models/music_view_model.dart';
import '../widgets/track_actions_sheet.dart';

class PlaylistDetailScreen extends StatelessWidget {
  const PlaylistDetailScreen({
    super.key,
    required this.viewModel,
    required this.playlistId,
  });

  final MusicViewModel viewModel;
  final String playlistId;

  void _openAddTracksSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddTracksToPlaylistSheet(
        viewModel: viewModel,
        playlistId: playlistId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final idx = viewModel.playlists.indexWhere((p) => p.id == playlistId);
        if (idx == -1) {
          return const Scaffold(
            backgroundColor: Color(0xFF121212),
            body: Center(child: Text('Playlist removida.')),
          );
        }

        final playlist = viewModel.playlists[idx];
        final palette = CyberColors.paletteFor(viewModel.themePreset);
        final headerAccent = Color(playlist.accentHex);

        return Scaffold(
          backgroundColor: palette.bgDeep,
          body: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        headerAccent.withValues(alpha: 0.65),
                        palette.bgDeep,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              CircleAvatar(
                                backgroundColor:
                                    Colors.black.withValues(alpha: 0.35),
                                child: IconButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  icon: const Icon(
                                    Icons.chevron_left_rounded,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Excluir Playlist',
                                onPressed: () async {
                                  await viewModel.deletePlaylist(playlist.id);
                                  if (context.mounted) {
                                    Navigator.of(context).pop();
                                  }
                                },
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Center(
                            child: Container(
                              width: 190,
                              height: 190,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    blurRadius: 28,
                                    offset: const Offset(0, 12),
                                  ),
                                ],
                              ),
                              child: playlist.tracks.isNotEmpty
                                  ? CyberArtwork(
                                      track: playlist.tracks.first,
                                      size: 190,
                                      borderRadius: 10,
                                    )
                                  : Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(10),
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            headerAccent,
                                            palette.bgCard,
                                          ],
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.queue_music_rounded,
                                        size: 72,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            playlist.name,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Miraveroplay · ${playlist.tracks.length} ${playlist.tracks.length == 1 ? "música" : "músicas"}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              IconButton(
                                tooltip: 'Adicionar músicas à playlist',
                                onPressed: () => _openAddTracksSheet(context),
                                icon: const Icon(
                                  Icons.add_circle_outline_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                              TextButton(
                                onPressed: () => _openAddTracksSheet(context),
                                child: const Text(
                                  'Adicionar músicas',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                onPressed: viewModel.toggleShuffle,
                                icon: Icon(
                                  Icons.shuffle_rounded,
                                  color: viewModel.isShuffle
                                      ? palette.primary
                                      : Colors.white70,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: playlist.tracks.isEmpty
                                    ? null
                                    : () => viewModel.playTrack(
                                          playlist.tracks.first,
                                          contextQueue: playlist.tracks,
                                        ),
                                child: Container(
                                  width: 54,
                                  height: 54,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: palette.primary,
                                  ),
                                  child: const Icon(
                                    Icons.play_arrow_rounded,
                                    color: Colors.black,
                                    size: 34,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (playlist.tracks.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Esta playlist ainda está vazia.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Toque no botão (+) para escolher músicas da sua biblioteca Offline ou salvas.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white60,
                              height: 1.4,
                              fontSize: 13,
                            ),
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
                            onPressed: () => _openAddTracksSheet(context),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text(
                              'Adicionar músicas',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final track = playlist.tracks[index];
                      final isCurrent = viewModel.currentTrack?.id == track.id;
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 2,
                        ),
                        leading: CyberArtwork(
                          track: track,
                          size: 48,
                          borderRadius: 6,
                        ),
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
                                  color: isCurrent
                                      ? palette.primary
                                      : Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          '${track.isOffline ? "Offline" : "Online"} · ${track.artist}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white60,
                          ),
                        ),
                        trailing: IconButton(
                          onPressed: () => showTrackActionsSheet(
                            context,
                            viewModel,
                            track,
                            removeContextLabel: 'Remover desta Playlist',
                            onRemoveFromContext: () =>
                                viewModel.removeTrackFromPlaylist(
                              playlist.id,
                              track.id,
                            ),
                          ),
                          icon: const Icon(
                            Icons.more_horiz_rounded,
                            color: Colors.white54,
                          ),
                        ),
                        onTap: () => viewModel.playTrack(
                          track,
                          contextQueue: playlist.tracks,
                        ),
                      );
                    },
                    childCount: playlist.tracks.length,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _AddTracksToPlaylistSheet extends StatefulWidget {
  const _AddTracksToPlaylistSheet({
    required this.viewModel,
    required this.playlistId,
  });

  final MusicViewModel viewModel;
  final String playlistId;

  @override
  State<_AddTracksToPlaylistSheet> createState() =>
      _AddTracksToPlaylistSheetState();
}

class _AddTracksToPlaylistSheetState extends State<_AddTracksToPlaylistSheet> {
  final TextEditingController _searchController = TextEditingController();
  int _sourceFilter = 0; // 0: Todas, 1: Offline, 2: Favoritas, 3: Ouvir Depois

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final palette = CyberColors.paletteFor(vm.themePreset);

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final idx = vm.playlists.indexWhere((p) => p.id == widget.playlistId);
        if (idx == -1) return const SizedBox.shrink();
        final playlist = vm.playlists[idx];

        List<Track> candidates = switch (_sourceFilter) {
          1 => vm.sortedOfflineTracks,
          2 => vm.favoriteTracks,
          3 => vm.listenLaterTracks,
          _ => vm.allSelectableTracksForPlaylist,
        };

        final query = _searchController.text.trim().toLowerCase();
        if (query.isNotEmpty) {
          candidates = candidates
              .where(
                (t) =>
                    t.title.toLowerCase().contains(query) ||
                    t.artist.toLowerCase().contains(query),
              )
              .toList();
        }

        return DraggableScrollableSheet(
          initialChildSize: 0.86,
          minChildSize: 0.55,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: palette.bgSurface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 12, 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Adicionar à playlist',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  '${playlist.name} · ${playlist.tracks.length} ${playlist.tracks.length == 1 ? "selecionada" : "selecionadas"}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white60,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            child: Text(
                              'Concluir',
                              style: TextStyle(
                                color: palette.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: Colors.white54,
                            size: 20,
                          ),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {});
                                  },
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    color: Colors.white54,
                                    size: 18,
                                  ),
                                ),
                          hintText: 'Filtrar por música ou artista...',
                          hintStyle: const TextStyle(
                            color: Colors.white54,
                            fontSize: 14,
                          ),
                          filled: true,
                          fillColor: palette.bgCard,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 11,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          _FilterChipPill(
                            label: 'Todas',
                            selected: _sourceFilter == 0,
                            activeColor: palette.primary,
                            bgColor: palette.bgCard,
                            onTap: () => setState(() => _sourceFilter = 0),
                          ),
                          const SizedBox(width: 8),
                          _FilterChipPill(
                            label: 'Offline (${vm.offlineTracks.length})',
                            selected: _sourceFilter == 1,
                            activeColor: palette.primary,
                            bgColor: palette.bgCard,
                            onTap: () => setState(() => _sourceFilter = 1),
                          ),
                          const SizedBox(width: 8),
                          _FilterChipPill(
                            label: 'Favoritas (${vm.favoriteTracks.length})',
                            selected: _sourceFilter == 2,
                            activeColor: palette.primary,
                            bgColor: palette.bgCard,
                            onTap: () => setState(() => _sourceFilter = 2),
                          ),
                          const SizedBox(width: 8),
                          _FilterChipPill(
                            label:
                                'Ouvir Depois (${vm.listenLaterTracks.length})',
                            selected: _sourceFilter == 3,
                            activeColor: palette.primary,
                            bgColor: palette.bgCard,
                            onTap: () => setState(() => _sourceFilter = 3),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: candidates.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.music_off_rounded,
                                      color: Colors.white54,
                                      size: 40,
                                    ),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'Nenhuma música encontrada nesta categoria.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: palette.primary,
                                        side: BorderSide(color: palette.primary),
                                      ),
                                      onPressed: vm.importOfflineMusic,
                                      icon: const Icon(Icons.folder_open_rounded),
                                      label: const Text('Importar do celular'),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView.builder(
                              controller: scrollController,
                              padding: const EdgeInsets.only(bottom: 20),
                              itemCount: candidates.length,
                              itemBuilder: (context, index) {
                                final track = candidates[index];
                                final alreadyIn = vm.isTrackInPlaylist(
                                  playlist,
                                  track,
                                );
                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 2,
                                  ),
                                  leading: CyberArtwork(
                                    track: track,
                                    size: 46,
                                    borderRadius: 6,
                                  ),
                                  title: Text(
                                    track.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${track.isOffline ? "Offline" : "Online"} · ${track.artist}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.white60,
                                    ),
                                  ),
                                  trailing: IconButton(
                                    tooltip: alreadyIn
                                        ? 'Remover da playlist'
                                        : 'Adicionar à playlist',
                                    onPressed: () {
                                      if (alreadyIn) {
                                        final match = playlist.tracks.firstWhere(
                                          (t) =>
                                              t.id == track.id ||
                                              t.title.toLowerCase() ==
                                                  track.title.toLowerCase(),
                                          orElse: () => track,
                                        );
                                        vm.removeTrackFromPlaylist(
                                          playlist.id,
                                          match.id,
                                        );
                                      } else {
                                        vm.addTrackToPlaylist(
                                          playlist.id,
                                          track,
                                        );
                                      }
                                    },
                                    icon: Icon(
                                      alreadyIn
                                          ? Icons.check_circle_rounded
                                          : Icons.add_circle_outline_rounded,
                                      color: alreadyIn
                                          ? palette.primary
                                          : Colors.white70,
                                      size: 26,
                                    ),
                                  ),
                                  onTap: () {
                                    if (!alreadyIn) {
                                      vm.addTrackToPlaylist(playlist.id, track);
                                    }
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.bgColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final Color bgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? activeColor : bgColor,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? Colors.black : Colors.white70,
            ),
          ),
        ),
      ),
    );
  }
}
