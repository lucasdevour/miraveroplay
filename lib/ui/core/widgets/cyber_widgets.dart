import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models/track.dart';
import '../theme/cyber_theme.dart';

class CyberGlassCard extends StatelessWidget {
  const CyberGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.borderRadius = 20,
    this.glowColor,
    this.borderColor,
    this.blurSigma = 12,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? glowColor;
  final Color? borderColor;
  final double blurSigma;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final effectiveBorder = borderColor ?? CyberColors.borderSubtle;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: glowColor != null
            ? [
                BoxShadow(
                  color: glowColor!.withValues(alpha: 0.18),
                  blurRadius: 20,
                  spreadRadius: -4,
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  scheme.surfaceContainerHigh.withValues(alpha: 0.8),
                  scheme.surface.withValues(alpha: 0.68),
                ],
              ),
              border: Border.all(color: effectiveBorder, width: 1),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class ModeSwitcher extends StatelessWidget {
  const ModeSwitcher({
    super.key,
    required this.mode,
    required this.onChanged,
  });

  final PlaybackMode mode;
  final ValueChanged<PlaybackMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isOffline = mode == PlaybackMode.offline;
    final activeColor = isOffline ? scheme.tertiary : scheme.primary;
    final secondaryColor = isOffline ? scheme.primary : scheme.secondary;

    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: activeColor.withValues(alpha: 0.45),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: activeColor.withValues(alpha: 0.2),
            blurRadius: 18,
            spreadRadius: -4,
          ),
        ],
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment:
                isOffline ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: LinearGradient(
                    colors: [
                      activeColor.withValues(alpha: 0.34),
                      secondaryColor.withValues(alpha: 0.26),
                    ],
                  ),
                  border: Border.all(
                    color: activeColor.withValues(alpha: 0.85),
                    width: 1,
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _ModeTabButton(
                  icon: Icons.wifi_off_rounded,
                  label: 'OFFLINE',
                  subtitle: 'Local',
                  isSelected: isOffline,
                  accent: scheme.tertiary,
                  onTap: () => onChanged(PlaybackMode.offline),
                ),
              ),
              Expanded(
                child: _ModeTabButton(
                  icon: Icons.bolt_rounded,
                  label: 'ONLINE',
                  subtitle: 'YT • Spotify',
                  isSelected: !isOffline,
                  accent: scheme.primary,
                  onTap: () => onChanged(PlaybackMode.online),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  const _ModeTabButton({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.isSelected,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final bool isSelected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                icon,
                key: ValueKey(isSelected),
                size: 18,
                color: isSelected ? accent : CyberColors.textSecondary,
              ),
            ),
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.orbitron(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: isSelected
                        ? CyberColors.textPrimary
                        : CyberColors.textSecondary,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 10,
                    color: isSelected
                        ? accent.withValues(alpha: 0.9)
                        : CyberColors.textSecondary.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class AnimatedEqualizer extends StatefulWidget {
  const AnimatedEqualizer({
    super.key,
    required this.isPlaying,
    this.color = CyberColors.neonCyan,
    this.size = 22,
  });

  final bool isPlaying;
  final Color color;
  final double size;

  @override
  State<AnimatedEqualizer> createState() => _AnimatedEqualizerState();
}

class _AnimatedEqualizerState extends State<AnimatedEqualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.isPlaying) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedEqualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isPlaying && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(4, (index) {
              final phase = (_controller.value * 2 * math.pi) + (index * 1.1);
              final factor = widget.isPlaying
                  ? 0.25 + (0.75 * ((math.sin(phase) + 1) / 2))
                  : 0.22;
              return Container(
                width: widget.size / 6.5,
                height: widget.size * factor,
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: [
                    BoxShadow(
                      color: widget.color.withValues(alpha: 0.5),
                      blurRadius: 6,
                    ),
                  ],
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

class CyberArtwork extends StatelessWidget {
  const CyberArtwork({
    super.key,
    required this.track,
    required this.size,
    this.borderRadius = 14,
    this.showGlow = false,
  });

  final Track track;
  final double size;
  final double borderRadius;
  final bool showGlow;

  Color _resolveAccent(ColorScheme scheme) {
    switch (track.source) {
      case TrackSource.local:
        return scheme.tertiary;
      case TrackSource.youtube:
        return scheme.primary;
      case TrackSource.spotify:
        return CyberColors.spotifyGreen;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accentColor = _resolveAccent(scheme);
    final hasMemoryArt =
        track.artworkBytes != null && track.artworkBytes!.isNotEmpty;
    final hasLocalArt =
        !kIsWeb && track.artworkPath != null && track.artworkPath!.isNotEmpty;
    final hasUrl = track.artworkUrl != null && track.artworkUrl!.isNotEmpty;

    Widget imageContent;
    if (hasMemoryArt) {
      imageContent = Image.memory(
        track.artworkBytes!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildFallbackArtwork(scheme, accentColor),
      );
    } else if (hasLocalArt && File(track.artworkPath!).existsSync()) {
      imageContent = Image.file(
        File(track.artworkPath!),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildFallbackArtwork(scheme, accentColor),
      );
    } else if (hasUrl) {
      imageContent = Image.network(
        track.artworkUrl!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildFallbackArtwork(scheme, accentColor),
      );
    } else {
      imageContent = _buildFallbackArtwork(scheme, accentColor);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: accentColor.withValues(alpha: showGlow ? 0.75 : 0.35),
          width: showGlow ? 1.5 : 1,
        ),
        boxShadow: showGlow
            ? [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.32),
                  blurRadius: 28,
                  spreadRadius: -2,
                ),
                BoxShadow(
                  color: scheme.secondary.withValues(alpha: 0.2),
                  blurRadius: 36,
                  offset: const Offset(0, 12),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 1),
        child: imageContent,
      ),
    );
  }

  Widget _buildFallbackArtwork(ColorScheme scheme, Color accentColor) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accentColor.withValues(alpha: 0.45),
            scheme.surfaceContainerHigh,
            scheme.secondary.withValues(alpha: 0.35),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          track.isOffline
              ? Icons.headphones_rounded
              : Icons.graphic_eq_rounded,
          size: size * 0.42,
          color: CyberColors.textPrimary.withValues(alpha: 0.9),
        ),
      ),
    );
  }
}

