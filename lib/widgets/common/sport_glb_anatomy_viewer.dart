import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../services/cv_anatomy_data.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';

/// Interactive 3D anatomy viewer rendering the bundled glTF Binary model
/// (`assets/models/anatomy_body.glb`) with Three.js WebGL.
///
/// When WebView/WebGL or the Three.js CDN is unavailable, an explicit error
/// state is shown: a 2D canvas is never presented as 3D.
class SportGlbAnatomyViewer extends StatefulWidget {
  final String? selectedGroup;
  final String? exerciseId;
  final Map<String, String> roles;
  final ValueChanged<String> onGroupSelected;
  final VoidCallback? onUnavailable;
  final double height;

  const SportGlbAnatomyViewer({
    super.key,
    required this.selectedGroup,
    required this.onGroupSelected,
    this.exerciseId,
    this.roles = const {},
    this.onUnavailable,
    this.height = 365,
  });

  @override
  State<SportGlbAnatomyViewer> createState() => _SportGlbAnatomyViewerState();
}

class _SportGlbAnatomyViewerState extends State<SportGlbAnatomyViewer> {
  WebViewController? _controller;
  bool _isReady = false;
  bool _demoPlaying = false;
  bool _unavailable = false;
  String _errorMessage = 'Chargement du modèle 3D…';

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    if (WebViewPlatform.instance == null) {
      setState(() {
        _unavailable = true;
        _errorMessage = 'WebView/WebGL indisponible : le modèle 3D GLB ne peut pas être affiché.';
      });
      return;
    }
    try {
      final data = await rootBundle.load(CvAnatomyData.modelAsset);
      final base64Glb = base64Encode(data.buffer.asUint8List());
      final nodeGroups = <String, String>{};
      for (final group in CvAnatomyData.groups) {
        for (final node in group.gltfNodes) {
          nodeGroups[node] = group.id;
        }
      }
      final groupColors = {
        for (final group in CvAnatomyData.groups) group.id: group.colorHex,
      };
      final html = _buildHtml(
        base64Glb: base64Glb,
        nodeGroups: nodeGroups,
        groupColors: groupColors,
      );
      final ctrl = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(SportEnergyColors.background)
        ..addJavaScriptChannel(
          'SportGlbBridge',
          onMessageReceived: (message) {
            if (!mounted) return;
            final text = message.message.trim();
            if (text == 'GLB_READY') {
              setState(() {
                _isReady = true;
                _unavailable = false;
              });
              _syncAll();
            } else if (text.startsWith('GLB_UNAVAILABLE:')) {
              setState(() {
                _unavailable = true;
                _errorMessage =
                    'Moteur 3D indisponible (${text.substring('GLB_UNAVAILABLE:'.length)}).';
              });
              widget.onUnavailable?.call();
            } else if (text.startsWith('GROUP:')) {
              final groupId = text.substring('GROUP:'.length);
              if (groupId.isNotEmpty) widget.onGroupSelected(groupId);
            }
          },
        )
        ..setNavigationDelegate(
          NavigationDelegate(
            onWebResourceError: (error) {
              if (error.isForMainFrame ?? true) {
                if (!mounted) return;
                setState(() {
                  _unavailable = true;
                  _errorMessage = 'Ressources 3D WebGL indisponibles (connexion au CDN).';
                });
                widget.onUnavailable?.call();
              }
            },
          ),
        )
        ..loadHtmlString(html);
      if (mounted) {
        setState(() => _controller = ctrl);
      } else {
        // Widget disposed while loading the asset: nothing to retain.
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _unavailable = true;
          _errorMessage = 'Modèle 3D intégré introuvable ou illisible.';
        });
      }
    }
  }

  void _syncAll() {
    _syncRoles();
    _syncSelection();
    _syncDemo();
  }

  void _syncRoles() {
    if (!_isReady) return;
    final payload = jsonEncode(widget.roles);
    _controller?.runJavaScript('window.setRolesJson(${jsonEncode(payload)});');
  }

  void _syncSelection() {
    if (!_isReady) return;
    final groupId = widget.selectedGroup ?? '';
    _controller?.runJavaScript('window.setSelection(${jsonEncode(groupId)});');
  }

  void _syncDemo() {
    if (!_isReady) return;
    final target = _demoPlaying ? (widget.exerciseId ?? 'squat') : '';
    _controller?.runJavaScript('window.setDemoExercise(${jsonEncode(target)});');
  }

  @override
  void didUpdateWidget(covariant SportGlbAnatomyViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isReady) return;
    if (oldWidget.roles != widget.roles) _syncRoles();
    if (oldWidget.selectedGroup != widget.selectedGroup) _syncSelection();
    if (oldWidget.exerciseId != widget.exerciseId) {
      if (widget.exerciseId == null) _demoPlaying = false;
      _syncDemo();
    }
  }

  String _buildHtml({
    required String base64Glb,
    required Map<String, String> nodeGroups,
    required Map<String, String> groupColors,
  }) {
    final nodeGroupsJson = jsonEncode(nodeGroups).replaceAll("'", "\\'");
    final groupColorsJson = jsonEncode(groupColors).replaceAll("'", "\\'");
    final roleColorsJson = jsonEncode(CvAnatomyData.roleColors).replaceAll("'", "\\'");
    const extraColors = {
      'forearms': '#B9A8FA',
      'adductors': '#E6B28C',
      'abductors': '#99C7F2',
    };
    final extraColorsJson = jsonEncode(extraColors).replaceAll("'", "\\'");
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
    if (window.SportGlbBridge) SportGlbBridge.postMessage(msg);
  }
