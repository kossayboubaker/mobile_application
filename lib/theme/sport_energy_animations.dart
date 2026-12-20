import 'dart:math' as math;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'sport_energy_colors.dart';

/// Centralized animation timing & motion tokens for Sport Energy.
abstract final class SportEnergyDurations {
  static const Duration micro = Duration(milliseconds: 140);
  static const Duration fast = Duration(milliseconds: 240);
  static const Duration medium = Duration(milliseconds: 360);
  static const Duration cinematic = Duration(milliseconds: 650);
  static const Duration scannerSweep = Duration(milliseconds: 1800);
}

abstract final class SportEnergyCurves {
  static const Curve athleticOut = Curves.easeOutCubic;
  static const Curve crisp = Curves.easeOutQuart;
  static const Curve smooth = Curves.easeInOutCubic;
}

/// Checks OS/accessibility reduce-motion preference.
abstract final class SportEnergyMotion {
  static bool reduceMotion(BuildContext context) {
    return MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  }
}

/// Cinematic fade + subtle depth-scale page transition.
class SportPageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  SportPageRoute({required this.page, super.settings})
      : super(
          transitionDuration: SportEnergyDurations.medium,
          reverseTransitionDuration: SportEnergyDurations.fast,
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            if (SportEnergyMotion.reduceMotion(context)) {
              return child;
            }
            final curved = CurvedAnimation(
              parent: animation,
              curve: SportEnergyCurves.athleticOut,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.03, 0),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
}

/// Staggered entrance animation helper for KPI rows, cards, and lists.
/// Respects reduce-motion accessibility and settles cleanly in widget tests.
class StaggeredEntrance extends StatelessWidget {
  final Widget child;
  final int index;
  final Duration stepDelay;
  final double slideOffset;

  const StaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.stepDelay = const Duration(milliseconds: 45),
    this.slideOffset = 0.04,
  });

  @override
  Widget build(BuildContext context) {
    if (SportEnergyMotion.reduceMotion(context)) {
      return child;
    }
    final delay = Duration(
      milliseconds: math.min(index * stepDelay.inMilliseconds, 320),
    );
    return child
        .animate(delay: delay)
        .fadeIn(
          duration: SportEnergyDurations.fast,
          curve: SportEnergyCurves.athleticOut,
        )
        .slideY(
          begin: slideOffset,
          end: 0,
          duration: SportEnergyDurations.medium,
          curve: SportEnergyCurves.athleticOut,
        );
  }
}

/// Low-overhead ambient floating particles layer for 3D anatomy and posters.
/// Automatically renders nothing when reduce-motion is enabled.
class AmbientParticlesOverlay extends StatefulWidget {
  final int count;
  final Color color;
  final bool enabled;

  const AmbientParticlesOverlay({
    super.key,
    this.count = 14,
    this.color = SportEnergyColors.lime,
    this.enabled = true,
  });

  @override
  State<AmbientParticlesOverlay> createState() =>
      _AmbientParticlesOverlayState();
}

class _AmbientParticlesOverlayState extends State<AmbientParticlesOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    );
    if (widget.enabled) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AmbientParticlesOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.enabled && _controller.isAnimating) {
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
    if (!widget.enabled || SportEnergyMotion.reduceMotion(context)) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _ParticlesPainter(
              progress: _controller.value,
              count: widget.count,
              color: widget.color,
            ),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _ParticlesPainter extends CustomPainter {
  final double progress;
  final int count;
  final Color color;

  _ParticlesPainter({
    required this.progress,
    required this.count,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final paint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < count; i++) {
      final seed = (i + 1) * 0.61803398875;
      final xFrac = (seed * 7.3) % 1.0;
      final baseY = (seed * 13.7) % 1.0;
      final yFrac = (baseY - progress * (0.4 + (i % 3) * 0.2)) % 1.0;
      final radius = 1.2 + (i % 3) * 0.7;
      final alpha = 0.12 + 0.22 * math.sin((progress + seed) * math.pi * 2).abs();

      paint.color = color.withValues(alpha: alpha);
      canvas.drawCircle(
        Offset(xFrac * size.width, yFrac * size.height),
        radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlesPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Full-screen animated 3D perspective cyber-athletic background with:
/// - Moving 3D perspective floor grid
/// - Drifting emerald & electric-lime volumetric light orbs
/// - Ambient floating 3D energy particles
class SportAnimated3DBackground extends StatefulWidget {
  final Widget child;
  final double intensity; // 0.3 .. 1.0
  final bool enabled;

  const SportAnimated3DBackground({
    super.key,
    required this.child,
    this.intensity = 1.0,
    this.enabled = true,
  });

  @override
  State<SportAnimated3DBackground> createState() =>
      _SportAnimated3DBackgroundState();
}

class _SportAnimated3DBackgroundState extends State<SportAnimated3DBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
    if (widget.enabled) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant SportAnimated3DBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.enabled && _controller.isAnimating) {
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
    final reduce = !widget.enabled || SportEnergyMotion.reduceMotion(context);
    if (reduce) {
      return Container(
        color: SportEnergyColors.background,
        child: widget.child,
      );
    }

    return Stack(
      children: [
        const Positioned.fill(
          child: ColoredBox(color: SportEnergyColors.background),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _Animated3DBgPainter(
                      t: _controller.value,
                      intensity: widget.intensity,
                    ),
                    size: Size.infinite,
                  );
                },
              ),
            ),
          ),
        ),
        Positioned.fill(child: widget.child),
      ],
    );
  }
}

