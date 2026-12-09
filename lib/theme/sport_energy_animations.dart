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
