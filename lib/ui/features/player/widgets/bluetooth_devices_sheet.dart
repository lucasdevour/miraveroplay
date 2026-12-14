import 'package:material_ui/material_ui.dart';

import '../../../core/theme/cyber_theme.dart';
import '../view_models/music_view_model.dart';

Future<void> showBluetoothDevicesSheet(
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
          final devices = [
            (
              name: 'Este dispositivo',
              subtitle: 'Alto-falante interno / P2',
              icon: Icons.smartphone_rounded,
            ),
            (
              name: 'Bluetooth • Fones / AirPods',
              subtitle: 'Áudio A2DP de alta qualidade',
              icon: Icons.bluetooth_audio_rounded,
            ),
            (
              name: 'Bluetooth • Caixa / Som do Carro',
              subtitle: 'Controles de mídia AVRCP ativos',
              icon: Icons.speaker_rounded,
            ),
            (
              name: 'AirPlay / Saída iOS',
              subtitle: 'Apple TV, HomePod e caixas Wi-Fi',
              icon: Icons.airplay_rounded,
            ),
          ];

          return Container(
            decoration: BoxDecoration(
              color: palette.bgSurface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Icon(
                          Icons.bluetooth_connected_rounded,
                          color: palette.primary,
                          size: 26,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Dispositivo atual',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: CyberColors.textSecondary,
                                ),
                              ),
                              Text(
                                viewModel.selectedAudioOutput,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: palette.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'SELECIONAR SAÍDA BLUETOOTH / ÁUDIO',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: CyberColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...devices.map((d) {
                      final isSelected =
                          viewModel.selectedAudioOutput == d.name;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: isSelected
                              ? palette.primary.withValues(alpha: 0.14)
                              : palette.bgCard,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: isSelected
                                  ? palette.primary.withValues(alpha: 0.7)
                                  : Colors.transparent,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            leading: Icon(
                              d.icon,
                              color: isSelected
                                  ? palette.primary
                                  : CyberColors.textPrimary,
                            ),
                            title: Text(
                              d.name,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? palette.primary
                                    : CyberColors.textPrimary,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              d.subtitle,
                              style: const TextStyle(
                                color: CyberColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            trailing: isSelected
                                ? Icon(
                                    Icons.check_circle_rounded,
                                    color: palette.primary,
                                  )
                                : null,
                            onTap: () => viewModel.selectAudioOutput(d.name),
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(
                          Icons.volume_down_rounded,
                          color: CyberColors.textSecondary,
                        ),
                        Expanded(
                          child: Slider(
                            value: viewModel.volume,
                            activeColor: palette.primary,
                            onChanged: viewModel.setVolume,
                          ),
                        ),
                        const Icon(
                          Icons.volume_up_rounded,
                          color: CyberColors.textSecondary,
                        ),
                      ],
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: palette.primary,
                      title: const Text(
                        'Pausar ao desconectar Bluetooth',
                        style: TextStyle(
                          fontSize: 14,
                          color: CyberColors.textPrimary,
                        ),
                      ),
                      subtitle: const Text(
                        'Pausa automaticamente quando você tira o fone',
                        style: TextStyle(
                          fontSize: 12,
                          color: CyberColors.textSecondary,
                        ),
                      ),
                      value: viewModel.pauseOnBluetoothDisconnect,
                      onChanged: viewModel.setPauseOnBluetoothDisconnect,
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: palette.bgCard.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: CyberColors.textSecondary,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'No iPhone (.ipa), o áudio roteia automaticamente para qualquer fone Bluetooth ou AirPods pareado nos Ajustes do iOS.',
                              style: TextStyle(
                                fontSize: 11,
                                color: CyberColors.textSecondary,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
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
