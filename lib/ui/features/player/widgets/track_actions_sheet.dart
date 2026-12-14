import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/track.dart';
import '../../../core/theme/cyber_theme.dart';
import '../../../core/widgets/cyber_widgets.dart';
import '../view_models/music_view_model.dart';

const List<int> kPlaylistNeonColors = [
  0xFF00F0FF, // Cyan
  0xFFFF007F, // Magenta
  0xFF9D4EDD, // Purple
  0xFF00FF9D, // Cyber Green
  0xFFFFB703, // Cyber Amber
];

Future<void> showCreatePlaylistDialog(
  BuildContext context,
  MusicViewModel viewModel, {
  Track? initialTrack,
}) async {
  final controller = TextEditingController();
  int selectedColor = kPlaylistNeonColors.first;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setState) {
          final accent = Color(selectedColor);
          return Dialog(
            backgroundColor: CyberColors.bgSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: accent.withValues(alpha: 0.55)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'NOVA PLAYLIST',
                    style: GoogleFonts.orbitron(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                      color: CyberColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    style: const TextStyle(color: CyberColors.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Ex: Treino Cyber, Madrugada, Favoritas...',
                      hintStyle: const TextStyle(
                        color: CyberColors.textSecondary,
                        fontSize: 13,
                      ),
                      filled: true,
                      fillColor: CyberColors.bgDeep,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: accent.withValues(alpha: 0.35),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: accent, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Cor Neon',
                    style: TextStyle(
                      fontSize: 12,
                      color: CyberColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: kPlaylistNeonColors.map((hex) {
                      final color = Color(hex);
                      final isSelected = selectedColor == hex;
                      return GestureDetector(
                        onTap: () => setState(() => selectedColor = hex),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color,
                            border: Border.all(
                              color: isSelected
                                  ? Colors.white
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: color.withValues(alpha: 0.65),
                                      blurRadius: 14,
                                    ),
                                  ]
                                : null,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        child: const Text(
                          'Cancelar',
                          style: TextStyle(color: CyberColors.textSecondary),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: CyberColors.bgDeep,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () async {
                          final name = controller.text.trim();
                          if (name.isEmpty) return;
                          await viewModel.createPlaylist(name, selectedColor);
                          if (initialTrack != null &&
                              viewModel.playlists.isNotEmpty) {
                            await viewModel.addTrackToPlaylist(
                              viewModel.playlists.first.id,
                              initialTrack,
                            );
                          }
                          if (dialogContext.mounted) {
                            Navigator.of(dialogContext).pop();
                          }
                        },
                        child: Text(
                          'CRIAR',
                          style: GoogleFonts.orbitron(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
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

Future<void> showAddToPlaylistSheet(
  BuildContext context,
  MusicViewModel viewModel,
  Track track,
) async {
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: CyberColors.bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'SALVAR NA PLAYLIST',
                        style: GoogleFonts.orbitron(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          showCreatePlaylistDialog(
                            context,
                            viewModel,
                            initialTrack: track,
                          );
                        },
                        icon: const Icon(
                          Icons.add_rounded,
                          size: 18,
                          color: CyberColors.neonCyan,
                        ),
                        label: const Text(
                          'Nova',
                          style: TextStyle(color: CyberColors.neonCyan),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (viewModel.playlists.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Column(
                        children: [
                          const Text(
                            'Você ainda não criou nenhuma playlist.',
                            style: TextStyle(color: CyberColors.textSecondary),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: CyberColors.neonCyan,
                              foregroundColor: CyberColors.bgDeep,
                            ),
                            onPressed: () {
                              Navigator.of(sheetContext).pop();
                              showCreatePlaylistDialog(
                                context,
                                viewModel,
                                initialTrack: track,
                              );
                            },
                            icon: const Icon(Icons.playlist_add_rounded),
                            label: const Text('Criar Primeira Playlist'),
                          ),
                        ],
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: viewModel.playlists.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final pl = viewModel.playlists[index];
                          final color = Color(pl.accentHex);
                          return ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: color.withValues(alpha: 0.35),
                              ),
                            ),
                            tileColor: CyberColors.bgCard.withValues(alpha: 0.6),
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: color.withValues(alpha: 0.2),
                              ),
                              child: Icon(
                                Icons.queue_music_rounded,
                                color: color,
                              ),
                            ),
                            title: Text(
                              pl.name,
                              style: const TextStyle(
                                color: CyberColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${pl.tracks.length} ${pl.tracks.length == 1 ? "música" : "músicas"}',
                              style: const TextStyle(
                                color: CyberColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            onTap: () {
                              viewModel.addTrackToPlaylist(pl.id, track);
                              Navigator.of(sheetContext).pop();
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

Future<void> showTrackActionsSheet(
  BuildContext context,
  MusicViewModel viewModel,
  Track track, {
  VoidCallback? onRemoveFromContext,
  String? removeContextLabel,
}) async {
  final isFav = viewModel.isFavorite(track.id);
  final isLater = viewModel.isSavedForLater(track.id);

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: CyberColors.bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              Row(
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
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: CyberColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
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
                ],
              ),
              const Divider(height: 24, color: CyberColors.borderSubtle),
              if (!track.isOffline)
                _ActionRow(
                  icon: viewModel.isDownloadedOffline(track)
                      ? Icons.download_done_rounded
                      : Icons.download_for_offline_rounded,
                  color: CyberColors.neonGreen,
                  label: viewModel.isDownloadedOffline(track)
                      ? 'Baixada'
                      : 'Baixar',
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    viewModel.downloadTrackToOffline(track);
                  },
                ),
              _ActionRow(
                icon: isLater
                    ? Icons.bookmark_remove_rounded
                    : Icons.bookmark_add_rounded,
                color: CyberColors.neonCyan,
                label: isLater
                    ? 'Remover de "Ouvir Depois"'
                    : 'Salvar para Ouvir Depois',
                onTap: () {
                  viewModel.toggleListenLater(track);
                  Navigator.of(sheetContext).pop();
                },
              ),
              _ActionRow(
                icon: Icons.playlist_add_rounded,
                color: CyberColors.neonPurple,
                label: 'Adicionar a uma Playlist',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  showAddToPlaylistSheet(context, viewModel, track);
                },
              ),
              _ActionRow(
                icon: isFav
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: CyberColors.neonMagenta,
                label: isFav
                    ? 'Remover das Favoritas'
                    : 'Curtir / Favoritar',
                onTap: () {
                  viewModel.toggleFavorite(track);
                  Navigator.of(sheetContext).pop();
                },
              ),
              _ActionRow(
                icon: Icons.queue_play_next_rounded,
                color: CyberColors.neonGreen,
                label: 'Tocar a Seguir na Fila',
                onTap: () {
                  viewModel.playNextInQueue(track);
                  Navigator.of(sheetContext).pop();
                },
              ),
              _ActionRow(
                icon: Icons.add_to_queue_rounded,
                color: CyberColors.textPrimary,
                label: 'Adicionar ao Final da Fila',
                onTap: () {
                  viewModel.addToQueue(track);
                  Navigator.of(sheetContext).pop();
                },
              ),
              if (onRemoveFromContext != null)
                _ActionRow(
                  icon: Icons.delete_outline_rounded,
                  color: CyberColors.youtubeRed,
                  label: removeContextLabel ?? 'Remover',
                  onTap: () {
                    onRemoveFromContext();
                    Navigator.of(sheetContext).pop();
                  },
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Icon(icon, color: color, size: 22),
      title: Text(
        label,
        style: const TextStyle(
          color: CyberColors.textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }
}
