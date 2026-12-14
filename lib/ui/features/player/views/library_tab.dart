import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/track.dart';
import '../../../core/theme/cyber_theme.dart';
import '../../../core/widgets/cyber_widgets.dart';
import '../view_models/music_view_model.dart';
import '../widgets/track_actions_sheet.dart';
import 'playlist_detail_screen.dart';

class LibraryTab extends StatefulWidget {
  const LibraryTab({super.key, required this.viewModel});

  final MusicViewModel viewModel;

  @override
  State<LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends State<LibraryTab> {
  int _selectedSection = 0; // 0: Playlists, 1: Ouvir Depois, 2: Favoritas, 3: Offline

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              _SectionChip(
                label: 'Playlists (${vm.playlists.length})',
                icon: Icons.queue_music_rounded,
                selected: _selectedSection == 0,
                color: scheme.primary,
                onTap: () => setState(() => _selectedSection = 0),
              ),
              const SizedBox(width: 8),
              _SectionChip(
                label: 'Ouvir Depois (${vm.listenLaterTracks.length})',
                icon: Icons.bookmark_rounded,
                selected: _selectedSection == 1,
                color: scheme.secondary,
                onTap: () => setState(() => _selectedSection = 1),
              ),
              const SizedBox(width: 8),
              _SectionChip(
                label: 'Favoritas (${vm.favoriteTracks.length})',
                icon: Icons.favorite_rounded,
                selected: _selectedSection == 2,
                color: scheme.tertiary,
                onTap: () => setState(() => _selectedSection = 2),
              ),
              const SizedBox(width: 8),
              _SectionChip(
                label: 'Offline (${vm.offlineTracks.length})',
                icon: Icons.sd_storage_rounded,
                selected: _selectedSection == 3,
                color: CyberColors.neonGreen,
                onTap: () => setState(() => _selectedSection = 3),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            child: switch (_selectedSection) {
              0 => _buildPlaylistsSection(context, vm),
              1 => _buildTrackCollection(
                  context,
                  vm,
                  key: const ValueKey('later'),
                  tracks: vm.listenLaterTracks,
                  emptyTitle: 'NADA EM OUVIR DEPOIS',
                  emptySubtitle:
                      'Salve músicas do YouTube ou Spotify usando o ícone de marcador para ouvir mais tarde sem precisar baixar.',
                  accent: CyberColors.neonMagenta,
                  removeLabel: 'Remover de "Ouvir Depois"',
                  onRemove: vm.toggleListenLater,
                ),
              2 => _buildTrackCollection(
                  context,
                  vm,
                  key: const ValueKey('favs'),
                  tracks: vm.favoriteTracks,
                  emptyTitle: 'SEM FAVORITAS AINDA',
                  emptySubtitle:
                      'Curta suas músicas favoritas no player ou nos resultados de busca para acessá-las aqui.',
                  accent: CyberColors.neonPurple,
                  removeLabel: 'Remover das Favoritas',
                  onRemove: vm.toggleFavorite,
                ),
              _ => _buildOfflineSection(context, vm),
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPlaylistsSection(BuildContext context, MusicViewModel vm) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      key: const ValueKey('playlists'),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GestureDetector(
            onTap: () => showCreatePlaylistDialog(context, vm),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  colors: [scheme.primary, scheme.secondary],
                ),
                boxShadow: [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.35),
                    blurRadius: 16,
                    spreadRadius: -3,
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.add_circle_outline_rounded,
                    color: CyberColors.bgDeep,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'CRIAR NOVA PLAYLIST',
                    style: GoogleFonts.orbitron(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                      color: CyberColors.bgDeep,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: vm.playlists.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: CyberGlassCard(
                      glowColor: CyberColors.neonCyan,
                      borderColor: CyberColors.neonCyan.withValues(alpha: 0.3),
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.queue_music_rounded,
                            size: 40,
                            color: CyberColors.neonCyan,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'SUAS PLAYLISTS',
                            style: GoogleFonts.orbitron(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Crie listas personalizadas para treino, foco ou viagem e misture faixas Offline e Online.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: CyberColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  itemCount: vm.playlists.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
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
                      child: CyberGlassCard(
                        padding: const EdgeInsets.all(12),
                        borderRadius: 18,
                        glowColor: color,
                        borderColor: color.withValues(alpha: 0.45),
                        child: Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                gradient: LinearGradient(
                                  colors: [
                                    color,
                                    CyberColors.neonMagenta,
                                  ],
                                ),
                              ),
                              child: const Icon(
                                Icons.queue_music_rounded,
                                color: CyberColors.bgDeep,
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
                                    style: GoogleFonts.rajdhani(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: CyberColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    '${pl.tracks.length} ${pl.tracks.length == 1 ? "música" : "músicas"}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: CyberColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (pl.tracks.isNotEmpty)
                              IconButton(
                                onPressed: () => vm.playTrack(
                                  pl.tracks.first,
                                  contextQueue: pl.tracks,
                                ),
                                icon: Icon(
                                  Icons.play_circle_fill_rounded,
                                  color: color,
                                  size: 34,
                                ),
                              ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: CyberColors.textSecondary,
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

  Widget _buildOfflineSection(BuildContext context, MusicViewModel vm) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      key: const ValueKey('offline_lib'),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GestureDetector(
            onTap: vm.isImporting ? null : vm.importOfflineMusic,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  colors: [scheme.tertiary, scheme.secondary],
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.folder_open_rounded, color: Colors.white, size: 19),
                  const SizedBox(width: 8),
                  Text(
                    'IMPORTAR MÚSICAS DO DISPOSITIVO',
                    style: GoogleFonts.orbitron(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _buildTrackCollection(
            context,
            vm,
            key: const ValueKey('offline_list'),
            tracks: vm.offlineTracks,
            emptyTitle: 'COFRE OFFLINE VAZIO',
            emptySubtitle:
                'Importe arquivos MP3, M4A, WAV ou FLAC para ouvir 100% sem internet.',
            accent: CyberColors.neonGreen,
            removeLabel: 'Apagar arquivo Offline',
            onRemove: vm.removeOfflineTrack,
          ),
        ),
      ],
    );
  }

  Widget _buildTrackCollection(
    BuildContext context,
    MusicViewModel vm, {
    required Key key,
    required List<Track> tracks,
    required String emptyTitle,
    required String emptySubtitle,
    required Color accent,
    required String removeLabel,
    required Future<void> Function(Track) onRemove,
  }) {
    if (tracks.isEmpty) {
      return Center(
        key: key,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: CyberGlassCard(
            glowColor: accent,
            borderColor: accent.withValues(alpha: 0.3),
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  emptyTitle,
                  style: GoogleFonts.orbitron(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  emptySubtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: CyberColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView.separated(
      key: key,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      itemCount: tracks.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final track = tracks[index];
        final isCurrent = vm.currentTrack?.id == track.id;
        return GestureDetector(
          onTap: () => vm.playTrack(track, contextQueue: tracks),
          child: CyberGlassCard(
            padding: const EdgeInsets.all(10),
            borderRadius: 16,
            borderColor: isCurrent
                ? accent.withValues(alpha: 0.7)
                : CyberColors.borderSubtle,
            child: Row(
              children: [
                CyberArtwork(track: track, size: 48, borderRadius: 12),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isCurrent ? accent : CyberColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          SourceBadge(source: track.source),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              track.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: CyberColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (isCurrent)
                  AnimatedEqualizer(
                    isPlaying: vm.isPlaying,
                    color: accent,
                    size: 18,
                  ),
                IconButton(
                  onPressed: () => showTrackActionsSheet(
                    context,
                    vm,
                    track,
                    removeContextLabel: removeLabel,
                    onRemoveFromContext: () => onRemove(track),
                  ),
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    color: CyberColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SectionChip extends StatelessWidget {
  const _SectionChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: selected
              ? color.withValues(alpha: 0.2)
              : CyberColors.bgSurface.withValues(alpha: 0.8),
          border: Border.all(
            color: selected
                ? color.withValues(alpha: 0.85)
                : CyberColors.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? color : CyberColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected
                    ? CyberColors.textPrimary
                    : CyberColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
