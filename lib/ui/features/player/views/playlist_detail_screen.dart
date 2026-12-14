import 'package:material_ui/material_ui.dart';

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
                          // Capa grande centralizada estilo Print 3 do Spotify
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
                          // Controles estilo Spotify (Shuffle + Botão Play circular verde grande)
                          Row(
                            children: [
                              IconButton(
                                onPressed: () => viewModel.setNavIndex(1),
                                icon: const Icon(
                                  Icons.add_circle_outline_rounded,
                                  color: Colors.white70,
                                  size: 26,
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
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Text(
                        'Playlist vazia.\nToque em ⋮ em qualquer música Offline ou Online para adicionar aqui.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white60, height: 1.5),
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
