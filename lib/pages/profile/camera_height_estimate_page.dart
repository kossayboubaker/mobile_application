import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/camera_height_calibration.dart';
import '../../services/camera_pose_validation_service.dart';
import '../../theme/sport_energy_colors.dart';

class CameraHeightEstimatePage extends StatefulWidget {
  const CameraHeightEstimatePage({super.key});

  @override
  State<CameraHeightEstimatePage> createState() =>
      _CameraHeightEstimatePageState();
}

class _CameraHeightEstimatePageState extends State<CameraHeightEstimatePage>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  XFile? _capture;
  String? _pendingCapturePath;
  Size? _captureSize;
  CameraHeightEstimate? _estimate;
  final List<Offset> _points = [];
  bool _consented = false;
  bool _appResumed = true;
  bool _cameraInitializing = false;
  bool _analyzing = false;
  String? _cameraError;
  String? _poseError;
  String? _pointingError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _appResumed = false;
      final controller = _cameraController;
      _cameraController = null;
      if (controller != null) unawaited(controller.dispose());
      if (_capture != null) unawaited(_discardCapture());
      if (_pendingCapturePath != null) {
        final pendingPath = _pendingCapturePath!;
        _pendingCapturePath = null;
        unawaited(_deleteTemporaryFile(pendingPath));
      }
    } else if (state == AppLifecycleState.resumed) {
      _appResumed = true;
      if (_consented && _capture == null) {
        unawaited(_initializeCamera());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final controller = _cameraController;
    if (controller != null) unawaited(controller.dispose());
    final capture = _capture;
    if (capture != null) unawaited(_deleteTemporaryFile(capture.path));
    final pendingPath = _pendingCapturePath;
    if (pendingPath != null) unawaited(_deleteTemporaryFile(pendingPath));
    super.dispose();
  }

  Future<void> _initializeCamera() async {
    if (_cameraInitializing || _cameraController != null) return;
    _cameraInitializing = true;
    CameraController? candidate;
    if (mounted) setState(() => _cameraError = null);
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw StateError('Aucune caméra disponible sur cet appareil.');
      }
      final camera = cameras.firstWhere(
        (description) => description.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      candidate = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await candidate.initialize();
      if (!mounted || !_appResumed) {
        await candidate.dispose();
        candidate = null;
        return;
      }
      _cameraController = candidate;
      candidate = null;
      setState(() {});
    } on CameraException catch (error) {
      if (candidate != null) await candidate.dispose();
      debugPrint('Camera initialization failed: ${error.code}');
      if (mounted) {
        setState(() {
          _cameraError =
              'Accès caméra indisponible. Vérifiez l’autorisation puis réessayez.';
        });
      }
    } catch (error) {
      if (candidate != null) await candidate.dispose();
      debugPrint('Camera setup failed: $error');
      if (mounted) {
        setState(() {
          _cameraError = 'Impossible d’ouvrir la caméra sur cet appareil.';
        });
      }
    } finally {
      _cameraInitializing = false;
    }
  }

  Future<void> _acceptConsentAndOpenCamera() async {
    setState(() {
      _consented = true;
      _cameraError = null;
    });
    await _initializeCamera();
  }

  Future<void> _captureAndAnalyze() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized || _analyzing) {
      return;
    }
    setState(() {
      _analyzing = true;
      _cameraError = null;
      _poseError = null;
    });
    String? pendingPath;
    try {
      final capture = await controller.takePicture();
      pendingPath = capture.path;
      _pendingCapturePath = pendingPath;
      final size = await _readImageSize(capture.path);
      final poseError = await CameraPoseValidationService()
          .validateStandingPose(capture.path);
      if (poseError != null) {
        await _deleteTemporaryFile(capture.path);
        _pendingCapturePath = null;
        if (mounted) {
          setState(() {
            _poseError = poseError;
            _analyzing = false;
          });
        }
        return;
      }
      if (!mounted) {
        await _deleteTemporaryFile(capture.path);
        return;
      }
      setState(() {
        _capture = capture;
        _pendingCapturePath = null;
        _captureSize = size;
        _points.clear();
        _estimate = null;
        _pointingError = null;
        _analyzing = false;
      });
    } on CameraException catch (error) {
      if (pendingPath != null) {
        await _deleteTemporaryFile(pendingPath);
        _pendingCapturePath = null;
      }
      debugPrint('Camera capture failed: ${error.code}');
      if (mounted) {
        setState(() {
          _cameraError = 'La capture a échoué. Réessayez.';
          _analyzing = false;
        });
      }
    } catch (error) {
      if (pendingPath != null) {
        await _deleteTemporaryFile(pendingPath);
        _pendingCapturePath = null;
      }
      debugPrint('Local pose analysis failed: $error');
      if (mounted) {
        setState(() {
          _cameraError =
              'L’analyse locale a échoué. Réessayez ou saisissez la taille manuellement.';
          _analyzing = false;
        });
      }
    }
  }

  Future<Size> _readImageSize(String path) async {
    final bytes = await File(path).readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final size = Size(
      frame.image.width.toDouble(),
      frame.image.height.toDouble(),
    );
    frame.image.dispose();
    codec.dispose();
    return size;
  }

  void _addCalibrationPoint(Offset point, Size displayedSize) {
    if (_points.length == 4) return;
    final points = [..._points, point];
    CameraHeightEstimate? estimate;
    String? error;
    if (points.length == 4) {
      final referenceTop = points[0];
      final referenceBottom = points[1];
      final subjectTop = points[2];
      final subjectBottom = points[3];
      if (referenceBottom.dy <= referenceTop.dy ||
          subjectBottom.dy <= subjectTop.dy) {
        error = 'Touchez chaque paire de points de haut en bas.';
      } else if ((referenceBottom.dx - referenceTop.dx).abs() >
          displayedSize.width * 0.04) {
        error = 'La règle doit être verticale dans l’image.';
      } else {
        estimate = CameraHeightCalibration.estimate(
          referenceTopY: referenceTop.dy,
          referenceBottomY: referenceBottom.dy,
          subjectTopY: subjectTop.dy,
          subjectBottomY: subjectBottom.dy,
        );
        if (estimate == null) {
          error =
              'La mesure est hors limites ou imprécise. Vérifiez les repères et recapturez.';
        }
      }
    }
    setState(() {
      _points
        ..clear()
        ..addAll(points);
      _estimate = estimate;
      _pointingError = error;
    });
  }

  Future<void> _discardCapture() async {
    final capture = _capture;
    final pendingPath = _pendingCapturePath;
    _capture = null;
    _pendingCapturePath = null;
    _captureSize = null;
    if (mounted) {
      setState(() {
        _points.clear();
        _estimate = null;
        _pointingError = null;
      });
    }
    if (capture != null) await _deleteTemporaryFile(capture.path);
    if (pendingPath != null && pendingPath != capture?.path) {
      await _deleteTemporaryFile(pendingPath);
    }
  }

  Future<void> _deleteTemporaryFile(String path) async {
    final file = File(path);
    if (!await file.exists()) return;
    try {
      await file.delete();
    } on FileSystemException catch (error) {
      debugPrint('Failed to remove temporary camera capture: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return Scaffold(
        appBar: AppBar(title: const Text('Estimation expérimentale')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Ce prototype caméra est disponible uniquement sur Android.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Estimation expérimentale de taille')),
      body: !_consented
          ? _buildConsent()
          : _capture == null
          ? _buildCameraStep()
          : _buildPointingStep(),
    );
  }

  Widget _buildConsent() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Icon(Icons.straighten, size: 44, color: SportEnergyColors.lime),
        const SizedBox(height: 16),
        const Text(
          'Prototype non médical',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        const Text(
          'Cette estimation expérimentale porte uniquement sur la taille. '
          'Elle exige une règle verticale de 100 cm fixée au mur, le sujet '
          'debout pieds nus dans le même plan, et le téléphone immobile à '
          'environ 3 m face au mur.',
        ),
        const SizedBox(height: 12),
        const Text(
          'Une photo fixe est analysée sur l’appareil pour vérifier la posture. '
          'Elle reste temporaire et est supprimée à la fermeture ou après une '
          'capture invalide. Rien n’est envoyé au serveur. Vous devrez placer '
          'les repères manuellement et confirmer le résultat ; vous pouvez '
          'annuler et saisir la taille vous-même.',
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _acceptConsentAndOpenCamera,
          icon: const Icon(Icons.camera_alt_outlined),
          label: const Text('J’accepte l’analyse locale et continuer'),
        ),
      ],
    );
  }

  Widget _buildCameraStep() {
    final controller = _cameraController;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            _poseError ??
                'Une seule personne ; règle verticale de 100 cm visible ; '
                    'sujet entier, pieds nus, '
                    'droit contre le mur ; téléphone à 3 m et perpendiculaire.',
            textAlign: TextAlign.center,
          ),
        ),
        Expanded(
          child: _cameraError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_cameraError!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: _initializeCamera,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  ),
                )
              : controller == null || !controller.value.isInitialized
              ? const Center(child: CircularProgressIndicator())
              : Center(child: CameraPreview(controller)),
        ),
        if (_analyzing) const LinearProgressIndicator(),
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed:
                  _analyzing ||
                      controller == null ||
                      !controller.value.isInitialized
                  ? null
                  : _captureAndAnalyze,
              icon: const Icon(Icons.photo_camera),
              label: Text(_analyzing ? 'Analyse locale…' : 'Capturer'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPointingStep() {
    final capture = _capture!;
    final size = _captureSize!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Touchez les repères dans l’ordre : haut de la règle, bas de la règle, '
          'sommet du crâne, bas des pieds.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        _buildImageEditor(capture, size),
        if (_pointingError != null) ...[
          const SizedBox(height: 8),
          Text(
            _pointingError!,
            style: const TextStyle(color: SportEnergyColors.error),
            textAlign: TextAlign.center,
          ),
        ],
        if (_estimate != null) ...[
          const SizedBox(height: 12),
          Text(
            'Estimation expérimentale : ${_estimate!.heightCm.toStringAsFixed(1)} cm',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          Text(
            'Fourchette indicative liée au pointage : '
            '${_estimate!.lowerBoundCm.toStringAsFixed(1)}–'
            '${_estimate!.upperBoundCm.toStringAsFixed(1)} cm. '
            'Ce n’est pas un intervalle médical.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => Navigator.pop(context, _estimate!.heightCm),
            child: const Text('Confirmer et vérifier la mesure'),
          ),
        ],
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _discardCapture,
          icon: const Icon(Icons.refresh),
          label: const Text('Reprendre la photo'),
        ),
      ],
    );
  }

  Widget _buildImageEditor(XFile capture, Size imageSize) {
    return SizedBox(
      height: 420,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final aspectRatio = imageSize.width / imageSize.height;
          final imageWidth = math.min(constraints.maxWidth, 420 * aspectRatio);
          final imageHeight = imageWidth / aspectRatio;
          return Center(
            child: SizedBox(
              width: imageWidth,
              height: imageHeight,
              child: GestureDetector(
                onTapDown: (details) => _addCalibrationPoint(
                  details.localPosition,
                  Size(imageWidth, imageHeight),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(File(capture.path), fit: BoxFit.fill),
                    for (var index = 0; index < _points.length; index++)
                      Positioned(
                        left: _points[index].dx - 13,
                        top: _points[index].dy - 13,
                        child: CircleAvatar(
                          radius: 13,
                          backgroundColor: SportEnergyColors.lime,
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
