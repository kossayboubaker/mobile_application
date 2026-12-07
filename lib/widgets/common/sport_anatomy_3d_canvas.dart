import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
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

/// Interactive 3D-projected anatomical muscle viewer.
/// Supports 360° drag rotation, Face/Dos camera presets, and direct tap selection on 3D muscle zones.
class SportAnatomy3DCanvas extends StatefulWidget {
  final String? selectedMuscle;
  final ValueChanged<String> onMuscleSelected;
  final double height;

  const SportAnatomy3DCanvas({
    super.key,
    required this.selectedMuscle,
    required this.onMuscleSelected,
    this.height = 350,
  });

  @override
  State<SportAnatomy3DCanvas> createState() => SportAnatomy3DCanvasState();
}

class SportAnatomy3DCanvasState extends State<SportAnatomy3DCanvas>
    with SingleTickerProviderStateMixin {
  double _yaw = 0.0; // 0 = front, pi = back
  double _pitch = 0.06;
  bool _autoRotate = false;
  late AnimationController _autoController;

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
          setState(() => _yaw = (_yaw + 0.015) % (2 * math.pi));
        }
      });
  }

  @override
  void dispose() {
    _autoController.dispose();
    super.dispose();
  }

  void resetCamera({bool backView = false}) {
    setState(() {
      _autoRotate = false;
      _autoController.stop();
      _yaw = backView ? math.pi : 0.0;
      _pitch = 0.06;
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

    // Rotate Y
    final rx = x * cosY - z * sinY;
    final rz = x * sinY + z * cosY;
    // Rotate X (pitch)
    final ry = y * cosP - rz * sinP;
    final finalZ = y * sinP + rz * cosP;

    const double cameraDist = 3.2;
    final scale = cameraDist / (cameraDist - finalZ).clamp(1.2, 5.0);
    final halfW = size.width * 0.42;
    final halfH = size.height * 0.40;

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
      final hitRadius = math.max(node.rx, node.ry) * size.height * 0.45 + 14;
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
    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        gradient: SportEnergyColors.heroGradient,
        borderRadius: SportEnergyRadius.xlAll,
        border: Border.all(
          color: SportEnergyColors.lime.withValues(alpha: 0.28),
        ),
        boxShadow: SportEnergyShadows.elevated,
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, widget.height);
          return Stack(
            children: [
              GestureDetector(
                onPanUpdate: (details) {
                  setState(() {
                    _autoRotate = false;
                    _autoController.stop();
                    _yaw = (_yaw + details.delta.dx * 0.015) % (2 * math.pi);
                    _pitch = (_pitch + details.delta.dy * 0.008).clamp(-0.35, 0.35);
                  });
                },
                onTapUp: (details) => _handleTap(details.localPosition, size),
                child: CustomPaint(
                  size: size,
                  painter: _Anatomy3DPainter(
                    yaw: _yaw,
                    pitch: _pitch,
                    selectedMuscle: widget.selectedMuscle,
                    project: (x, y, z) => _project(x, y, z, size),
                    nodes: _nodes,
                  ),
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
                    isBackView ? 'VUE POSTÉRIEURE (DOS)' : 'VUE ANTÉRIEURE (FACE)',
                    style: SportEnergyTextStyles.overline.copyWith(fontSize: 9.5),
                  ),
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
  final String? selectedMuscle;
  final Offset Function(double x, double y, double z) project;
  final List<_MuscleNode> nodes;

  _Anatomy3DPainter({
    required this.yaw,
    required this.pitch,
    required this.selectedMuscle,
    required this.project,
    required this.nodes,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final backView = math.cos(yaw) < 0;

    // 1. Concentric 3D floor pedestal rings under feet
    final floorCenter = project(0, 0.92, 0);
    for (int i = 1; i <= 3; i++) {
      final rx = size.width * (0.14 * i);
      final ry = rx * 0.24;
      canvas.drawOval(
        Rect.fromCenter(center: floorCenter, width: rx * 2, height: ry * 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = SportEnergyColors.lime.withValues(alpha: 0.24 / i),
      );
    }

    // 2. 3D Skeleton / Silhouette wireframe base
    final limbPaint = Paint()
      ..color = SportEnergyColors.surfaceElevated
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 18;
    final rimPaint = Paint()
      ..color = SportEnergyColors.outline
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 20;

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
      canvas.drawLine(p1, p2, rimPaint..strokeWidth = width + 2);
      canvas.drawLine(p1, p2, limbPaint..strokeWidth = width);
    }

    // Head
    final head = project(0, -0.74, 0);
    canvas.drawCircle(
      head,
      20,
      Paint()..color = SportEnergyColors.surfaceElevated,
    );
    canvas.drawCircle(
      head,
      20,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = SportEnergyColors.lime.withValues(alpha: 0.35),
    );

    // Neck & Spine & Pelvis
    drawBone(0, -0.60, 0, 0, 0.10, 0, 42);
    drawBone(-0.28, -0.45, 0, 0.28, -0.45, 0, 26);
    drawBone(-0.18, 0.08, 0, 0.18, 0.08, 0, 24);

    // Arms
    drawBone(-0.34, -0.45, 0, -0.44, -0.14, 0.02, 16);
    drawBone(-0.44, -0.14, 0.02, -0.49, 0.14, 0.05, 13);
    drawBone(0.34, -0.45, 0, 0.44, -0.14, 0.02, 16);
    drawBone(0.44, -0.14, 0.02, 0.49, 0.14, 0.05, 13);

    // Legs
    drawBone(-0.16, 0.12, 0, -0.17, 0.50, 0.02, 22);
    drawBone(-0.17, 0.50, 0.02, -0.17, 0.86, 0, 16);
    drawBone(0.16, 0.12, 0, 0.17, 0.50, 0.02, 22);
    drawBone(0.17, 0.50, 0.02, 0.17, 0.86, 0, 16);

    // 3. Muscle Capsules with 3D perspective width & selection glow
    final foreshorten = math.cos(yaw).abs().clamp(0.35, 1.0);
    for (final node in nodes) {
      if (node.isPosterior != backView) continue;
      final center = project(node.x, node.y, node.z,);
      final w = node.rx * size.width * 0.72 * foreshorten;
      final h = node.ry * size.height * 0.74;
      final isSelected = selectedMuscle == node.name;

      final rect = Rect.fromCenter(center: center, width: w, height: h);
      final rrect = RRect.fromRectAndRadius(rect, Radius.circular(w * 0.45));

      if (isSelected) {
        canvas.drawRRect(
          rrect.inflate(4),
          Paint()
            ..color = SportEnergyColors.lime.withValues(alpha: 0.28)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        );
      }

      canvas.drawRRect(
        rrect,
        Paint()
          ..color = isSelected
              ? SportEnergyColors.lime.withValues(alpha: 0.88)
              : SportEnergyColors.emerald.withValues(alpha: 0.34),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = isSelected ? 2.0 : 1.1
          ..color = isSelected
              ? SportEnergyColors.lime
              : SportEnergyColors.emerald.withValues(alpha: 0.7),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _Anatomy3DPainter oldDelegate) {
    return oldDelegate.yaw != yaw ||
        oldDelegate.pitch != pitch ||
        oldDelegate.selectedMuscle != selectedMuscle;
  }
}
