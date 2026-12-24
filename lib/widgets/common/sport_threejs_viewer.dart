import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';
import 'sport_anatomy_3d_canvas.dart';

/// Interactive Three.js WebGL 3D Anatomy & Particle Studio viewer.
/// Automatically falls back to [SportAnatomy3DCanvas] when WebViewPlatform
/// is unavailable (e.g. headless tests) or when WebGL/CDN cannot initialize.
class SportThreeJsViewer extends StatefulWidget {
  final String? selectedMuscle;
  final ValueChanged<String> onMuscleSelected;
  final double height;

  const SportThreeJsViewer({
    super.key,
    required this.selectedMuscle,
    required this.onMuscleSelected,
    this.height = 370,
  });

  @override
  State<SportThreeJsViewer> createState() => _SportThreeJsViewerState();
}

class _SportThreeJsViewerState extends State<SportThreeJsViewer> {
  WebViewController? _controller;
  bool _useFallback = false;
  bool _isReady = false;

  @override
  void initState() {
    super.initState();
    if (WebViewPlatform.instance == null) {
      _useFallback = true;
      return;
    }

    try {
      final ctrl = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(SportEnergyColors.background)
        ..addJavaScriptChannel(
          'SportThreeBridge',
          onMessageReceived: (message) {
            if (!mounted) return;
            final text = message.message.trim();
            if (text == 'THREE_READY') {
              setState(() => _isReady = true);
              if (widget.selectedMuscle != null) {
                _syncSelection(widget.selectedMuscle!);
              }
            } else if (text == 'THREE_UNAVAILABLE') {
              setState(() => _useFallback = true);
            } else if (text.isNotEmpty) {
              widget.onMuscleSelected(text);
            }
          },
        )
        ..setNavigationDelegate(
          NavigationDelegate(
            onWebResourceError: (_) {
              if (mounted) setState(() => _useFallback = true);
            },
          ),
        )
        ..loadHtmlString(_buildThreeJsHtml());
      _controller = ctrl;
    } catch (_) {
      _useFallback = true;
    }
  }

