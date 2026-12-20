import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_animations.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';

/// Fast, non-blocking cinematic 3D startup splash overlay.
class SportSplashOverlay extends StatefulWidget {
  final Widget child;
  final Duration duration;

  const SportSplashOverlay({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 950),
  });

  @override
  State<SportSplashOverlay> createState() => _SportSplashOverlayState();
}

class _SportSplashOverlayState extends State<SportSplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _dismissed = true);
        }
      });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed || SportEnergyMotion.reduceMotion(context)) {
      return widget.child;
    }

    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              final fadeOut = t > 0.72 ? (1.0 - (t - 0.72) / 0.28) : 1.0;
              return IgnorePointer(
                ignoring: t > 0.85,
                child: Opacity(
                  opacity: fadeOut.clamp(0.0, 1.0),
                  child: Container(
                    color: SportEnergyColors.background,
                    child: Center(
                      child: Transform.scale(
                        scale: 0.88 + (0.12 * Curves.easeOutCubic.transform(t)),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 92,
                              height: 92,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: SportEnergyColors.heroGradient,
                                border: Border.all(
                                  color: SportEnergyColors.lime,
                                  width: 2,
                                ),
                                boxShadow: SportEnergyShadows.limeGlow(0.38),
                              ),
                              child: const Icon(
                                Icons.bolt_rounded,
                                size: 48,
                                color: SportEnergyColors.lime,
                              ),
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'SPORT ENERGY',
                              style: TextStyle(
                                fontFamily: SportEnergyTextStyles.displayFont,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 3.0,
                                color: SportEnergyColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              '3D ATHLETIC INTELLIGENCE',
                              style: SportEnergyTextStyles.overline,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
