import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../routes/app_routes.dart';
import '../../theme/sport_energy_animations.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';

/// Interactive 3D holographic fitness equipment & energy core showcase stage.
/// Renders a rotating 3D metallic dumbbell + orbital energy rings with touch orbit,
/// volumetric lime spotlight sweep, and floating 3D particles at 60 FPS.
class Sport3DShowcaseStage extends StatefulWidget {
  final String title;
  final String subtitle;
  final String badge;
  final String actionLabel;
  final VoidCallback? onActionTap;
  final double height;
  final bool animateParticles;

  const Sport3DShowcaseStage({
    super.key,
    this.title = 'STUDIO 3D IMMERSIF',
    this.subtitle = 'Faites pivoter l’objet 3D · Touchez pour explorer',
    this.badge = 'EXPÉRIENCE 3D',
    this.actionLabel = 'Anatomie 3D',
    this.onActionTap,
    this.height = 196,
    this.animateParticles = true,
  });

  @override
  State<Sport3DShowcaseStage> createState() => _Sport3DShowcaseStageState();
}

class _Sport3DShowcaseStageState extends State<Sport3DShowcaseStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;
  double _manualYaw = 0.0;
  double _manualPitch = 0.24;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant Sport3DShowcaseStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAnimation();
  }

  void _syncAnimation() {
    final shouldAnimate =
        widget.animateParticles && !SportEnergyMotion.reduceMotion(context);
    if (shouldAnimate && !_spinController.isAnimating) {
      _spinController.repeat();
    } else if (!shouldAnimate && _spinController.isAnimating) {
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
    final reduce = SportEnergyMotion.reduceMotion(context);
    final activeParticles = widget.animateParticles && !reduce;

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF152116), Color(0xFF0C120D), Color(0xFF090B0A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: SportEnergyRadius.xlAll,
        border: Border.all(
          color: SportEnergyColors.lime.withValues(alpha: 0.36),
          width: 1.2,
        ),
        boxShadow: SportEnergyShadows.limeGlow(0.18),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (activeParticles)
            const Positioned.fill(
              child: AmbientParticlesOverlay(
                count: 14,
                color: SportEnergyColors.lime,
              ),
            ),
          Positioned.fill(
            child: GestureDetector(
              onPanStart: (_) => _dragging = true,
              onPanUpdate: (details) {
                setState(() {
                  _manualYaw += details.delta.dx * 0.02;
                  _manualPitch =
                      (_manualPitch + details.delta.dy * 0.012).clamp(-0.6, 0.7);
                });
              },
              onPanEnd: (_) => _dragging = false,
              onPanCancel: () => _dragging = false,
              child: AnimatedBuilder(
                animation: _spinController,
                builder: (context, _) {
                  final autoYaw = (activeParticles && !_dragging)
                      ? _spinController.value * 2 * math.pi
                      : 0.0;
                  return CustomPaint(
                    painter: _HologramDumbbellPainter(
                      yaw: _manualYaw + autoYaw,
                      pitch: _manualPitch,
                      phase: activeParticles ? _spinController.value : 0,
                    ),
                    size: Size.infinite,
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: SportEnergyColors.lime.withValues(alpha: 0.16),
                    borderRadius: SportEnergyRadius.pillAll,
                    border: Border.all(
                      color: SportEnergyColors.lime.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    widget.badge,
                    style: SportEnergyTextStyles.overline.copyWith(fontSize: 9.5),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: SportEnergyTextStyles.headline.copyWith(
                          fontSize: 19,
                          height: 1.1,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.subtitle,
                        style: SportEnergyTextStyles.caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: widget.onActionTap ??
                      () => Navigator.pushNamed(context, AppRoutes.muscleMap),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.actionLabel,
                        style: SportEnergyTextStyles.label.copyWith(
                          color: SportEnergyColors.lime,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 15,
                        color: SportEnergyColors.lime,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HologramDumbbellPainter extends CustomPainter {
  final double yaw;
  final double pitch;
  final double phase;

  _HologramDumbbellPainter({
    required this.yaw,
    required this.pitch,
    required this.phase,
  });

  Offset _proj(double x, double y, double z, Offset center, double scaleBase) {
    final cy = math.cos(yaw);
    final sy = math.sin(yaw);
    final cp = math.cos(pitch);
    final sp = math.sin(pitch);

    final rx = x * cy - z * sy;
    final rz = x * sy + z * cy;
    final ry = y * cp - rz * sp;
    final fz = y * sp + rz * cp;

    const cam = 4.2;
    final persp = cam / (cam - fz).clamp(1.4, 6.0);
    return Offset(
      center.dx + rx * scaleBase * persp,
      center.dy + ry * scaleBase * persp,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final center = Offset(size.width * 0.77, size.height * 0.52);
    final scaleBase = math.min(size.width, size.height) * 0.34;

    final glowRect = Rect.fromCircle(center: center, radius: scaleBase * 1.55);
    canvas.drawCircle(
      center,
      scaleBase * 1.55,
      Paint()
        ..shader = RadialGradient(
          colors: [
            SportEnergyColors.lime.withValues(alpha: 0.17),
            SportEnergyColors.emerald.withValues(alpha: 0.07),
            SportEnergyColors.background.withValues(alpha: 0),
          ],
        ).createShader(glowRect),
    );

    // Orbital energy rings establish depth around the projected equipment.
    for (int i = 1; i <= 2; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx, center.dy + 34),
          width: 90.0 * i,
          height: 22.0 * i,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = SportEnergyColors.lime.withValues(alpha: 0.28 / i),
      );
    }
    final orbitAngle = phase * math.pi * 2;
    final orbitPoint = Offset(
      center.dx + math.cos(orbitAngle) * 83,
      center.dy + 34 + math.sin(orbitAngle) * 17,
    );
    canvas.drawCircle(
      orbitPoint,
      3.2,
      Paint()
        ..color = SportEnergyColors.lime
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawCircle(
      orbitPoint,
      1.8,
      Paint()..color = SportEnergyColors.textPrimary,
    );

    // 2. 3D Dumbbell Shaft
    final leftShaft = _proj(-0.68, 0, 0, center, scaleBase);
    final rightShaft = _proj(0.68, 0, 0, center, scaleBase);

    canvas.drawLine(
      leftShaft,
      rightShaft,
      Paint()
        ..color = SportEnergyColors.outline
        ..strokeWidth = 11
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      leftShaft,
      rightShaft,
      Paint()
        ..color = SportEnergyColors.surfaceElevated
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );

    // 3. 3D Metallic Weight Plates (4 discs on left & right)
    final discOffsets = [-0.66, -0.50, 0.50, 0.66];
    final discRadii = [0.34, 0.44, 0.44, 0.34];

    // Sort back-to-front by rotated Z so occlusion looks genuinely 3D
    final indices = [0, 1, 2, 3]..sort((a, b) {
        final za = discOffsets[a] * math.sin(yaw);
        final zb = discOffsets[b] * math.sin(yaw);
        return za.compareTo(zb);
      });

    final foreshortenX = math.sin(yaw).abs().clamp(0.24, 1.0);

    for (final idx in indices) {
      final ox = discOffsets[idx];
      final r = discRadii[idx] * scaleBase;
      final p = _proj(ox, 0, 0, center, scaleBase);
      final w = r * 1.4 * foreshortenX;
      final h = r * 1.55;
      final rect = Rect.fromCenter(center: p, width: w, height: h);

      // Subtle lime rim glow
      canvas.drawOval(
        rect,
        Paint()..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            SportEnergyColors.surfaceElevated,
            SportEnergyColors.background,
            SportEnergyColors.surfaceElevated,
          ],
        ).createShader(rect),
      );
      canvas.drawOval(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = idx == 1 || idx == 2
              ? SportEnergyColors.lime.withValues(alpha: 0.88)
              : SportEnergyColors.emerald.withValues(alpha: 0.78),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(p.dx - w * 0.16, p.dy - h * 0.18),
          width: w * 0.26,
          height: h * 0.2,
        ),
        Paint()
          ..color = SportEnergyColors.textPrimary.withValues(alpha: 0.20),
      );
      canvas.drawOval(
        Rect.fromCenter(center: p, width: w * 0.42, height: h * 0.42),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = SportEnergyColors.lime.withValues(alpha: 0.45),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HologramDumbbellPainter oldDelegate) =>
      oldDelegate.yaw != yaw || oldDelegate.pitch != pitch;
}
