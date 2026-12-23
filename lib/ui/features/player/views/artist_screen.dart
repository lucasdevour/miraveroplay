import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/track.dart';
import '../../../core/theme/cyber_theme.dart';
import '../../../core/widgets/cyber_widgets.dart';
import '../view_models/music_view_model.dart';
import '../widgets/track_actions_sheet.dart';

class ArtistScreen extends StatelessWidget {
  const ArtistScreen({
    super.key,
    required this.viewModel,
    required this.artistName,
  });

  final MusicViewModel viewModel;
  final String artistName;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final palette = CyberColors.paletteFor(viewModel.themePreset);
        final target = artistName.trim().toLowerCase();

        final allTracks = <Track>[];
        final seenIds = <String>{};
        void addMatches(Iterable<Track> source) {
          for (final t in source) {
            if (seenIds.contains(t.id)) continue;
            if (t.artist.trim().toLowerCase().contains(target)) {
              seenIds.add(t.id);
              allTracks.add(t);
            }
          }
        }

        addMatches(viewModel.offlineTracks);
        addMatches(viewModel.favoriteTracks);
        addMatches(viewModel.listenLaterTracks);
        addMatches(viewModel.recentTracks);
        addMatches(viewModel.onlineResults);

        final heroTrack = allTracks.isNotEmpty ? allTracks.first : null;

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
                        palette.primary.withValues(alpha: 0.45),
                        palette.bgDeep,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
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
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              if (heroTrack != null)
                                CyberArtwork(
                                  track: heroTrack,
                                  size: 88,
                                  borderRadius: 44,
                                )
                              else
                                Container(
                                  width: 88,
                                  height: 88,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: palette.bgCard,
                                  ),
                                  child: Icon(
                                    Icons.person_rounded,
                                    size: 42,
                                    color: palette.primary,
                                  ),
                                ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      artistName,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: -0.4,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${allTracks.length} ${allTracks.length == 1 ? "música na sua biblioteca" : "músicas na sua biblioteca"}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              if (allTracks.isNotEmpty)
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: palette.primary,
                                    foregroundColor: Colors.black,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 11,
                                    ),
                                  ),
                                  onPressed: () => viewModel.playTrack(
                                    allTracks.first,
                                    contextQueue: allTracks,
                                  ),
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: const Text(
                                    'Tocar',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 10),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white24),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                ),
                                onPressed: () {
                                  viewModel.setMode(PlaybackMode.online);
                                  viewModel.setNavIndex(1);
                                  viewModel.searchOnline(artistName);
                                  Navigator.of(context).pop();
                                },
                                icon: const Icon(
                                  Icons.search_rounded,
                                  size: 18,
                                ),
                                label: const Text('Buscar mais Online'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (allTracks.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Text(
                        'Nenhuma faixa salva deste artista ainda.\nToque em "Buscar mais Online" acima para encontrar músicas.',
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
                      final track = allTracks[index];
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
                          '${track.isOffline ? "Offline" : "Online"} · ${track.album}',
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
                          ),
                          icon: const Icon(
                            Icons.more_horiz_rounded,
                            color: Colors.white54,
                          ),
                        ),
                        onTap: () => viewModel.playTrack(
                          track,
                          contextQueue: allTracks,
                        ),
                      );
                    },
                    childCount: allTracks.length,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