  @override
  void didUpdateWidget(covariant SportThreeJsViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isReady &&
        oldWidget.selectedMuscle != widget.selectedMuscle &&
        widget.selectedMuscle != null) {
      _syncSelection(widget.selectedMuscle!);
    }
  }

  void _syncSelection(String muscle) {
    final safe = muscle.replaceAll("'", "\\'");
    _controller?.runJavaScript("window.selectMuscleByName('$safe');");
  }

  @override
  Widget build(BuildContext context) {
    if (_useFallback || _controller == null) {
      return SportAnatomy3DCanvas(
        selectedMuscle: widget.selectedMuscle,
        onMuscleSelected: widget.onMuscleSelected,
        height: widget.height,
        enableAmbientParticles: true,
      );
    }

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: SportEnergyColors.background,
        borderRadius: SportEnergyRadius.xlAll,
        border: Border.all(
          color: SportEnergyColors.lime.withValues(alpha: 0.35),
        ),
        boxShadow: SportEnergyShadows.elevated,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          WebViewWidget(controller: _controller!),
          if (!_isReady)
            const Center(
              child: CircularProgressIndicator(color: SportEnergyColors.lime),
            ),
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: SportEnergyColors.surfaceGlass,
                borderRadius: SportEnergyRadius.pillAll,
                border: Border.all(color: SportEnergyColors.glassBorder),
              ),
              child: Text(
                'THREE.JS WEBGL 3D',
                style: SportEnergyTextStyles.overline.copyWith(fontSize: 9.5),
              ),
            ),
          ),
          Positioned(
            bottom: 10,
            right: 12,
            child: Row(
              children: [
                _ThreeCamPill(
                  label: 'Face',
                  onTap: () => _controller?.runJavaScript('window.setView(false);'),
                ),
                const SizedBox(width: 6),
                _ThreeCamPill(
                  label: 'Dos',
                  onTap: () => _controller?.runJavaScript('window.setView(true);'),
                ),
                const SizedBox(width: 6),
                _ThreeCamPill(
                  label: 'Reset',
                  onTap: () => _controller?.runJavaScript('window.resetView();'),
                ),
                const SizedBox(width: 6),
                _ThreeCamPill(
                  label: 'Démo 3D',
                  onTap: () => _controller?.runJavaScript('window.cycleDemo();'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _buildThreeJsHtml() {
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
  <style>
    html, body { margin: 0; padding: 0; overflow: hidden; background: #090B0A; width: 100%; height: 100%; touch-action: none; }
    canvas { display: block; width: 100%; height: 100%; }
  </style>
</head>
<body>
<script>
  function notify(msg) {
    if (window.SportThreeBridge) SportThreeBridge.postMessage(msg);
  }
</script>
<script src="https://unpkg.com/three@0.160.0/build/three.min.js" onerror="notify('THREE_UNAVAILABLE')"></script>
<script>
  if (typeof THREE === 'undefined') {
    notify('THREE_UNAVAILABLE');
  } else {
    try {
      const scene = new THREE.Scene();
      scene.background = new THREE.Color(0x090B0A);
      scene.fog = new THREE.FogExp2(0x090B0A, 0.08);

      const camera = new THREE.PerspectiveCamera(42, window.innerWidth / window.innerHeight, 0.1, 100);
      camera.position.set(0, 0.3, 4.8);

      const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: false });
      renderer.setSize(window.innerWidth, window.innerHeight);
      renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
      document.body.appendChild(renderer.domElement);

      // Cinematic Lighting
      scene.add(new THREE.AmbientLight(0xffffff, 0.45));
      const limeLight = new THREE.PointLight(0xB7FF35, 3.0, 12);
      limeLight.position.set(2.2, 2.0, 2.5);
      scene.add(limeLight);

      const emeraldRim = new THREE.PointLight(0x10B981, 2.4, 12);
      emeraldRim.position.set(-2.4, -0.5, -2.0);
      scene.add(emeraldRim);

      // Group for whole 3D body
      const bodyGroup = new THREE.Group();
      scene.add(bodyGroup);

      // Floor 3D energy rings
      for (let i = 1; i <= 3; i++) {
        const ringGeo = new THREE.RingGeometry(0.45 * i, 0.45 * i + 0.018, 48);
        const ringMat = new THREE.MeshBasicMaterial({ color: 0xB7FF35, side: THREE.DoubleSide, transparent: true, opacity: 0.25 / i });
        const ring = new THREE.Mesh(ringGeo, ringMat);
        ring.rotation.x = -Math.PI / 2;
        ring.position.y = -1.55;
        scene.add(ring);
      }

      // Base metallic skeleton
      const skelMat = new THREE.MeshStandardMaterial({ color: 0x202720, metalness: 0.55, roughness: 0.35 });
      const head = new THREE.Mesh(new THREE.SphereGeometry(0.24, 24, 24), skelMat);
      head.position.set(0, 1.25, 0);
      bodyGroup.add(head);

      const spine = new THREE.Mesh(new THREE.CylinderGeometry(0.22, 0.18, 1.05, 20), skelMat);
      spine.position.set(0, 0.45, 0);
      bodyGroup.add(spine);

      // Selectable Muscle Meshes
      const muscleMeshes = [];
      function addMuscle(name, geo, pos, rot) {
        const mat = new THREE.MeshStandardMaterial({
          color: 0x10B981,
          emissive: 0x064E3B,
          emissiveIntensity: 0.45,
          metalness: 0.35,
          roughness: 0.32
        });
        const mesh = new THREE.Mesh(geo, mat);
        mesh.position.set(pos[0], pos[1], pos[2]);
        if (rot) mesh.rotation.set(rot[0], rot[1], rot[2]);
        mesh.userData.muscleName = name;
        mesh.userData.basePos = [pos[0], pos[1], pos[2]];
        mesh.userData.baseRot = rot ? [rot[0], rot[1], rot[2]] : [0, 0, 0];
        bodyGroup.add(mesh);
        muscleMeshes.push(mesh);
      }

      // Anterior
      addMuscle('Pectoraux', new THREE.BoxGeometry(0.26, 0.20, 0.16), [-0.15, 0.72, 0.18]);
      addMuscle('Pectoraux', new THREE.BoxGeometry(0.26, 0.20, 0.16), [0.15, 0.72, 0.18]);
      addMuscle('Épaules', new THREE.SphereGeometry(0.14, 16, 16), [-0.39, 0.80, 0.04]);
      addMuscle('Épaules', new THREE.SphereGeometry(0.14, 16, 16), [0.39, 0.80, 0.04]);
      addMuscle('Biceps', new THREE.CapsuleGeometry(0.085, 0.26, 8, 16), [-0.46, 0.44, 0.06], [0, 0, 0.12]);
      addMuscle('Biceps', new THREE.CapsuleGeometry(0.085, 0.26, 8, 16), [0.46, 0.44, 0.06], [0, 0, -0.12]);
      addMuscle('Abdominaux', new THREE.CapsuleGeometry(0.16, 0.34, 8, 16), [0, 0.32, 0.16]);
      addMuscle('Quadriceps', new THREE.CapsuleGeometry(0.12, 0.48, 8, 16), [-0.18, -0.45, 0.10]);
      addMuscle('Quadriceps', new THREE.CapsuleGeometry(0.12, 0.48, 8, 16), [0.18, -0.45, 0.10]);

      // Posterior
      addMuscle('Dorsaux', new THREE.BoxGeometry(0.46, 0.42, 0.14), [0, 0.62, -0.17]);
      addMuscle('Triceps', new THREE.CapsuleGeometry(0.08, 0.26, 8, 16), [-0.46, 0.44, -0.09], [0, 0, 0.12]);
      addMuscle('Triceps', new THREE.CapsuleGeometry(0.08, 0.26, 8, 16), [0.46, 0.44, -0.09], [0, 0, -0.12]);
      addMuscle('Fessiers', new THREE.SphereGeometry(0.20, 16, 16), [-0.14, -0.02, -0.14]);
      addMuscle('Fessiers', new THREE.SphereGeometry(0.20, 16, 16), [0.14, -0.02, -0.14]);
      addMuscle('Ischio-jambiers', new THREE.CapsuleGeometry(0.11, 0.45, 8, 16), [-0.18, -0.45, -0.10]);
      addMuscle('Ischio-jambiers', new THREE.CapsuleGeometry(0.11, 0.45, 8, 16), [0.18, -0.45, -0.10]);
      addMuscle('Mollets', new THREE.CapsuleGeometry(0.085, 0.36, 8, 16), [-0.18, -1.08, -0.08]);
      addMuscle('Mollets', new THREE.CapsuleGeometry(0.085, 0.36, 8, 16), [0.18, -1.08, -0.08]);

      // Floating 3D Particles
      const pCount = 120;
      const pPos = new Float32Array(pCount * 3);
      for (let i = 0; i < pCount; i++) {
        pPos[i * 3] = (Math.random() - 0.5) * 4.2;
        pPos[i * 3 + 1] = (Math.random() - 0.5) * 3.6;
        pPos[i * 3 + 2] = (Math.random() - 0.5) * 3.0;
      }
      const pGeo = new THREE.BufferGeometry();
      pGeo.setAttribute('position', new THREE.BufferAttribute(pPos, 3));
      const pMat = new THREE.PointsMaterial({ color: 0xB7FF35, size: 0.035, transparent: true, opacity: 0.6 });
      const particles = new THREE.Points(pGeo, pMat);
      scene.add(particles);

      // Scanner Beam Ring
      const scanGeo = new THREE.TorusGeometry(0.68, 0.012, 8, 48);
      const scanMat = new THREE.MeshBasicMaterial({ color: 0xB7FF35, transparent: true, opacity: 0.75 });
      const scanner = new THREE.Mesh(scanGeo, scanMat);
      scanner.rotation.x = Math.PI / 2;
      scene.add(scanner);

      let targetYaw = 0;
      let currentYaw = 0;
      let isDragging = false;
      let prevX = 0;
      let downX = 0, downY = 0;

      const raycaster = new THREE.Raycaster();
      const pointer = new THREE.Vector2();

      window.selectMuscleByName = function(name) {
        muscleMeshes.forEach(m => {
          const active = m.userData.muscleName === name;
          m.material.color.setHex(active ? 0xB7FF35 : 0x10B981);
          m.material.emissive.setHex(active ? 0xB7FF35 : 0x064E3B);
          m.material.emissiveIntensity = active ? 0.85 : 0.45;
        });
      };

      let demoMode = -1;
      const demoNames = ['squat', 'curl', 'press'];
      window.cycleDemo = function() {
        demoMode = (demoMode + 1) % 4;
        if (demoMode === -1) return;
        const off = demoMode === 3;
        bodyGroup.position.y = 0;
        bodyGroup.rotation.x = 0;
        bodyGroup.scale.set(1, 1, 1);
        muscleMeshes.forEach(m => {
          const b = m.userData.basePos;
          m.position.set(b[0], b[1], b[2]);
          const r = m.userData.baseRot;
          m.rotation.set(r[0], r[1], r[2]);
          m.scale.set(1, 1, 1);
          m.material.emissiveIntensity = 0.45;
          m.material.color.setHex(0x10B981);
          m.material.emissive.setHex(0x064E3B);
        });
        if (!off) {
          const active = demoNames[demoMode];
          const focus = active === 'squat' ? ['Quadriceps', 'Fessiers']
            : active === 'curl' ? ['Biceps', 'Triceps']
            : ['Pectoraux', 'Épaules'];
          muscleMeshes.forEach(m => {
            if (focus.includes(m.userData.muscleName)) {
              m.material.color.setHex(0xB7FF35);
              m.material.emissive.setHex(0xB7FF35);
              m.material.emissiveIntensity = 0.85;
            }
          });
        }
      };

      window.setView = function(back) { targetYaw = back ? Math.PI : 0; };
      window.resetView = function() { targetYaw = 0; camera.position.z = 4.8; };

      renderer.domElement.addEventListener('pointerdown', e => {
        isDragging = true;
        prevX = e.clientX;
        downX = e.clientX;
        downY = e.clientY;
      });
      renderer.domElement.addEventListener('pointermove', e => {
        if (!isDragging) return;
        targetYaw += (e.clientX - prevX) * 0.012;
        prevX = e.clientX;
      });
      renderer.domElement.addEventListener('pointerup', e => {
        isDragging = false;
        if (Math.hypot(e.clientX - downX, e.clientY - downY) < 8) {
          pointer.x = (e.clientX / window.innerWidth) * 2 - 1;
          pointer.y = -(e.clientY / window.innerHeight) * 2 + 1;
          raycaster.setFromCamera(pointer, camera);
          const hits = raycaster.intersectObjects(muscleMeshes);
          if (hits.length > 0) {
            const name = hits[0].object.userData.muscleName;
            window.selectMuscleByName(name);
            notify(name);
          }
        }
      });

      let t = 0;
      function animate() {
        requestAnimationFrame(animate);
        t += 0.016;
        currentYaw += (targetYaw - currentYaw) * 0.12;
        bodyGroup.rotation.y = currentYaw;
        if (demoMode >= 0 && demoMode < 3) {
          const name = demoNames[demoMode];
          const phase = (Math.sin(t * (name === 'curl' ? 3.6 : 2.4)) + 1) / 2;
          if (name === 'squat') {
            bodyGroup.position.y = -0.26 * phase;
            bodyGroup.rotation.x = -0.22 * phase;
            muscleMeshes.forEach(m => {
              if (m.userData.muscleName === 'Quadriceps') {
                m.scale.y = 1 - 0.16 * phase;
              }
            });
          } else if (name === 'press') {
            bodyGroup.position.y = 0.05 * phase;
            muscleMeshes.forEach(m => {
              if (m.userData.muscleName === 'Pectoraux') {
                m.scale.set(1 + 0.05 * phase, 1 + 0.05 * phase, 1);
              }
            });
          } else {
            bodyGroup.position.y = 0.02 * phase;
            muscleMeshes.forEach(m => {
              if (m.userData.muscleName === 'Biceps') {
                const b = m.userData.basePos;
                m.position.y = b[1] + 0.11 * phase;
                m.rotation.x = -0.55 * phase;
              }
            });
          }
          muscleMeshes.forEach(m => {
            if (m.material.emissive.getHex() === 0xB7FF35) {
              m.material.emissiveIntensity = 0.65 + 0.3 * Math.sin(t * 6);
            }
          });
        }
        particles.rotation.y += 0.002;
        scanner.position.y = Math.sin(t * 1.4) * 1.35;
        renderer.render(scene, camera);
      }
      animate();
      notify('THREE_READY');
    } catch (err) {
      notify('THREE_UNAVAILABLE');
    }
  }
</script>
</body>
</html>
''';
  }
}

class _ThreeCamPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _ThreeCamPill({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: SportEnergyColors.surfaceGlass,
          borderRadius: SportEnergyRadius.pillAll,
          border: Border.all(color: SportEnergyColors.glassBorder),
        ),
        child: Text(
          label,
          style: SportEnergyTextStyles.caption.copyWith(
            color: SportEnergyColors.lime,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