class CyberSpectrumVisualizer extends StatefulWidget {
  const CyberSpectrumVisualizer({
    super.key,
    required this.isPlaying,
    required this.primaryColor,
    this.secondaryColor = CyberColors.neonMagenta,
    this.barCount = 26,
    this.height = 42,
  });

  final bool isPlaying;
  final Color primaryColor;
  final Color secondaryColor;
  final int barCount;
  final double height;

  @override
  State<CyberSpectrumVisualizer> createState() =>
      _CyberSpectrumVisualizerState();
}

class _CyberSpectrumVisualizerState extends State<CyberSpectrumVisualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.isPlaying) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant CyberSpectrumVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isPlaying && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value * 2 * math.pi;
          final center = (widget.barCount - 1) / 2;

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(widget.barCount, (index) {
              final distFromCenter = (index - center).abs() / center;
              final envelope = 1.0 - (distFromCenter * 0.58);

              // Combinação harmônica leve (simula graves no centro e agudos nas pontas)
              final wave1 = math.sin(t * 2 + index * 0.55);
              final wave2 = math.cos(t * 3 - index * 0.9);
              final beatPulse = (math.sin(t * 4) + 1) * 0.5;
              final combined =
                  ((wave1 * 0.45 + wave2 * 0.35 + beatPulse * 0.4) + 1.0) / 2.2;

              final barFactor = widget.isPlaying
                  ? (0.14 + (combined.clamp(0.0, 1.0) * 0.86 * envelope))
                  : (0.12 + 0.08 * envelope);

              final barColor = Color.lerp(
                widget.primaryColor,
                widget.secondaryColor,
                index / (widget.barCount - 1),
              )!;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 90),
                width: 4,
                height: widget.height * barFactor,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: barColor,
                  boxShadow: widget.isPlaying
                      ? [
                          BoxShadow(
                            color: barColor.withValues(alpha: 0.55),
                            blurRadius: 8,
                          ),
                        ]
                      : null,
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

class VinylDiscPlayerWidget extends StatefulWidget {
  const VinylDiscPlayerWidget({
    super.key,
    required this.track,
    required this.isPlaying,
    required this.size,
    required this.primaryColor,
    required this.secondaryColor,
  });

  final Track track;
  final bool isPlaying;
  final double size;
  final Color primaryColor;
  final Color secondaryColor;

  @override
  State<VinylDiscPlayerWidget> createState() => _VinylDiscPlayerWidgetState();
}

class _VinylDiscPlayerWidgetState extends State<VinylDiscPlayerWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
    if (widget.isPlaying) {
      _spinController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant VinylDiscPlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_spinController.isAnimating) {
      _spinController.repeat();
    } else if (!widget.isPlaying && _spinController.isAnimating) {
      _spinController.stop();
    }
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _spinController,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              const Color(0xFF1A1E30),
              const Color(0xFF0A0C16),
              const Color(0xFF151929),
              const Color(0xFF07080F),
            ],
            stops: const [0.0, 0.55, 0.78, 1.0],
          ),
          border: Border.all(
            color: widget.primaryColor.withValues(alpha: 0.75),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: widget.primaryColor.withValues(alpha: 0.35),
              blurRadius: 30,
              spreadRadius: -2,
            ),
            BoxShadow(
              color: widget.secondaryColor.withValues(alpha: 0.25),
              blurRadius: 38,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Sulcos sutis do disco de vinil
            for (final factor in [0.88, 0.78, 0.68])
              Container(
                width: widget.size * factor,
                height: widget.size * factor,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                    width: 1,
                  ),
                ),
              ),
            // Capa do álbum no centro do disco
            ClipOval(
              child: CyberArtwork(
                track: widget.track,
                size: widget.size * 0.54,
                borderRadius: widget.size * 0.27,
              ),
            ),
            // Pino central futurista
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: CyberColors.bgDeep,
                border: Border.all(
                  color: widget.primaryColor,
                  width: 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PulseOrbPlayerWidget extends StatefulWidget {
  const PulseOrbPlayerWidget({
    super.key,
    required this.track,
    required this.isPlaying,
    required this.size,
    required this.primaryColor,
    required this.secondaryColor,
  });

  final Track track;
  final bool isPlaying;
  final double size;
  final Color primaryColor;
  final Color secondaryColor;

  @override
  State<PulseOrbPlayerWidget> createState() => _PulseOrbPlayerWidgetState();
}

class _PulseOrbPlayerWidgetState extends State<PulseOrbPlayerWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    if (widget.isPlaying) {
      _pulseController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant PulseOrbPlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_pulseController.isAnimating) {
      _pulseController.repeat();
    } else if (!widget.isPlaying && _pulseController.isAnimating) {
      _pulseController.stop();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final coreSize = widget.size * 0.68;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          final v1 = _pulseController.value;
          final v2 = (_pulseController.value + 0.33) % 1.0;
          final v3 = (_pulseController.value + 0.66) % 1.0;
          final breathe = widget.isPlaying
              ? 1.0 + (math.sin(v1 * 2 * math.pi) * 0.04)
              : 0.96;

          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              // Aura fixa para identificar o estilo Orbe mesmo pausado
              Container(
                width: coreSize + 18,
                height: coreSize + 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: widget.primaryColor.withValues(alpha: 0.45),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: widget.primaryColor.withValues(alpha: 0.28),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
              if (widget.isPlaying) ...[
                _buildRing(v1, coreSize, widget.primaryColor),
                _buildRing(v2, coreSize, widget.secondaryColor),
                _buildRing(v3, coreSize, widget.primaryColor),
              ],
              Transform.scale(
                scale: breathe,
                child: child!,
              ),
            ],
          );
        },
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: widget.primaryColor.withValues(alpha: 0.9),
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.primaryColor.withValues(alpha: 0.45),
                blurRadius: 26,
              ),
              BoxShadow(
                color: widget.secondaryColor.withValues(alpha: 0.3),
                blurRadius: 34,
              ),
            ],
          ),
          child: ClipOval(
            child: CyberArtwork(
              track: widget.track,
              size: coreSize,
              borderRadius: coreSize,
              showGlow: true,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRing(double progress, double coreSize, Color color) {
    final maxExpand = (widget.size - coreSize) + 18;
    final ringSize = coreSize + (progress * maxExpand);
    final opacity = (1.0 - progress).clamp(0.0, 1.0) * 0.85;
    return Container(
      width: ringSize,
      height: ringSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: color.withValues(alpha: opacity),
          width: 3.0,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: opacity * 0.55),
            blurRadius: 14,
          ),
        ],
      ),
    );
  }
}

class SourceBadge extends StatelessWidget {
  const SourceBadge({super.key, required this.source});

  final TrackSource source;

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = switch (source) {
      TrackSource.local => (
          'OFFLINE',
          CyberColors.neonGreen,
          Icons.sd_storage_rounded,
        ),
      TrackSource.youtube => (
          'YOUTUBE',
          CyberColors.neonCyan,
          Icons.play_circle_outline_rounded,
        ),
      TrackSource.spotify => (
          'SPOTIFY',
          CyberColors.spotifyGreen,
          Icons.podcasts_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.orbitron(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
