import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/services/audio_player_service.dart';
import '../../../../domain/models/track.dart';
import '../../../core/theme/cyber_theme.dart';
import '../../../core/widgets/cyber_widgets.dart';
import '../view_models/music_view_model.dart';
import '../widgets/appearance_sheet.dart';
import '../widgets/track_actions_sheet.dart';
import 'artist_screen.dart';

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({
    super.key,
    required this.viewModel,
  });

  final MusicViewModel viewModel;

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  String? _lastLyricsTrackId;

  @override
  void initState() {
    super.initState();
    _ensureLyricsLoaded();
  }

  void _ensureLyricsLoaded() {
    final track = widget.viewModel.currentTrack;
    if (track != null && track.id != _lastLyricsTrackId) {
      _lastLyricsTrackId = track.id;
      if (widget.viewModel.currentLyrics == null &&
          !widget.viewModel.isLoadingLyrics) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          widget.viewModel.loadLyricsForCurrentTrack();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final track = viewModel.currentTrack;
        if (track == null) {
          return const Scaffold(
            backgroundColor: Color(0xFF121212),
            body: Center(child: Text('Nenhuma música tocando')),
          );
        }

        _ensureLyricsLoaded();

        final palette = CyberColors.paletteFor(viewModel.themePreset);
        final isFav = viewModel.isFavorite(track.id);
        final isLater = viewModel.isSavedForLater(track.id);

        final totalMs = viewModel.duration.inMilliseconds.clamp(1, 1 << 30);
        final currentMs = viewModel.position.inMilliseconds.clamp(0, totalMs);
        final remaining = viewModel.duration > viewModel.position
            ? viewModel.duration - viewModel.position
            : Duration.zero;

        final screenWidth = MediaQuery.of(context).size.width;
        final artworkSize = (screenWidth - 48).clamp(220.0, 340.0);

        return Scaffold(
          backgroundColor: palette.bgDeep,
          body: Stack(
            children: [
              // Fundo cinematográfico suave com blur da capa real
              Positioned.fill(
                child: _buildAmbientBackdrop(track, palette),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.32),
                        palette.bgDeep.withValues(alpha: 0.78),
                        palette.bgDeep.withValues(alpha: 0.98),
                      ],
                      stops: const [0.0, 0.52, 0.88],
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(22, 14, 22, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Barra superior estilo Spotify
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 32,
                                  color: Colors.white,
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  children: [
                                    Text(
                                      track.isOffline
                                          ? 'TOCANDO DO DISPOSITIVO'
                                          : switch (viewModel.activeEngine) {
                                              ActivePlaybackEngine
                                                    .pcServerNative =>
                                                'SERVIDOR PC · ÁUDIO NATIVO',
                                              ActivePlaybackEngine
                                                    .youtubeOfficialEmbed =>
                                                'YOUTUBE OFICIAL · STREAM',
                                              _ => track.source ==
                                                      TrackSource.spotify
                                                  ? 'SPOTIFY BRIDGE'
                                                  : 'YOUTUBE STREAM',
                                            },
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 1.2,
                                        color: Colors.white70,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      track.album,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => showTrackActionsSheet(
                                  context,
                                  viewModel,
                                  track,
                                ),
                                icon: const Icon(
                                  Icons.more_horiz_rounded,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Capa / Visual do Player (Card Spotify, Disco Vinil ou Orbe)
                          Center(
                            child: _buildPlayerVisual(
                              track: track,
                              style: viewModel.playerStyle,
                              isPlaying: viewModel.isPlaying,
                              size: artworkSize,
                              primary: palette.primary,
                              secondary: palette.secondary,
                            ),
                          ),
                          const SizedBox(height: 28),

                          // Título, Artista e ações (+) / Ouvir Depois estilo Spotify
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      track.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    GestureDetector(
                                      onTap: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) => ArtistScreen(
                                              viewModel: viewModel,
                                              artistName: track.artist,
                                            ),
                                          ),
                                        );
                                      },
                                      child: Text(
                                        track.artist,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          color: Colors.white70,
                                          decoration: TextDecoration.underline,
                                          decorationColor: Colors.white24,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Salvar para Ouvir Depois',
                                onPressed: () =>
                                    viewModel.toggleListenLater(track),
                                icon: Icon(
                                  isLater
                                      ? Icons.bookmark_rounded
                                      : Icons.bookmark_border_rounded,
                                  color: isLater
                                      ? palette.primary
                                      : Colors.white70,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Salvar em Playlist / Favoritar',
                                onPressed: () => showAddToPlaylistSheet(
                                  context,
                                  viewModel,
                                  track,
                                ),
                                icon: Icon(
                                  isFav
                                      ? Icons.check_circle_rounded
                                      : Icons.add_circle_outline_rounded,
                                  size: 28,
                                  color: isFav ? palette.primary : Colors.white,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Barra de progresso fina branca estilo Spotify
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              activeTrackColor: Colors.white,
                              inactiveTrackColor:
                                  Colors.white.withValues(alpha: 0.22),
                              thumbColor: Colors.white,
                              overlayColor: Colors.white24,
                              trackHeight: 3.2,
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 6,
                              ),
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 14,
                              ),
                            ),
                            child: Slider(
                              value: currentMs.toDouble(),
                              max: totalMs.toDouble(),
                              onChanged: (value) {
                                viewModel.seek(
                                  Duration(milliseconds: value.round()),
                                );
                              },
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _formatDuration(viewModel.position),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.white70,
                                ),
                              ),
                              Text(
                                '-${_formatDuration(remaining)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Controles principais idênticos ao Spotify (botão branco grande)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                onPressed: viewModel.toggleShuffle,
                                icon: Icon(
                                  Icons.shuffle_rounded,
                                  size: 24,
                                  color: viewModel.isShuffle
                                      ? palette.primary
                                      : Colors.white70,
                                ),
                              ),
                              IconButton(
                                onPressed: viewModel.playPrevious,
                                icon: const Icon(
                                  Icons.skip_previous_rounded,
                                  size: 40,
                                  color: Colors.white,
                                ),
                              ),
                              GestureDetector(
                                onTap: viewModel.togglePlayPause,
                                child: Container(
                                  width: 68,
                                  height: 68,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white,
                                  ),
                                  child: viewModel.isLoadingTrack
                                      ? const Padding(
                                          padding: EdgeInsets.all(20),
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            color: Colors.black,
                                          ),
                                        )
                                      : Icon(
                                          viewModel.isPlaying
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded,
                                          size: 38,
                                          color: Colors.black,
                                        ),
                                ),
                              ),
                              IconButton(
                                onPressed: viewModel.playNext,
                                icon: const Icon(
                                  Icons.skip_next_rounded,
                                  size: 40,
                                  color: Colors.white,
                                ),
                              ),
                              IconButton(
                                onPressed: viewModel.cycleRepeatMode,
                                icon: Icon(
                                  viewModel.repeatMode == PlayerRepeatMode.one
                                      ? Icons.repeat_one_rounded
                                      : Icons.repeat_rounded,
                                  size: 24,
                                  color: viewModel.repeatMode ==
                                          PlayerRepeatMode.off
                                      ? Colors.white70
                                      : palette.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Linha inferior: Vídeo/Timer/Tema/Fila
                          Row(
                            children: [
                              const Spacer(),
                              if (track.youtubeId != null &&
                                  track.youtubeId!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(20),
                                    onTap: viewModel.toggleYouTubeVideo,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: viewModel.showYouTubeVideo
                                              ? 0.22
                                              : 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            viewModel.showYouTubeVideo
                                                ? Icons.music_note_rounded
                                                : Icons.ondemand_video_rounded,
                                            size: 16,
                                            color: viewModel.showYouTubeVideo
                                                ? palette.primary
                                                : Colors.white,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            viewModel.showYouTubeVideo
                                                ? 'Áudio'
                                                : 'Vídeo',
                                            style: const TextStyle(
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
                              IconButton(
                                tooltip: 'Compartilhar',
                                onPressed: () => _showShareCardSheet(
                                  context,
                                  track,
                                  palette,
                                ),
                                icon: const Icon(
                                  Icons.ios_share_rounded,
                                  size: 20,
                                  color: Colors.white70,
                                ),
                              ),
                              if (!track.isOffline)
                                viewModel.isDownloading(track.id)
                                    ? Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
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
                                        tooltip:
                                            viewModel.isDownloadedOffline(track)
                                                ? 'Baixada'
                                                : 'Baixar',
                                        onPressed: () => viewModel
                                            .downloadTrackToOffline(track),
                                        icon: Icon(
                                          viewModel.isDownloadedOffline(track)
                                              ? Icons.download_done_rounded
                                              : Icons
                                                  .download_for_offline_outlined,
                                          size: 22,
                                          color: viewModel
                                                  .isDownloadedOffline(track)
                                              ? palette.primary
                                              : Colors.white70,
                                        ),
                                      ),
                              IconButton(
                                tooltip: 'Estilo / Tema',
                                onPressed: () =>
                                    showAppearanceSheet(context, viewModel),
                                icon: const Icon(
                                  Icons.palette_outlined,
                                  size: 21,
                                  color: Colors.white70,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Sleep Timer',
                                onPressed: () =>
                                    _showSleepTimerSheet(context, viewModel),
                                icon: Icon(
                                  Icons.bedtime_outlined,
                                  size: 21,
                                  color: viewModel.sleepTimerRemaining != null
                                      ? palette.primary
                                      : Colors.white70,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Fila de Reprodução',
                                onPressed: () =>
                                    _showQueueSheet(context, viewModel),
                                icon: const Icon(
                                  Icons.queue_music_rounded,
                                  size: 22,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Card "Prévia da letra" idêntico aos prints 2 e 4 do Spotify!
                          _buildSpotifyLyricsCard(context, viewModel, palette),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSpotifyLyricsCard(
    BuildContext context,
    MusicViewModel vm,
    AppThemePalette palette,
  ) {
    final lyricsText = vm.currentLyrics;
    final hasLyrics = lyricsText != null &&
        lyricsText.isNotEmpty &&
        !lyricsText.startsWith('Letra não encontrada');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Color.lerp(palette.bgCard, palette.primary, 0.22),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Prévia da letra',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              IconButton(
                onPressed: vm.loadLyricsForCurrentTrack,
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: 20,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (vm.isLoadingLyrics)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            )
          else if (vm.currentSyncedLyrics.isNotEmpty)
            Builder(
              builder: (_) {
                final lines = vm.currentSyncedLyrics;
                final activeIdx = vm.activeLyricIndex.clamp(0, lines.length - 1);
                final start = (activeIdx - 1).clamp(0, lines.length - 1);
                final end = (start + 5).clamp(start + 1, lines.length);
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    final slide = Tween<Offset>(
                      begin: const Offset(0, 0.14),
                      end: Offset.zero,
                    ).animate(animation);
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(position: slide, child: child),
                    );
                  },
                  child: Column(
                    key: ValueKey<int>(activeIdx),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = start; i < end; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            lines[i].text,
                            style: TextStyle(
                              fontSize: i == activeIdx ? 20 : 17,
                              fontWeight: i == activeIdx
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              height: 1.35,
                              color: i == activeIdx
                                  ? Colors.white
                                  : (i < activeIdx
                                      ? Colors.white60
                                      : Colors.white38),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            )
          else
            Text(
              lyricsText ?? 'Toque para buscar a letra desta música...',
              maxLines: 8,
              overflow: TextOverflow.fade,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                height: 1.45,
                color: Colors.white,
              ),
            ),
          if (hasLyrics) ...[
            const SizedBox(height: 14),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
              ),
              onPressed: () => _showFullLyricsModal(context, lyricsText, palette),
              child: const Text(
                'Mostrar letra',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showFullLyricsModal(
    BuildContext context,
    String lyrics,
    AppThemePalette palette,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Color.lerp(palette.bgCard, palette.primary, 0.25),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          builder: (_, scrollController) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white38,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Letra completa',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: ListenableBuilder(
                      listenable: widget.viewModel,
                      builder: (context, _) {
                        final synced = widget.viewModel.currentSyncedLyrics;
                        if (synced.isNotEmpty) {
                          final activeIdx = widget.viewModel.activeLyricIndex;
                          return ListView.builder(
                            controller: scrollController,
                            itemCount: synced.length,
                            itemBuilder: (context, i) {
                              final line = synced[i];
                              final isActive = i == activeIdx;
                              final isPast = activeIdx >= 0 && i < activeIdx;
                              return InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => widget.viewModel.seek(line.timestamp),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                    horizontal: 4,
                                  ),
                                  child: AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 220),
                                    style: TextStyle(
                                      fontSize: isActive ? 23 : 19,
                                      fontWeight: isActive
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      height: 1.35,
                                      color: isActive
                                          ? Colors.white
                                          : (isPast
                                              ? Colors.white70
                                              : Colors.white38),
                                    ),
                                    child: Text(line.text),
                                  ),
                                ),
                              );
                            },
                          );
                        }
                        return SingleChildScrollView(
                          controller: scrollController,
                          child: Text(
                            lyrics,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              height: 1.6,
                              color: Colors.white,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAmbientBackdrop(Track track, AppThemePalette palette) {
    Widget? bgImage;
    if (track.artworkBytes != null && track.artworkBytes!.isNotEmpty) {
      bgImage = Image.memory(
        track.artworkBytes!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    } else if (!kIsWeb &&
        track.artworkPath != null &&
        track.artworkPath!.isNotEmpty &&
        File(track.artworkPath!).existsSync()) {
      bgImage = Image.file(
        File(track.artworkPath!),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    } else if (track.artworkUrl != null && track.artworkUrl!.isNotEmpty) {
      bgImage = Image.network(
        track.artworkUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    }

    if (bgImage == null) {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              palette.primary.withValues(alpha: 0.35),
              palette.bgDeep,
            ],
          ),
        ),
      );
    }

    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 34, sigmaY: 34),
      child: Opacity(opacity: 0.72, child: bgImage),
    );
  }

  Widget _buildPlayerVisual({
    required Track track,
    required PlayerVisualStyle style,
    required bool isPlaying,
    required double size,
    required Color primary,
    required Color secondary,
  }) {
    return switch (style) {
      PlayerVisualStyle.vinylDisc => VinylDiscPlayerWidget(
          track: track,
          isPlaying: isPlaying,
          size: size * 0.88,
          primaryColor: primary,
          secondaryColor: secondary,
        ),
      PlayerVisualStyle.pulseOrb => PulseOrbPlayerWidget(
          track: track,
          isPlaying: isPlaying,
          size: size * 0.9,
          primaryColor: primary,
          secondaryColor: secondary,
        ),
      PlayerVisualStyle.neonCard => Hero(
          tag: 'artwork_${track.id}',
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.55),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: CyberArtwork(
              track: track,
              size: size,
              borderRadius: 12,
            ),
          ),
        ),
    };
  }

  Future<void> _showQueueSheet(BuildContext context, MusicViewModel vm) async {
    final palette = CyberColors.paletteFor(vm.themePreset);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return ListenableBuilder(
          listenable: vm,
          builder: (context, _) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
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
                    Text(
                      'Fila de reprodução (${vm.queue.length})',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: vm.queue.length,
                        itemBuilder: (context, index) {
                          final item = vm.queue[index];
                          final isCurrent = vm.currentTrack?.id == item.id;
                          return ListTile(
                            leading: CyberArtwork(
                              track: item,
                              size: 44,
                              borderRadius: 6,
                            ),
                            title: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isCurrent
                                    ? palette.primary
                                    : Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              item.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 12,
                              ),
                            ),
                            trailing: isCurrent
                                ? AnimatedEqualizer(
                                    isPlaying: vm.isPlaying,
                                    color: palette.primary,
                                    size: 18,
                                  )
                                : IconButton(
                                    onPressed: () =>
                                        vm.removeFromQueue(item.id),
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: Colors.white54,
                                    ),
                                  ),
                            onTap: () {
                              vm.playTrack(item);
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

  Future<void> _showSleepTimerSheet(
    BuildContext context,
    MusicViewModel vm,
  ) async {
    final palette = CyberColors.paletteFor(vm.themePreset);
    const options = [
      (label: '15 minutos', duration: Duration(minutes: 15)),
      (label: '30 minutos', duration: Duration(minutes: 30)),
      (label: '45 minutos', duration: Duration(minutes: 45)),
      (label: '1 hora', duration: Duration(hours: 1)),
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
              const SizedBox(height: 14),
              const Text(
                'Temporizador (Sleep Timer)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              ...options.map(
                (opt) => ListTile(
                  leading: Icon(Icons.bedtime_outlined, color: palette.primary),
                  title: Text(
                    opt.label,
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    vm.setSleepTimer(opt.duration);
                    Navigator.of(sheetContext).pop();
                  },
                ),
              ),
              if (vm.sleepTimerRemaining != null)
                ListTile(
                  leading: const Icon(
                    Icons.timer_off_outlined,
                    color: Colors.redAccent,
                  ),
                  title: const Text(
                    'Desativar Timer',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                  onTap: () {
                    vm.setSleepTimer(null);
                    Navigator.of(sheetContext).pop();
                  },
                ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showShareCardSheet(
    BuildContext context,
    Track track,
    AppThemePalette palette,
  ) async {
    final shareLink = track.spotifyUrl ??
        (track.youtubeId != null
            ? 'https://www.youtube.com/watch?v=${track.youtubeId}'
            : null);
    final shareText = shareLink != null
        ? '${track.title} — ${track.artist}\n$shareLink'
        : '${track.title} — ${track.artist} (via Miraveroplay)';

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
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
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.lerp(palette.bgCard, palette.primary, 0.35)!,
                        palette.bgDeep,
                      ],
                    ),
                  ),
                  child: Row(
                    children: [
                      CyberArtwork(track: track, size: 72, borderRadius: 10),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              track.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'MIRAVEROPLAY',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                                color: Colors.white54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: palette.primary,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: shareText));
                      if (sheetContext.mounted) {
                        Navigator.of(sheetContext).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Link/dados da música copiados!',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy_rounded, size: 19),
                    label: Text(
                      shareLink != null ? 'Copiar link' : 'Copiar informações',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString();
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (d.inHours > 0) {
      return '${d.inHours}:${minutes.padLeft(2, '0')}:$seconds';
    }
    return '$minutes:$seconds';
  }
}
