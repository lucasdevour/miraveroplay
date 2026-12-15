import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/track.dart';
import '../../../core/theme/cyber_theme.dart';
import '../view_models/music_view_model.dart';
import '../widgets/appearance_sheet.dart';
import '../widgets/bluetooth_devices_sheet.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.viewModel});

  final MusicViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final palette = CyberColors.paletteFor(viewModel.themePreset);
        final isOffline = viewModel.mode == PlaybackMode.offline;

        return Scaffold(
          backgroundColor: palette.bgDeep,
          appBar: AppBar(
            backgroundColor: palette.bgSurface,
            elevation: 0,
            title: const Text(
              'Configurações',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: CyberColors.textPrimary,
              ),
            ),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  // Perfil / Cabeçalho estilo Spotify
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: palette.bgSurface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            'assets/images/miraveroplay_icon.png',
                            width: 52,
                            height: 52,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Miraveroplay',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: CyberColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${viewModel.offlineTracks.length} offline · ${viewModel.playlists.length} playlists · ${viewModel.listenLaterTracks.length} salvas',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: CyberColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const _SettingsHeader('MODO DE OPERAÇÃO'),
                  _SettingsCard(
                    color: palette.bgSurface,
                    children: [
                      SwitchListTile(
                        activeThumbColor: palette.primary,
                        secondary: Icon(
                          isOffline
                              ? Icons.wifi_off_rounded
                              : Icons.wifi_rounded,
                          color: palette.primary,
                        ),
                        title: const Text(
                          'Modo Offline',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: CyberColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          isOffline
                              ? 'Ativado — tocando apenas músicas baixadas no celular'
                              : 'Desativado — streaming YouTube e Spotify liberado',
                          style: const TextStyle(
                            fontSize: 12,
                            color: CyberColors.textSecondary,
                          ),
                        ),
                        value: isOffline,
                        onChanged: (val) => viewModel.setMode(
                          val ? PlaybackMode.offline : PlaybackMode.online,
                        ),
                      ),
                    ],
                  ),

                  const _SettingsHeader('BLUETOOTH & DISPOSITIVOS'),
                  _SettingsCard(
                    color: palette.bgSurface,
                    children: [
                      ListTile(
                        leading: Icon(
                          Icons.bluetooth_audio_rounded,
                          color: palette.primary,
                        ),
                        title: const Text(
                          'Conectar a um dispositivo',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: CyberColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          viewModel.selectedAudioOutput,
                          style: TextStyle(
                            fontSize: 12,
                            color: palette.primary,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: CyberColors.textSecondary,
                        ),
                        onTap: () =>
                            showBluetoothDevicesSheet(context, viewModel),
                      ),
                      const Divider(height: 1, color: Colors.white10),
                      SwitchListTile(
                        activeThumbColor: palette.primary,
                        secondary: const Icon(
                          Icons.headset_off_rounded,
                          color: CyberColors.textSecondary,
                        ),
                        title: const Text(
                          'Pausar ao desconectar fone',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: CyberColors.textPrimary,
                          ),
                        ),
                        subtitle: const Text(
                          'Pausa a música se o Bluetooth desconectar',
                          style: TextStyle(
                            fontSize: 12,
                            color: CyberColors.textSecondary,
                          ),
                        ),
                        value: viewModel.pauseOnBluetoothDisconnect,
                        onChanged: viewModel.setPauseOnBluetoothDisconnect,
                      ),
                    ],
                  ),

                  const _SettingsHeader('APARÊNCIA & PLAYER'),
                  _SettingsCard(
                    color: palette.bgSurface,
                    children: [
                      ListTile(
                        leading: Icon(
                          Icons.palette_rounded,
                          color: palette.primary,
                        ),
                        title: const Text(
                          'Tema e Estilo do Player',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: CyberColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          '${palette.name} · ${_styleLabel(viewModel.playerStyle)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: CyberColors.textSecondary,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: CyberColors.textSecondary,
                        ),
                        onTap: () => showAppearanceSheet(context, viewModel),
                      ),
                    ],
                  ),

                  const _SettingsHeader('QUALIDADE DE ÁUDIO & REPRODUÇÃO'),
                  _SettingsCard(
                    color: palette.bgSurface,
                    children: [
                      ListTile(
                        leading: const Icon(
                          Icons.high_quality_rounded,
                          color: CyberColors.textSecondary,
                        ),
                        title: const Text(
                          'Qualidade do Streaming',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: CyberColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          viewModel.audioQuality,
                          style: const TextStyle(
                            fontSize: 12,
                            color: CyberColors.textSecondary,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: CyberColors.textSecondary,
                        ),
                        onTap: () => _showQualityPicker(context, palette),
                      ),
                      const Divider(height: 1, color: Colors.white10),
                      ListTile(
                        leading: const Icon(
                          Icons.speed_rounded,
                          color: CyberColors.textSecondary,
                        ),
                        title: const Text(
                          'Velocidade de Reprodução',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: CyberColors.textPrimary,
                          ),
                        ),
                        trailing: Text(
                          '${viewModel.playbackSpeed}x',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: palette.primary,
                          ),
                        ),
                        onTap: () {
                          const speeds = [0.75, 1.0, 1.25, 1.5];
                          final i = speeds.indexOf(viewModel.playbackSpeed);
                          viewModel
                              .setPlaybackSpeed(speeds[(i + 1) % speeds.length]);
                        },
                      ),
                    ],
                  ),

                  const _SettingsHeader(
                      'MODO HÍBRIDO & SERVIDOR PC (SITE-BAIXAR-MUSICA)'),
                  _SettingsCard(
                    color: palette.bgSurface,
                    children: [
                      ListTile(
                        leading: Icon(
                          Icons.cloud_download_outlined,
                          color: palette.primary,
                        ),
                        title: const Text(
                          'Endereço do Servidor PC',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: CyberColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          viewModel.downloadServerUrl,
                          style: TextStyle(
                            fontSize: 12,
                            color: palette.primary,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.edit_outlined,
                          size: 19,
                          color: CyberColors.textSecondary,
                        ),
                        onTap: () => _showServerUrlDialog(context, palette),
                      ),
                      const Divider(height: 1, color: Colors.white10),
                      ListTile(
                        leading: const Icon(
                          Icons.wifi_tethering_rounded,
                          color: CyberColors.textSecondary,
                        ),
                        title: const Text(
                          'Testar conexão com o servidor',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: CyberColors.textPrimary,
                          ),
                        ),
                        subtitle: const Text(
                          'No Wi-Fi de casa usa o PC (áudio nativo + tela bloqueada + baixar MP3). No 4G/5G usa o Player Oficial do YouTube automaticamente.',
                          style: TextStyle(
                            fontSize: 12,
                            color: CyberColors.textSecondary,
                          ),
                        ),
                        onTap: viewModel.testDownloadServerConnection,
                      ),
                    ],
                  ),

                  const _SettingsHeader('ARMAZENAMENTO & BIBLIOTECA'),
                  _SettingsCard(
                    color: palette.bgSurface,
                    children: [
                      ListTile(
                        leading: const Icon(
                          Icons.folder_open_rounded,
                          color: CyberColors.textSecondary,
                        ),
                        title: const Text(
                          'Importar Músicas Offline',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: CyberColors.textPrimary,
                          ),
                        ),
                        subtitle: const Text(
                          'Adicionar MP3, M4A, WAV ou FLAC do dispositivo',
                          style: TextStyle(
                            fontSize: 12,
                            color: CyberColors.textSecondary,
                          ),
                        ),
                        onTap: viewModel.importOfflineMusic,
                      ),
                      const Divider(height: 1, color: Colors.white10),
                      ListTile(
                        leading: const Icon(
                          Icons.cleaning_services_rounded,
                          color: CyberColors.textSecondary,
                        ),
                        title: const Text(
                          'Limpar Histórico Recente',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: CyberColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          '${viewModel.recentTracks.length} itens no histórico',
                          style: const TextStyle(
                            fontSize: 12,
                            color: CyberColors.textSecondary,
                          ),
                        ),
                        onTap: viewModel.clearRecentHistory,
                      ),
                    ],
                  ),

                  const _SettingsHeader('SOBRE'),
                  _SettingsCard(
                    color: palette.bgSurface,
                    children: const [
                      ListTile(
                        leading: Icon(
                          Icons.info_outline_rounded,
                          color: CyberColors.textSecondary,
                        ),
                        title: Text(
                          'Miraveroplay',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: CyberColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          'Versão 3.0 · Player Híbrido iOS (Offline + YT/Spotify)',
                          style: TextStyle(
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
          ),
        );
      },
    );
  }

  String _styleLabel(PlayerVisualStyle style) {
    return switch (style) {
      PlayerVisualStyle.neonCard => 'Card Spotify',
      PlayerVisualStyle.vinylDisc => 'Disco Vinil',
      PlayerVisualStyle.pulseOrb => 'Orbe Pulso',
    };
  }

  Future<void> _showServerUrlDialog(
    BuildContext context,
    AppThemePalette palette,
  ) async {
    final controller =
        TextEditingController(text: viewModel.downloadServerUrl);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: palette.bgSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Servidor site-baixar-musica',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: CyberColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'No iPhone pelo Wi-Fi de casa, use o IP do seu PC (ex: http://192.168.0.155:8000). Fora de casa no 4G/5G, o app alterna automaticamente para o Player Oficial do YouTube.',
                  style: TextStyle(
                    fontSize: 12,
                    color: CyberColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: controller,
                  style: const TextStyle(color: CyberColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'http://192.168.0.155:8000',
                    filled: true,
                    fillColor: palette.bgDeep,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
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
                        backgroundColor: palette.primary,
                        foregroundColor: Colors.black,
                      ),
                      onPressed: () {
                        viewModel.setDownloadServerUrl(controller.text);
                        Navigator.of(dialogContext).pop();
                      },
                      child: const Text(
                        'Salvar',
                        style: TextStyle(fontWeight: FontWeight.w700),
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
  }

  Future<void> _showQualityPicker(
    BuildContext context,
    AppThemePalette palette,
  ) async {
    const qualities = [
      'Automática',
      'Normal (128 kbps)',
      'Alta (256 kbps)',
      'Muito Alta (Máxima)',
    ];
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              const Text(
                'Qualidade de Áudio',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: CyberColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              ...qualities.map(
                (q) => ListTile(
                  title: Text(
                    q,
                    style: const TextStyle(color: CyberColors.textPrimary),
                  ),
                  trailing: viewModel.audioQuality == q
                      ? Icon(Icons.check_rounded, color: palette.primary)
                      : null,
                  onTap: () {
                    viewModel.setAudioQuality(q);
                    Navigator.of(sheetContext).pop();
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }
}

class _SettingsHeader extends StatelessWidget {
  const _SettingsHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
          color: CyberColors.textSecondary,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.color, required this.children});

  final Color color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(children: children),
    );
  }
}