</script>
<script src="https://unpkg.com/three@0.128.0/build/three.min.js" onerror="notify('GLB_UNAVAILABLE:three')"></script>
<script src="https://unpkg.com/three@0.128.0/examples/js/loaders/GLTFLoader.js" onerror="notify('GLB_UNAVAILABLE:gltfloader')"></script>
<script src="https://unpkg.com/three@0.128.0/examples/js/controls/OrbitControls.js" onerror="notify('GLB_UNAVAILABLE:orbitcontrols')"></script>
<script>
(function() {
  if (typeof THREE === 'undefined' || !THREE.GLTFLoader || !THREE.OrbitControls) {
    notify('GLB_UNAVAILABLE:deps');
    return;
  }
  const GLB_BASE64 = '$base64Glb';
  const NODE_GROUPS = JSON.parse('$nodeGroupsJson');
  const GROUP_COLORS = JSON.parse('$groupColorsJson');
  const ROLE_COLORS = JSON.parse('$roleColorsJson');
  const EXTRA_COLORS = JSON.parse('$extraColorsJson');

  let scene, camera, renderer, controls, body;
  let nodeMeshes = [];
  const meshesByGroup = {};
  const pivots = {};
  let selectedGroup = null;
  let roles = {};
  let demoExercise = '';
  const clock = new THREE.Clock();
  let elapsed = 0;
  let dragging = false;

  function hex(value) {
    if (typeof value === 'number') return value;
    return parseInt(String(value || '#8A9A8F').replace('#', ''), 16);
  }

  function init() {
    scene = new THREE.Scene();
    scene.background = new THREE.Color(0x090B0A);
    scene.fog = new THREE.FogExp2(0x090B0A, 0.045);

    camera = new THREE.PerspectiveCamera(38, window.innerWidth / window.innerHeight, 0.1, 100);
    camera.position.set(0, 1.05, 3.5);

    renderer = new THREE.WebGLRenderer({ antialias: true, alpha: false });
    renderer.setSize(window.innerWidth, window.innerHeight);
    renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
    document.body.appendChild(renderer.domElement);

    scene.add(new THREE.AmbientLight(0xffffff, 0.72));
    const key = new THREE.DirectionalLight(0xffffff, 0.85);
    key.position.set(2.0, 3.0, 2.6);
    scene.add(key);
    const limeLight = new THREE.PointLight(0xB7FF35, 1.8, 10);
    limeLight.position.set(2.2, 2.0, 2.4);
    scene.add(limeLight);
    const rim = new THREE.PointLight(0x10B981, 1.6, 10);
    rim.position.set(-2.4, 0.8, -2.2);
    scene.add(rim);

    controls = new THREE.OrbitControls(camera, renderer.domElement);
    controls.target.set(0, 0.95, 0);
    controls.enableDamping = true;
    controls.dampingFactor = 0.09;
    controls.enablePan = false;
    controls.rotateSpeed = 0.9;
    controls.zoomSpeed = 0.9;
    controls.minDistance = 1.7;
    controls.maxDistance = 6.5;
    controls.minPolarAngle = 0.25;
    controls.maxPolarAngle = Math.PI - 0.25;
    controls.update();

    const floor = new THREE.Mesh(
      new THREE.CircleGeometry(0.75, 48),
      new THREE.MeshBasicMaterial({ color: 0x121A14, transparent: true, opacity: 0.85 })
    );
    floor.rotation.x = -Math.PI / 2;
    floor.position.y = -0.02;
    scene.add(floor);

    try {
      const binary = atob(GLB_BASE64);
      const bytes = new Uint8Array(binary.length);
      for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
      const loader = new THREE.GLTFLoader();
      loader.parse(bytes.buffer, '', function(gltf) {
        setupModel(gltf.scene);
        notify('GLB_READY');
      }, function(err) {
        notify('GLB_UNAVAILABLE:parse');
      });
    } catch (e) {
      notify('GLB_UNAVAILABLE:decode');
      return;
    }

    bindPointer();
    window.addEventListener('resize', onResize);
    animate();
  }

  function baseName(name) {
    return String(name || '').replace(/_(left|right)\$/, '');
  }

  function sideOf(name) {
    if (String(name).endsWith('_left')) return 'left';
    if (String(name).endsWith('_right')) return 'right';
    return null;
  }

  function setupModel(root) {
    body = new THREE.Group();
    scene.add(body);
    body.add(root);

    root.traverse(function(obj) {
      if (!obj.isMesh) return;
      const groupId = NODE_GROUPS[obj.name] || '';
      const base = baseName(obj.name);
      const material = new THREE.MeshStandardMaterial({
        color: 0x6B7A72,
        roughness: 0.42,
        metalness: 0.12,
      });
      obj.material = material;
      const info = {
        mesh: obj,
        group: groupId,
        extraColor: groupId ? null : (EXTRA_COLORS[base] || '#6B7A72'),
      };
      nodeMeshes.push(info);
      if (groupId) {
        if (!meshesByGroup[groupId]) meshesByGroup[groupId] = [];
        meshesByGroup[groupId].push(info);
      }
    });

    createPivots();
    applyColors();
    window.LOADED = true;
  }

  function createPivots() {
    function makePivot(x, y, z) {
      const group = new THREE.Group();
      group.position.set(x, y, z);
      body.add(group);
      return group;
    }
    pivots.shoulderL = makePivot(-0.21, 1.44, 0);
    pivots.shoulderR = makePivot(0.21, 1.44, 0);
    pivots.hipL = makePivot(-0.10, 0.97, 0);
    pivots.hipR = makePivot(0.10, 0.97, 0);
    scene.updateMatrixWorld(true);

    const armParts = ['biceps_brachii', 'triceps_brachii', 'forearms', 'base_hand'];
    const legParts = ['quadriceps', 'hamstrings', 'adductors', 'gastrocnemius', 'soleus', 'base_foot'];
    nodeMeshes.forEach(function(info) {
      const name = info.mesh.name;
      const side = sideOf(name);
      if (!side) return;
      const base = baseName(name);
      if (armParts.indexOf(base) !== -1) {
        const pivot = side === 'left' ? pivots.shoulderL : pivots.shoulderR;
        pivot.attach(info.mesh);
        info.limb = 'arm';
      } else if (legParts.indexOf(base) !== -1) {
        const pivot = side === 'left' ? pivots.hipL : pivots.hipR;
        pivot.attach(info.mesh);
        info.limb = 'leg';
      }
    });
    scene.updateMatrixWorld(true);
  }

  function hasRoles() {
    return roles && Object.keys(roles).length > 0;
  }

  function applyColors() {
    nodeMeshes.forEach(function(info) {
      const material = info.mesh.material;
      let color;
      if (!info.group) {
        color = hex(info.extraColor || '#6B7A72');
      } else if (!hasRoles()) {
        color = hex(GROUP_COLORS[info.group] || '#8A9A8F');
      } else {
        const role = roles[info.group] || 'inactive';
        color = hex(ROLE_COLORS[role] || ROLE_COLORS.inactive);
      }
      material.color.setHex(color);
      material.emissive.setHex(color);
      material.emissiveIntensity = 0.06;
    });
    updateSelectionGlow();
  }

  function updateSelectionGlow() {
    nodeMeshes.forEach(function(info) {
      if (selectedGroup && info.group === selectedGroup) {
        info.mesh.material.emissive.setHex(0xffffff);
        info.mesh.material.emissiveIntensity = 0.32;
      } else {
        const color = info.mesh.material.color.getHex();
        info.mesh.material.emissive.setHex(color);
        info.mesh.material.emissiveIntensity = 0.06;
      }
    });
  }

  function resetPose() {
    if (!body) return;
    body.position.set(0, 0, 0);
    body.rotation.set(0, 0, 0);
    Object.keys(pivots).forEach(function(key) {
      pivots[key].rotation.set(0, 0, 0);
    });
  }

  function applyDemo(t) {
    if (!pivots.hipL) return;
    resetPose();
    const exercise = demoExercise;
    if (!exercise) return;
    const cycle = (1 - Math.cos(t * 2.1)) / 2;
    const armSwing = Math.max(0, Math.sin(t * 2.4));
    if (exercise === 'squat') {
      body.position.y = -0.16 * cycle;
      pivots.hipL.rotation.x = -0.62 * cycle;
      pivots.hipR.rotation.x = -0.62 * cycle;
    } else if (exercise === 'lunge') {
      body.position.y = -0.12 * cycle;
      pivots.hipL.rotation.x = -0.70 * cycle;
      pivots.hipR.rotation.x = 0.28 * cycle;
    } else if (exercise === 'biceps_curl') {
      pivots.shoulderL.rotation.x = -1.25 * armSwing;
      pivots.shoulderR.rotation.x = -1.25 * armSwing;
    } else if (exercise === 'shoulder_press') {
      const press = 0.15 + 0.85 * cycle;
      pivots.shoulderL.rotation.x = -1.95 * press;
      pivots.shoulderR.rotation.x = -1.95 * press;
    } else if (exercise === 'push_up') {
      body.rotation.x = 0.10 + 0.12 * cycle;
      body.position.y = -0.05 * cycle;
      pivots.shoulderL.rotation.x = -0.55 * cycle;
      pivots.shoulderR.rotation.x = -0.55 * cycle;
    } else if (exercise === 'plank') {
      body.position.y = 0.008 * Math.sin(t * 2.0);
      pivots.shoulderL.rotation.x = -0.75;
      pivots.shoulderR.rotation.x = -0.75;
    }
  }

  function animate() {
    requestAnimationFrame(animate);
    elapsed = clock.getElapsedTime();
    applyDemo(elapsed);
    if (selectedGroup && meshesByGroup[selectedGroup]) {
      const pulse = 0.26 + 0.18 * Math.sin(elapsed * 4.2);
      meshesByGroup[selectedGroup].forEach(function(info) {
        info.mesh.material.emissiveIntensity = pulse;
      });
    }
    controls.update();
    renderer.render(scene, camera);
  }

  function bindPointer() {
    const dom = renderer.domElement;
    let downX = 0, downY = 0, downAt = 0;
    dom.addEventListener('pointerdown', function(event) {
      downX = event.clientX;
      downY = event.clientY;
      downAt = Date.now();
      dragging = true;
    });
    dom.addEventListener('pointerup', function(event) {
      dragging = false;
      if (Date.now() - downAt > 350) return;
      if (Math.hypot(event.clientX - downX, event.clientY - downY) > 10) return;
      pickGroup(event.clientX, event.clientY);
    });
  }

  function pickGroup(clientX, clientY) {
    const rect = renderer.domElement.getBoundingClientRect();
    const pointer = new THREE.Vector2(
      ((clientX - rect.left) / rect.width) * 2 - 1,
      -((clientY - rect.top) / rect.height) * 2 + 1
    );
    const raycaster = new THREE.Raycaster();
    raycaster.setFromCamera(pointer, camera);
    const hits = raycaster.intersectObjects(nodeMeshes.map(function(i) { return i.mesh; }), false);
    for (let i = 0; i < hits.length; i++) {
      const info = nodeMeshes.find(function(item) { return item.mesh === hits[i].object; });
      if (info && info.group) {
        selectedGroup = info.group;
        updateSelectionGlow();
        notify('GROUP:' + info.group);
        return;
      }
    }
  }

  function onResize() {
    camera.aspect = window.innerWidth / window.innerHeight;
    camera.updateProjectionMatrix();
    renderer.setSize(window.innerWidth, window.innerHeight);
  }

  window.setRolesJson = function(raw) {
    try { roles = JSON.parse(raw) || {}; } catch (e) { roles = {}; }
    if (window.LOADED) applyColors();
  };
  window.setSelection = function(groupId) {
    selectedGroup = groupId || null;
    if (window.LOADED) updateSelectionGlow();
  };
  window.setDemoExercise = function(exerciseId) {
    demoExercise = exerciseId || '';
    if (!demoExercise) resetPose();
  };
  window.setView = function(back) {
    camera.position.set(0, 1.05, back ? -3.5 : 3.5);
    controls.target.set(0, 0.95, 0);
    controls.update();
  };
  window.resetView = function() {
    camera.position.set(0, 1.05, 3.5);
    controls.target.set(0, 0.95, 0);
    controls.update();
  };

  init();
})();
</script>
</body>
</html>
''';
  }

  @override
  Widget build(BuildContext context) {
    if (_unavailable || _controller == null) {
      return Container(
        height: widget.height,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: SportEnergyColors.surface,
          borderRadius: SportEnergyRadius.xlAll,
          border: Border.all(color: SportEnergyColors.outline),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!_unavailable)
              const CircularProgressIndicator(color: SportEnergyColors.lime)
            else
              const Icon(
                Icons.view_in_ar_outlined,
                size: 40,
                color: SportEnergyColors.warning,
              ),
            const SizedBox(height: 12),
            Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: SportEnergyTextStyles.bodyMuted,
            ),
            if (_unavailable) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _unavailable = false;
                    _isReady = false;
                    _errorMessage = 'Chargement du modèle 3D…';
                  });
                  _initialize();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
              ),
            ],
          ],
        ),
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
                'MODÈLE 3D GLB • GLTF 2.0',
                style: SportEnergyTextStyles.overline.copyWith(fontSize: 9.5),
              ),
            ),
          ),
          Positioned(
            bottom: 10,
            right: 12,
            child: Row(
              children: [
                _GlbPill(
                  label: 'Face',
                  onTap: () => _controller?.runJavaScript('window.setView(false);'),
                ),
                const SizedBox(width: 6),
                _GlbPill(
                  label: 'Dos',
                  onTap: () => _controller?.runJavaScript('window.setView(true);'),
                ),
                const SizedBox(width: 6),
                _GlbPill(
                  label: 'Reset',
                  onTap: () => _controller?.runJavaScript('window.resetView();'),
                ),
                if (widget.exerciseId != null) ...[
                  const SizedBox(width: 6),
                  _GlbPill(
                    label: _demoPlaying ? 'Stop' : 'Mouvement',
                    active: _demoPlaying,
                    onTap: () {
                      setState(() => _demoPlaying = !_demoPlaying);
                      _syncDemo();
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlbPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool active;

  const _GlbPill({required this.label, required this.onTap, this.active = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? SportEnergyColors.lime.withValues(alpha: 0.9)
              : SportEnergyColors.surfaceGlass,
          borderRadius: SportEnergyRadius.pillAll,
          border: Border.all(
            color: active ? SportEnergyColors.lime : SportEnergyColors.glassBorder,
          ),
        ),
        child: Text(
          label,
          style: SportEnergyTextStyles.label.copyWith(
            fontSize: 10.5,
            color: active ? SportEnergyColors.background : SportEnergyColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
