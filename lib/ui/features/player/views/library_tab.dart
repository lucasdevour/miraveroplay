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
  // 0: Todas as Músicas, 1: Favoritas, 2: Ouvir Depois, 3: Playlists
  int _selectedSection = 0;
  final TextEditingController _filterController = TextEditingController();

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final palette = CyberColors.paletteFor(vm.themePreset);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Sua Biblioteca',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: palette.primary,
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
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _SectionChip(
                label: 'Todas as Músicas (${vm.offlineTracks.length})',
                icon: Icons.library_music_rounded,
                selected: _selectedSection == 0,
                activeColor: palette.primary,
                surfaceColor: palette.bgCard,
                onTap: () => setState(() => _selectedSection = 0),
              ),
              const SizedBox(width: 8),
              _SectionChip(
                label: 'Favoritas (${vm.favoriteTracks.length})',
                icon: Icons.favorite_rounded,
                selected: _selectedSection == 1,
                activeColor: palette.primary,
                surfaceColor: palette.bgCard,
                onTap: () => setState(() => _selectedSection = 1),
              ),
              const SizedBox(width: 8),
              _SectionChip(
                label: 'Ouvir Depois (${vm.listenLaterTracks.length})',
                icon: Icons.bookmark_rounded,
                selected: _selectedSection == 2,
                activeColor: palette.primary,
                surfaceColor: palette.bgCard,
                onTap: () => setState(() => _selectedSection = 2),
              ),
              const SizedBox(width: 8),
              _SectionChip(
                label: 'Playlists (${vm.playlists.length})',
                icon: Icons.queue_music_rounded,
                selected: _selectedSection == 3,
                activeColor: palette.primary,
                surfaceColor: palette.bgCard,
                onTap: () => setState(() => _selectedSection = 3),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: switch (_selectedSection) {
              0 => _buildAllSongsSection(context, vm, palette),
              1 => _buildTrackCollection(
                  context,
                  vm,
                  palette,
                  key: const ValueKey('favs'),
                  tracks: vm.favoriteTracks,
                  emptyTitle: 'Sem músicas favoritas ainda',
                  emptySubtitle:
                      'Curta suas músicas favoritas no player ou nos três pontinhos (⋯) para acessá-las aqui.',
                  removeLabel: 'Remover das Favoritas',
                  onRemove: vm.toggleFavorite,
                ),
              2 => _buildTrackCollection(
                  context,
                  vm,
                  palette,
                  key: const ValueKey('later'),
                  tracks: vm.listenLaterTracks,
                  emptyTitle: 'Nada em Ouvir Depois',
                  emptySubtitle:
                      'Toque no ícone de marcador em qualquer música Offline ou Online para guardar aqui.',
                  removeLabel: 'Remover de "Ouvir Depois"',
                  onRemove: vm.toggleListenLater,
                ),
              _ => _buildPlaylistsSection(context, vm, palette),
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAllSongsSection(
    BuildContext context,
    MusicViewModel vm,
    AppThemePalette palette,
  ) {
    final query = _filterController.text.trim().toLowerCase();
    var tracks = vm.sortedOfflineTracks;
    if (query.isNotEmpty) {
      tracks = tracks
          .where(
            (t) =>
                t.title.toLowerCase().contains(query) ||
                t.artist.toLowerCase().contains(query) ||
                t.album.toLowerCase().contains(query),
          )
          .toList();
    }

    const sortOptions = <(OfflineSortOrder, String)>[
      (OfflineSortOrder.newest, 'Mais recentes'),
      (OfflineSortOrder.titleAsc, 'A–Z'),
      (OfflineSortOrder.titleDesc, 'Z–A'),
      (OfflineSortOrder.artistAsc, 'Artista'),
      (OfflineSortOrder.albumAsc, 'Álbum'),
      (OfflineSortOrder.oldest, 'Mais antigas'),
    ];

    return Column(
      key: const ValueKey('all_offline_songs'),
      children: [
        if (vm.offlineTracks.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _filterController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: Colors.white54,
                  size: 20,
                ),
                suffixIcon: _filterController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _filterController.clear();
                          setState(() {});
                        },
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white54,
                          size: 18,
                        ),
                      ),
                hintText: 'Buscar por nome, artista ou álbum...',
                hintStyle: const TextStyle(color: Colors.white54, fontSize: 14),
                filled: true,
                fillColor: palette.bgCard,
                contentPadding: const EdgeInsets.symmetric(vertical: 11),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Row(
              children: [
                const Icon(
                  Icons.swap_vert_rounded,
                  size: 16,
                  color: Colors.white60,
                ),
                const SizedBox(width: 5),
                Text(
                  '${tracks.length} ${tracks.length == 1 ? "música" : "músicas"} · Classificar:',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white60,
                  ),
                ),
                const Spacer(),
                if (tracks.isNotEmpty)
                  GestureDetector(
                    onTap: () => vm.playTrack(
                      tracks.first,
                      contextQueue: tracks,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.play_circle_fill_rounded,
                          color: palette.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Tocar tudo',
                          style: TextStyle(
                            color: palette.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: 32,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: sortOptions.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final opt = sortOptions[index];
                final selected = vm.offlineSortOrder == opt.$1;
                return GestureDetector(
                  onTap: () => vm.setOfflineSortOrder(opt.$1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? palette.primary : palette.bgCard,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Center(
                      child: Text(
                        opt.$2,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? Colors.black : Colors.white,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
        ],
        Expanded(
          child: _buildTrackCollection(
            context,
            vm,
            palette,
            key: const ValueKey('offline_all_list'),
            tracks: tracks,
            emptyTitle: vm.offlineTracks.isEmpty
                ? 'Nenhuma música na biblioteca'
                : 'Nenhuma música corresponde ao filtro',
            emptySubtitle: vm.offlineTracks.isEmpty
                ? 'Importe seus arquivos MP3, M4A, WAV ou FLAC para vê-los todos aqui e classificar por A–Z, artista, álbum ou data.'
                : 'Tente outro termo na barra de busca acima.',
            removeLabel: 'Apagar arquivo Offline',
            onRemove: vm.removeOfflineTrack,
            showImportWhenEmpty: vm.offlineTracks.isEmpty,
          ),
        ),
      ],
    );
  }

  Widget _buildPlaylistsSection(
    BuildContext context,
    MusicViewModel vm,
    AppThemePalette palette,
  ) {
    return Column(
      key: const ValueKey('playlists'),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: palette.primary,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: () => showCreatePlaylistDialog(context, vm),
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Criar nova playlist',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: vm.playlists.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(28),
                    child: Text(
                      'Nenhuma playlist criada ainda.\nToque em "Criar nova playlist" acima.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white60, height: 1.5),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
                  itemCount: vm.playlists.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final pl = vm.playlists[index];
                    final color = Color(pl.accentHex);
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
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                gradient: LinearGradient(
                                  colors: [color, palette.bgSurface],
                                ),
                              ),
                              child: pl.tracks.isNotEmpty
                                  ? CyberArtwork(
                                      track: pl.tracks.first,
                                      size: 52,
                                      borderRadius: 8,
                                    )
                                  : const Icon(
                                      Icons.queue_music_rounded,
                                      color: Colors.white,
                                      size: 26,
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
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${pl.tracks.length} ${pl.tracks.length == 1 ? "música" : "músicas"}',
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
                                onPressed: () => vm.playTrack(
                                  pl.tracks.first,
                                  contextQueue: pl.tracks,
                                ),
                                icon: Icon(
                                  Icons.play_circle_fill_rounded,
                                  color: palette.primary,
                                  size: 34,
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

  Widget _buildTrackCollection(
    BuildContext context,
    MusicViewModel vm,
    AppThemePalette palette, {
    required Key key,
    required List<Track> tracks,
    required String emptyTitle,
    required String emptySubtitle,
    required String removeLabel,
    required Future<void> Function(Track) onRemove,
    bool showImportWhenEmpty = false,
  }) {
    if (tracks.isEmpty) {
      return Center(
        key: key,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.library_music_rounded,
                size: 46,
                color: palette.primary,
              ),
              const SizedBox(height: 12),
              Text(
                emptyTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                emptySubtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.white60,
                  height: 1.4,
                ),
              ),
              if (showImportWhenEmpty) ...[
                const SizedBox(height: 16),
                ElevatedButton(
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
                  onPressed: vm.importOfflineMusic,
                  child: const Text(
                    'Escolher músicas',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      key: key,
      padding: const EdgeInsets.only(bottom: 18),
      itemCount: tracks.length,
      itemBuilder: (context, index) {
        final track = tracks[index];
        final isCurrent = vm.currentTrack?.id == track.id;
        final isLater = vm.isSavedForLater(track.id);

        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 2,
          ),
          leading: CyberArtwork(track: track, size: 48, borderRadius: 6),
          title: Row(
            children: [
              if (isCurrent) ...[
                AnimatedEqualizer(
                  isPlaying: vm.isPlaying,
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
              IconButton(
                tooltip: 'Ouvir Depois',
                onPressed: () => vm.toggleListenLater(track),
                icon: Icon(
                  isLater
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  size: 20,
                  color: isLater ? palette.primary : Colors.white54,
                ),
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
                  Icons.more_horiz_rounded,
                  color: Colors.white54,
                ),
              ),
            ],
          ),
          onTap: () => vm.playTrack(track, contextQueue: tracks),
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
    required this.activeColor,
    required this.surfaceColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: selected ? activeColor : surfaceColor,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? Colors.black : Colors.white70,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? Colors.black : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
