import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/cyber_theme.dart';
import '../view_models/music_view_model.dart';

Future<void> showAppearanceSheet(
  BuildContext context,
  MusicViewModel viewModel,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final palette = CyberColors.paletteFor(viewModel.themePreset);

          return Container(
            decoration: BoxDecoration(
              color: palette.bgSurface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(26)),
              border: Border(
                top: BorderSide(
                  color: palette.primary.withValues(alpha: 0.5),
                  width: 1.2,
                ),
              ),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'TEMAS & ESTILO DO PLAYER',
                      style: GoogleFonts.orbitron(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                        color: CyberColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Estilo do Player (toque no Mini Player para ver em tela cheia)',
                      style: TextStyle(
                        fontSize: 12,
                        color: CyberColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _StyleOptionCard(
                            icon: Icons.album_rounded,
                            label: 'Disco Vinil',
                            selected: viewModel.playerStyle ==
                                PlayerVisualStyle.vinylDisc,
                            accent: palette.primary,
                            cardColor: palette.bgCard,
                            onTap: () => viewModel
                                .setPlayerStyle(PlayerVisualStyle.vinylDisc),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StyleOptionCard(
                            icon: Icons.crop_square_rounded,
                            label: 'Card Neon',
                            selected: viewModel.playerStyle ==
                                PlayerVisualStyle.neonCard,
                            accent: palette.primary,
                            cardColor: palette.bgCard,
                            onTap: () => viewModel
                                .setPlayerStyle(PlayerVisualStyle.neonCard),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _StyleOptionCard(
                            icon: Icons.blur_circular_rounded,
                            label: 'Orbe Pulso',
                            selected: viewModel.playerStyle ==
                                PlayerVisualStyle.pulseOrb,
                            accent: palette.primary,
                            cardColor: palette.bgCard,
                            onTap: () => viewModel
                                .setPlayerStyle(PlayerVisualStyle.pulseOrb),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Paletas FlexColorScheme (8 Temas)',
                      style: TextStyle(
                        fontSize: 12,
                        color: CyberColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    GridView.count(
                      shrinkWrap: true,
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 3.0,
                      physics: const NeverScrollableScrollPhysics(),
                      children: AppThemePreset.values.map((preset) {
                        final p = CyberColors.paletteFor(preset);
                        final selected = viewModel.themePreset == preset;
                        return GestureDetector(
                          onTap: () => viewModel.setThemePreset(preset),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              color: p.bgCard,
                              border: Border.all(
                                color: selected
                                    ? p.primary
                                    : CyberColors.borderSubtle,
                                width: selected ? 1.8 : 1,
                              ),
                              boxShadow: selected
                                  ? [
                                      BoxShadow(
                                        color: p.primary.withValues(alpha: 0.3),
                                        blurRadius: 12,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        p.primary,
                                        p.secondary,
                                        p.offlineAccent,
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    p.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: CyberColors.textPrimary,
                                    ),
                                  ),
                                ),
                                if (selected)
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 16,
                                    color: p.primary,
                                  ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

class _StyleOptionCard extends StatelessWidget {
  const _StyleOptionCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.accent,
    required this.cardColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color accent;
  final Color cardColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: selected
              ? accent.withValues(alpha: 0.18)
              : cardColor.withValues(alpha: 0.7),
          border: Border.all(
            color: selected ? accent : CyberColors.borderSubtle,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 26,
              color: selected ? accent : CyberColors.textSecondary,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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