class _Animated3DBgPainter extends CustomPainter {
  final double t;
  final double intensity;

  _Animated3DBgPainter({required this.t, required this.intensity});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // 1. Drifting Volumetric Orbs (Lime + Emerald)
    final angle = t * 2 * math.pi;
    final orb1Center = Offset(
      size.width * (0.78 + 0.08 * math.cos(angle)),
      size.height * (0.20 + 0.06 * math.sin(angle)),
    );
    final orb2Center = Offset(
      size.width * (0.18 + 0.07 * math.sin(angle)),
      size.height * (0.72 + 0.06 * math.cos(angle)),
    );

    canvas.drawCircle(
      orb1Center,
      size.shortestSide * 0.42,
      Paint()
        ..shader = RadialGradient(
          colors: [
            SportEnergyColors.lime.withValues(alpha: 0.14 * intensity),
            SportEnergyColors.lime.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(center: orb1Center, radius: size.shortestSide * 0.42),
        ),
    );

    canvas.drawCircle(
      orb2Center,
      size.shortestSide * 0.46,
      Paint()
        ..shader = RadialGradient(
          colors: [
            SportEnergyColors.emerald.withValues(alpha: 0.16 * intensity),
            SportEnergyColors.emerald.withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(center: orb2Center, radius: size.shortestSide * 0.46),
        ),
    );

    // 2. Perspective 3D Athletic Horizon Grid
    final horizonY = size.height * 0.56;
    final vanishX = size.width * 0.5;
    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Perspective radial depth lines
    const int rays = 12;
    for (int i = -rays ~/ 2; i <= rays ~/ 2; i++) {
      final bottomX = vanishX + (i * size.width * 0.16);
      gridPaint.color = SportEnergyColors.lime.withValues(alpha: 0.07 * intensity);
      canvas.drawLine(
        Offset(vanishX, horizonY),
        Offset(bottomX, size.height),
        gridPaint,
      );
    }

    // Moving horizontal depth rings scrolling toward the viewer
    const int rows = 7;
    for (int r = 0; r < rows; r++) {
      final phase = (r / rows + t) % 1.0;
      final depth = phase * phase; // exponential perspective spacing
      final y = horizonY + depth * (size.height - horizonY);
      gridPaint.color = SportEnergyColors.emerald.withValues(
        alpha: (0.04 + 0.10 * depth) * intensity,
      );
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // 3. Floating 3D Energy Particles
    final pPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 18; i++) {
      final seed = (i + 1) * 0.61803398875;
      final x = ((seed * 9.1) % 1.0) * size.width;
      final y = (((seed * 15.3) - t * (0.35 + (i % 3) * 0.15)) % 1.0) *
          size.height;
      final r = 1.3 + (i % 3) * 0.6;
      final a = (0.14 + 0.24 * math.sin((t + seed) * math.pi * 2).abs()) *
          intensity;
      pPaint.color = (i % 2 == 0
              ? SportEnergyColors.lime
              : SportEnergyColors.emerald)
          .withValues(alpha: a);
      canvas.drawCircle(Offset(x, y), r, pPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _Animated3DBgPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.intensity != intensity;
}
