import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_animations.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';

/// Represents a 3D muscle zone anchored in normalized anatomical space.
class _MuscleNode {
  final String name;
  final double x; // -1.0 .. 1.0 (left .. right)
  final double y; // -1.0 .. 1.0 (head .. feet)
  final double z; // depth offset (+ front, - back)
  final double rx;
  final double ry;
  final bool isPosterior;

  const _MuscleNode({
    required this.name,
    required this.x,
    required this.y,
    required this.z,
    required this.rx,
    required this.ry,
    this.isPosterior = false,
  });
}

/// Interactive 3D-projected anatomical muscle viewer with cinematic intro scan,
/// 360° rotation, pinch/button zoom, Face/Dos camera presets, and real tap selection.
class SportAnatomy3DCanvas extends StatefulWidget {
  final String? selectedMuscle;
  final ValueChanged<String> onMuscleSelected;
  final double height;
  final bool enableAmbientParticles;

  const SportAnatomy3DCanvas({
    super.key,
    required this.selectedMuscle,
    required this.onMuscleSelected,
    this.height = 370,
    this.enableAmbientParticles = false,
  });

  @override
  State<SportAnatomy3DCanvas> createState() => SportAnatomy3DCanvasState();
}

class SportAnatomy3DCanvasState extends State<SportAnatomy3DCanvas>
    with TickerProviderStateMixin {
  double _yaw = 0.0; // 0 = front, pi = back
  double _pitch = 0.06;
  double _zoom = 1.0;
  double _baseZoom = 1.0;
  bool _autoRotate = false;

  late final AnimationController _autoController;
  late final AnimationController _introController;

  static const List<_MuscleNode> _nodes = [
    // Anterior (Front)
    _MuscleNode(name: 'Épaules', x: -0.34, y: -0.44, z: 0.05, rx: 0.13, ry: 0.11),
    _MuscleNode(name: 'Épaules', x: 0.34, y: -0.44, z: 0.05, rx: 0.13, ry: 0.11),
    _MuscleNode(name: 'Pectoraux', x: -0.15, y: -0.36, z: 0.14, rx: 0.14, ry: 0.10),
    _MuscleNode(name: 'Pectoraux', x: 0.15, y: -0.36, z: 0.14, rx: 0.14, ry: 0.10),
    _MuscleNode(name: 'Biceps', x: -0.42, y: -0.22, z: 0.07, rx: 0.09, ry: 0.14),
    _MuscleNode(name: 'Biceps', x: 0.42, y: -0.22, z: 0.07, rx: 0.09, ry: 0.14),
    _MuscleNode(name: 'Abdominaux', x: 0.0, y: -0.09, z: 0.14, rx: 0.15, ry: 0.21),
    _MuscleNode(name: 'Quadriceps', x: -0.17, y: 0.36, z: 0.12, rx: 0.12, ry: 0.22),
    _MuscleNode(name: 'Quadriceps', x: 0.17, y: 0.36, z: 0.12, rx: 0.12, ry: 0.22),
    // Posterior (Back)
    _MuscleNode(name: 'Dorsaux', x: 0.0, y: -0.29, z: -0.14, rx: 0.25, ry: 0.19, isPosterior: true),
    _MuscleNode(name: 'Triceps', x: -0.42, y: -0.22, z: -0.08, rx: 0.09, ry: 0.14, isPosterior: true),
    _MuscleNode(name: 'Triceps', x: 0.42, y: -0.22, z: -0.08, rx: 0.09, ry: 0.14, isPosterior: true),
    _MuscleNode(name: 'Fessiers', x: 0.0, y: 0.10, z: -0.14, rx: 0.22, ry: 0.13, isPosterior: true),
    _MuscleNode(name: 'Ischio-jambiers', x: -0.17, y: 0.37, z: -0.12, rx: 0.11, ry: 0.19, isPosterior: true),
    _MuscleNode(name: 'Ischio-jambiers', x: 0.17, y: 0.37, z: -0.12, rx: 0.11, ry: 0.19, isPosterior: true),
    _MuscleNode(name: 'Mollets', x: -0.17, y: 0.72, z: -0.08, rx: 0.09, ry: 0.15, isPosterior: true),
    _MuscleNode(name: 'Mollets', x: 0.17, y: 0.72, z: -0.08, rx: 0.09, ry: 0.15, isPosterior: true),
  ];

  @override
  void initState() {
    super.initState();
    _autoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 16),
    )..addListener(() {
        if (_autoRotate && mounted) {
          setState(() => _yaw = (_yaw + 0.014) % (2 * math.pi));
        }
      });

    _introController = AnimationController(
      vsync: this,
      duration: SportEnergyDurations.scannerSweep,
    );
    _introController.forward();
  }

  @override
  void dispose() {
    _autoController.dispose();
    _introController.dispose();
    super.dispose();
  }

  void replayScan() {
    _introController.reset();
    _introController.forward();
  }

  void resetCamera({bool backView = false}) {
    setState(() {
      _autoRotate = false;
      _autoController.stop();
      _yaw = backView ? math.pi : 0.0;
      _pitch = 0.06;
      _zoom = 1.0;
    });
  }

  void adjustZoom(double delta) {
    setState(() {
      _zoom = (_zoom + delta).clamp(0.75, 1.85);
    });
  }

  void toggleAutoRotate() {
    setState(() {
      _autoRotate = !_autoRotate;
      if (_autoRotate) {
        _autoController.repeat();
      } else {
        _autoController.stop();
      }
    });
  }

  bool get isBackView => math.cos(_yaw) < 0;

  Offset _project(double x, double y, double z, Size size) {
    final cosY = math.cos(_yaw);
    final sinY = math.sin(_yaw);
    final cosP = math.cos(_pitch);
    final sinP = math.sin(_pitch);

    final rx = x * cosY - z * sinY;
    final rz = x * sinY + z * cosY;
    final ry = y * cosP - rz * sinP;
    final finalZ = y * sinP + rz * cosP;

    const double cameraDist = 3.2;
    final scale = (cameraDist / (cameraDist - finalZ).clamp(1.2, 5.0)) * _zoom;
    final halfW = size.width * 0.40;
    final halfH = size.height * 0.39;

    return Offset(
      size.width / 2 + rx * halfW * scale,
      size.height * 0.48 + ry * halfH * scale,
    );
  }

  void _handleTap(Offset tapPos, Size size) {
    final back = isBackView;
    String? hitMuscle;
    double bestDist = double.infinity;

    for (final node in _nodes) {
      if (node.isPosterior != back) continue;
      final center = _project(node.x, node.y, node.z, size);
      final hitRadius =
          (math.max(node.rx, node.ry) * size.height * 0.45 * _zoom) + 14;
      final dist = (tapPos - center).distance;
      if (dist <= hitRadius && dist < bestDist) {
        bestDist = dist;
        hitMuscle = node.name;
      }
    }

    if (hitMuscle != null) {
      widget.onMuscleSelected(hitMuscle);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = SportEnergyMotion.reduceMotion(context);

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        gradient: SportEnergyColors.heroGradient,
        borderRadius: SportEnergyRadius.xlAll,
        border: Border.all(
          color: SportEnergyColors.lime.withValues(alpha: 0.32),
        ),
        boxShadow: SportEnergyShadows.elevated,
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, widget.height);
          return Stack(
            children: [
              if (widget.enableAmbientParticles)
                const Positioned.fill(
                  child: AmbientParticlesOverlay(
                    count: 14,
                    color: SportEnergyColors.lime,
                  ),
                ),
              GestureDetector(
                onScaleStart: (_) {
                  _baseZoom = _zoom;
                },
                onScaleUpdate: (details) {
                  setState(() {
                    _autoRotate = false;
                    _autoController.stop();
                    if ((details.scale - 1.0).abs() > 0.02) {
                      _zoom = (_baseZoom * details.scale).clamp(0.75, 1.85);
                    } else {
                      _yaw = (_yaw + details.focalPointDelta.dx * 0.015) %
                          (2 * math.pi);
                      _pitch = (_pitch + details.focalPointDelta.dy * 0.008)
                          .clamp(-0.35, 0.35);
                    }
                  });
                },
                onTapUp: (details) => _handleTap(details.localPosition, size),
                child: AnimatedBuilder(
                  animation: _introController,
                  builder: (context, _) {
                    final introVal =
                        reduceMotion ? 1.0 : _introController.value;
                    return CustomPaint(
                      size: size,
                      painter: _Anatomy3DPainter(
                        yaw: _yaw,
                        pitch: _pitch,
                        zoom: _zoom,
                        introProgress: introVal,
                        selectedMuscle: widget.selectedMuscle,
                        project: (x, y, z) => _project(x, y, z, size),
                        nodes: _nodes,
                      ),
                    );
                  },
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: SportEnergyColors.surfaceGlass,
                    borderRadius: SportEnergyRadius.pillAll,
                    border: Border.all(color: SportEnergyColors.glassBorder),
                  ),
                  child: Text(
                    isBackView
                        ? 'VUE POSTÉRIEURE (DOS)'
                        : 'VUE ANTÉRIEURE (FACE)',
                    style: SportEnergyTextStyles.overline.copyWith(fontSize: 9.5),
                  ),
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Column(
                  children: [
                    _CircleIconControl(
                      icon: Icons.add_rounded,
                      tooltip: 'Zoom avant',
                      onTap: () => adjustZoom(0.18),
                    ),
                    const SizedBox(height: 6),
                    _CircleIconControl(
                      icon: Icons.remove_rounded,
                      tooltip: 'Zoom arrière',
                      onTap: () => adjustZoom(-0.18),
                    ),
                    const SizedBox(height: 6),
                    _CircleIconControl(
                      icon: Icons.radar_rounded,
                      tooltip: 'Relancer le scan 3D',
                      onTap: replayScan,
                    ),
                  ],
                ),
              ),
              Positioned(
                bottom: 12,
                left: 12,
                right: 12,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        _MiniCamButton(
                          label: 'Face',
                          active: !isBackView && !_autoRotate,
                          onTap: () => resetCamera(backView: false),
                        ),
                        const SizedBox(width: 6),
                        _MiniCamButton(
                          label: 'Dos',
                          active: isBackView && !_autoRotate,
                          onTap: () => resetCamera(backView: true),
                        ),
                      ],
                    ),
                    _MiniCamButton(
                      label: _autoRotate ? 'Pause 3D' : 'Rotation 360°',
                      active: _autoRotate,
                      onTap: toggleAutoRotate,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CircleIconControl extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _CircleIconControl({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: SportEnergyColors.surfaceGlass,
            shape: BoxShape.circle,
            border: Border.all(color: SportEnergyColors.glassBorder),
          ),
          child: Icon(icon, size: 17, color: SportEnergyColors.lime),
        ),
      ),
    );
  }
}

class _MiniCamButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _MiniCamButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? SportEnergyColors.lime
              : SportEnergyColors.surfaceGlass,
          borderRadius: SportEnergyRadius.pillAll,
          border: Border.all(
            color: active
                ? SportEnergyColors.lime
                : SportEnergyColors.glassBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: SportEnergyTextStyles.displayFont,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active
                ? SportEnergyColors.onLime
                : SportEnergyColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _Anatomy3DPainter extends CustomPainter {
  final double yaw;
  final double pitch;
  final double zoom;
  final double introProgress;
  final String? selectedMuscle;
  final Offset Function(double x, double y, double z) project;
  final List<_MuscleNode> nodes;

  _Anatomy3DPainter({
    required this.yaw,
    required this.pitch,
    required this.zoom,
    required this.introProgress,
    required this.selectedMuscle,
    required this.project,
    required this.nodes,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final backView = math.cos(yaw) < 0;
    final bodyOpacity = (introProgress * 1.4).clamp(0.15, 1.0);

    // 1. Concentric 3D floor pedestal rings under feet
    final floorCenter = project(0, 0.92, 0);
    for (int i = 1; i <= 3; i++) {
      final rx = size.width * (0.14 * i) * zoom;
      final ry = rx * 0.24;
      canvas.drawOval(
        Rect.fromCenter(center: floorCenter, width: rx * 2, height: ry * 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = SportEnergyColors.lime.withValues(alpha: (0.28 / i) * bodyOpacity),
      );
    }

    // 2. 3D Skeleton / Silhouette wireframe base
    final limbPaint = Paint()
      ..color = SportEnergyColors.surfaceElevated.withValues(alpha: bodyOpacity)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 18 * zoom;
    final rimPaint = Paint()
      ..color = SportEnergyColors.outline.withValues(alpha: bodyOpacity)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 20 * zoom;

    void drawBone(
      double x1,
      double y1,
      double z1,
      double x2,
      double y2,
      double z2,
      double width,
    ) {
      final p1 = project(x1, y1, z1);
      final p2 = project(x2, y2, z2);
      canvas.drawLine(p1, p2, rimPaint..strokeWidth = (width + 2) * zoom);
      canvas.drawLine(p1, p2, limbPaint..strokeWidth = width * zoom);
    }

    final head = project(0, -0.74, 0);
    canvas.drawCircle(
      head,
      20 * zoom,
      Paint()..color = SportEnergyColors.surfaceElevated.withValues(alpha: bodyOpacity),
    );
    canvas.drawCircle(
      head,
      20 * zoom,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = SportEnergyColors.lime.withValues(alpha: 0.35 * bodyOpacity),
    );

    drawBone(0, -0.60, 0, 0, 0.10, 0, 42);
    drawBone(-0.28, -0.45, 0, 0.28, -0.45, 0, 26);
    drawBone(-0.18, 0.08, 0, 0.18, 0.08, 0, 24);

    drawBone(-0.34, -0.45, 0, -0.44, -0.14, 0.02, 16);
    drawBone(-0.44, -0.14, 0.02, -0.49, 0.14, 0.05, 13);
    drawBone(0.34, -0.45, 0, 0.44, -0.14, 0.02, 16);
    drawBone(0.44, -0.14, 0.02, 0.49, 0.14, 0.05, 13);

    drawBone(-0.16, 0.12, 0, -0.17, 0.50, 0.02, 22);
    drawBone(-0.17, 0.50, 0.02, -0.17, 0.86, 0, 16);
    drawBone(0.16, 0.12, 0, 0.17, 0.50, 0.02, 22);
    drawBone(0.17, 0.50, 0.02, 0.17, 0.86, 0, 16);

    // 3. Muscle Capsules with 3D perspective width, intro scan reveal & selection glow
    final foreshorten = math.cos(yaw).abs().clamp(0.35, 1.0);
    final scanY = -0.85 + (introProgress * 1.80);

    for (final node in nodes) {
      if (node.isPosterior != backView) continue;
      final revealed = introProgress >= 0.99 || node.y <= scanY;
      if (!revealed) continue;

      final center = project(node.x, node.y, node.z);
      final w = node.rx * size.width * 0.72 * foreshorten * zoom;
      final h = node.ry * size.height * 0.74 * zoom;
      final isSelected = selectedMuscle == node.name;

      final rect = Rect.fromCenter(center: center, width: w, height: h);
      final rrect = RRect.fromRectAndRadius(rect, Radius.circular(w * 0.45));

      if (isSelected) {
        canvas.drawRRect(
          rrect.inflate(5),
          Paint()
            ..color = SportEnergyColors.lime.withValues(alpha: 0.30)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
        );
      }

      canvas.drawRRect(
        rrect,
        Paint()
          ..color = isSelected
              ? SportEnergyColors.lime.withValues(alpha: 0.90)
              : SportEnergyColors.emerald.withValues(alpha: 0.36 * bodyOpacity),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? 2.0 : 1.1
          ..color = isSelected
              ? SportEnergyColors.lime
              : SportEnergyColors.emerald.withValues(alpha: 0.75 * bodyOpacity),
      );
    }

    // 4. Cinematic green scanner beam during intro sweep
    if (introProgress > 0.02 && introProgress < 0.98) {
      final beamY = size.height * (0.08 + introProgress * 0.84);
      final beamRect = Rect.fromLTWH(0, beamY - 22, size.width, 44);
      canvas.drawRect(
        beamRect,
        Paint()
          ..shader = LinearGradient(
            colors: [
              SportEnergyColors.lime.withValues(alpha: 0.0),
              SportEnergyColors.lime.withValues(alpha: 0.24),
              SportEnergyColors.lime.withValues(alpha: 0.0),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ).createShader(beamRect),
      );
      canvas.drawLine(
        Offset(size.width * 0.14, beamY),
        Offset(size.width * 0.86, beamY),
        Paint()
          ..color = SportEnergyColors.lime.withValues(alpha: 0.85)
          ..strokeWidth = 1.6,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _Anatomy3DPainter oldDelegate) {
    return oldDelegate.yaw != yaw ||
        oldDelegate.pitch != pitch ||
        oldDelegate.zoom != zoom ||
        oldDelegate.introProgress != introProgress ||
        oldDelegate.selectedMuscle != selectedMuscle;
  }
}
