import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/exercise.dart';
import '../../services/camera_pose_validation_service.dart';
import '../../services/database_helper.dart';
import '../../services/pose_analysis.dart';
import '../../theme/sport_energy_colors.dart';

class PoseAnalysisPage extends StatefulWidget {
  final Exercise exercise;
  final SupportedPoseExercise exerciseType;
  final String userId;

  const PoseAnalysisPage({
    super.key,
    required this.exercise,
    required this.exerciseType,
    required this.userId,
  });

  @override
  State<PoseAnalysisPage> createState() => _PoseAnalysisPageState();
}

class _PoseAnalysisPageState extends State<PoseAnalysisPage>
    with WidgetsBindingObserver {
  static const _modelVersion = 'mlkit-pose-accurate-stream-v1';
  static const _consentRef = 'local-camera-pose-v1';
  static const _manualVersion = 'manual-counter-v1';

  final _poseService = CameraPoseValidationService();
  late final PoseAnalysisEngine _engine = PoseAnalysisEngine(
    widget.exerciseType,
  );
  CameraController? _cameraController;
  List<Map<String, Object?>> _recentSessions = const [];
  DateTime? _startedAt;
  DateTime? _endedAt;
  DateTime? _lastFrameAt;
  PoseAnalysisUpdate? _update;
  bool _manualMode = false;
  bool _running = false;
  bool _finished = false;
  bool _processingFrame = false;
  bool _nativePoseStarted = false;
  bool _saving = false;
  int _manualRepetitions = 0;
  String? _cameraError;
  String? _saveError;
  String? _historyError;

  int get _repetitions =>
      _manualMode ? _manualRepetitions : _engine.repetitions;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadHistory());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (_running) {
        unawaited(_finishCameraSession());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_releaseCamera());
    super.dispose();
  }

  Future<void> _loadHistory() async {
    try {
      final sessions = await DatabaseHelper().getPoseSessionsForUser(
        widget.userId,
      );
      if (mounted) {
        setState(() {
          _recentSessions = sessions.take(3).toList(growable: false);
          _historyError = null;
        });
      }
    } on Exception catch (error) {
      debugPrint('Pose session history load failed: $error');
      if (mounted) {
        setState(
          () => _historyError = 'Historique indisponible pour le moment.',
        );
      }
    }
  }

  Future<void> _acceptConsentAndStart() async {
    if (defaultTargetPlatform != TargetPlatform.android ||
        !Platform.isAndroid) {
      setState(() {
        _cameraError = 'La caméra est disponible uniquement sur Android.';
      });
      return;
    }
    setState(() {
      _startedAt = DateTime.now();
      _cameraError = null;
      _saveError = null;
    });
    await _startCamera();
  }

  Future<void> _startCamera() async {
    CameraController? candidate;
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
        ResolutionPreset.low,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      await candidate.initialize();
      if (!mounted) {
        await candidate.dispose();
        return;
      }
      await _poseService.startLivePose();
      _nativePoseStarted = true;
      _engine.resetSession();
      _cameraController = candidate;
      candidate = null;
      await _cameraController!.startImageStream(_processCameraFrame);
      if (mounted) {
        setState(() {
          _running = true;
          _finished = false;
          _update = null;
          _lastFrameAt = null;
          _cameraError = null;
        });
      }
    } on CameraException catch (error) {
      if (candidate != null) await candidate.dispose();
      debugPrint('Pose camera initialization failed: ${error.code}');
      await _releaseCamera();
      if (mounted) {
        setState(() {
          _cameraError =
              'Accès caméra indisponible. Tu peux réessayer ou utiliser le comptage manuel.';
          _running = false;
        });
      }
    } on PlatformException catch (error) {
      if (candidate != null) await candidate.dispose();
      debugPrint('Native pose analysis failed: ${error.code}');
      await _releaseCamera();
      if (mounted) {
        setState(() {
          _cameraError =
              'Le détecteur local n’a pas pu démarrer. Utilise le comptage manuel.';
          _running = false;
        });
      }
    } on Exception catch (error) {
      if (candidate != null) await candidate.dispose();
      debugPrint('Pose camera setup failed: $error');
      await _releaseCamera();
      if (mounted) {
        setState(() {
          _cameraError =
              'Analyse caméra indisponible sur cet appareil. Le mode manuel reste disponible.';
          _running = false;
        });
      }
    }
  }

  Future<void> _processCameraFrame(CameraImage image) async {
    final controller = _cameraController;
    final now = DateTime.now();
    if (!_running ||
        _processingFrame ||
        controller == null ||
        (_lastFrameAt != null &&
            now.difference(_lastFrameAt!) <
                const Duration(milliseconds: 200))) {
      return;
    }
    _processingFrame = true;
    _lastFrameAt = now;
    try {
      final orientation = switch (controller.value.deviceOrientation) {
        DeviceOrientation.portraitUp => 0,
        DeviceOrientation.landscapeLeft => 90,
        DeviceOrientation.portraitDown => 180,
        DeviceOrientation.landscapeRight => 270,
      };
      final rotation =
          (controller.description.sensorOrientation - orientation + 360) % 360;
      final landmarks = await _poseService.processLivePoseFrame(
        image,
        rotationDegrees: rotation,
      );
      final update = _engine.processLandmarks(
        landmarks ?? const <String, Object?>{},
        timestamp: now,
      );
      if (mounted) setState(() => _update = update);
    } on PlatformException catch (error) {
      debugPrint('Pose frame processing failed: ${error.code}');
      if (mounted) {
        setState(() {
          _cameraError =
              'L’analyse locale a échoué. Arrête-la ou passe au mode manuel.';
        });
      }
    } on Exception catch (error) {
      debugPrint('Camera frame processing failed: $error');
      if (mounted) {
        setState(() {
          _cameraError =
              'Format d’image non pris en charge. Essaie le comptage manuel.';
        });
      }
    } finally {
      _processingFrame = false;
    }
  }

  Future<void> _finishCameraSession() async {
    if (!_running && _cameraController == null && !_nativePoseStarted) return;
    if (mounted) setState(() => _running = false);
    await _releaseCamera();
    if (mounted) {
      setState(() {
        _finished = true;
        _endedAt = DateTime.now();
      });
    }
  }

  Future<void> _releaseCamera() async {
    final controller = _cameraController;
    _cameraController = null;
    if (controller != null) {
      try {
        if (controller.value.isStreamingImages) {
          await controller.stopImageStream();
        }
      } on CameraException catch (error) {
        debugPrint('Stopping pose camera stream failed: ${error.code}');
      } finally {
        await controller.dispose();
      }
    }
    if (_nativePoseStarted) {
      _nativePoseStarted = false;
      try {
        await _poseService.stopLivePose();
      } on PlatformException catch (error) {
        debugPrint('Stopping native pose detector failed: ${error.code}');
        if (mounted) {
          setState(() {
            _cameraError =
                'Le détecteur caméra ne s’est pas arrêté correctement.';
          });
        }
      }
    }
  }

  void _startManualMode() {
    setState(() {
      _manualMode = true;
      _running = false;
      _finished = false;
      _manualRepetitions = 0;
      _startedAt = DateTime.now();
      _endedAt = null;
      _cameraError = null;
      _saveError = null;
    });
  }

  void _finishManualSession() {
    setState(() {
      _finished = true;
      _endedAt = DateTime.now();
    });
  }

  Future<void> _saveSession() async {
    final startedAt = _startedAt;
    if (_saving || !_finished || startedAt == null) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final endedAt = _endedAt ?? DateTime.now();
      final sessionEnd = endedAt.isAfter(startedAt)
          ? endedAt
          : startedAt.add(const Duration(milliseconds: 1));
      final isManual = _manualMode;
      await DatabaseHelper().insertPoseSession(
        userId: widget.userId,
        exerciseId: widget.exercise.id,
        exerciseName: widget.exercise.name,
        startedAt: startedAt,
        endedAt: sessionEnd,
        repetitions: _repetitions,
        metrics: isManual
            ? const {'source': 'manual'}
            : {
                'angleUnit': 'degrees',
                'minimumAngle': _engine.minimumAngle,
                'maximumAngle': _engine.maximumAngle,
                'validFrames': _engine.validFrames,
                'feedback': _update?.feedback,
              },
        modelVersion: isManual ? _manualVersion : _modelVersion,
        consentRef: isManual ? _manualVersion : _consentRef,
        confidence: isManual ? null : _engine.averageConfidence,
      );
      await _loadHistory();
      if (mounted) {
        setState(() {
          _saving = false;
          _manualMode = false;
          _finished = false;
          _startedAt = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Séance enregistrée sur cet appareil.')),
        );
      }
    } on Exception catch (error) {
      debugPrint('Saving pose session failed: $error');
      if (mounted) {
        setState(() {
          _saving = false;
          _saveError =
              'Impossible d’enregistrer la séance. Réessaie ou quitte sans sauvegarder.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(title: Text('Analyse • ${widget.exercise.name}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildPrivacyNotice(),
          const SizedBox(height: 16),
          if (_manualMode)
            _buildManualSession()
          else if (_running)
            _buildLiveSession()
          else if (_finished)
            _buildFinishedSession()
          else
            _buildConsentAndSetup(),
          if (_cameraError != null) ...[
            const SizedBox(height: 12),
            _buildMessage(_cameraError!, isError: true),
          ],
          if (_saveError != null) ...[
            const SizedBox(height: 12),
            _buildMessage(_saveError!, isError: true),
          ],
          const SizedBox(height: 24),
          _buildHistory(),
        ],
      ),
    );
  }

  Widget _buildPrivacyNotice() {
    return _card(
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lock_outline, color: SportEnergyColors.lime),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Analyse locale : aucune photo ni vidéo n’est enregistrée ou envoyée. '
              'Seul le résumé de séance est conservé si tu choisis de le sauvegarder.',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConsentAndSetup() {
    final isAndroid =
        defaultTargetPlatform == TargetPlatform.android && Platform.isAndroid;
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Prototype de coaching — ${_exerciseLabel(widget.exerciseType)}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          Text(
            isAndroid
                ? 'Place le téléphone à environ 2–3 m, en vue de profil. Garde visibles '
                      'les articulations utiles et réalise quelques répétitions lentes. '
                      'La calibration vérifie leur visibilité avant le comptage.'
                : 'L’analyse caméra en direct est réservée à Android. Le comptage manuel '
                      'reste disponible sans caméra.',
          ),
          const SizedBox(height: 10),
          const Text(
            'Les angles et consignes sont indicatifs : ils ne constituent ni un score '
            'de qualité validé ni un avis médical.',
          ),
          const SizedBox(height: 18),
          if (isAndroid)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _acceptConsentAndStart,
                icon: const Icon(Icons.videocam_outlined),
                label: const Text('J’accepte l’analyse locale et continuer'),
              ),
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _startManualMode,
              icon: const Icon(Icons.touch_app_outlined),
              label: const Text('Continuer sans caméra'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveSession() {
    final controller = _cameraController;
    final update = _update;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (controller != null && controller.value.isInitialized)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(height: 280, child: CameraPreview(controller)),
          ),
        const SizedBox(height: 14),
        _card(
          child: Column(
            children: [
              Text(
                '$_repetitions',
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                  color: SportEnergyColors.lime,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text('répétitions détectées'),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Phase : ${update?.phase ?? 'Calibration'}'),
                  Text(
                    update?.angleDegrees == null
                        ? 'Angle —'
                        : 'Angle ${update!.angleDegrees!.round()}°',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _buildMessage(
                update?.feedback ?? 'Recherche des repères…',
                isError: update != null && !update.calibrated,
              ),
              if (update?.calibrated ?? false) ...[
                const SizedBox(height: 8),
                Text(
                  'Repères visibles • confiance de cette image '
                  '${((update!.confidence * 100).round())} %',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _finishCameraSession,
          icon: const Icon(Icons.stop_circle_outlined),
          label: const Text('Arrêter l’analyse'),
          style: FilledButton.styleFrom(
            backgroundColor: SportEnergyColors.error,
          ),
        ),
        TextButton.icon(
          onPressed: () async {
            await _finishCameraSession();
            if (mounted) _startManualMode();
          },
          icon: const Icon(Icons.touch_app_outlined),
          label: const Text('Arrêter et continuer en comptage manuel'),
        ),
      ],
    );
  }

  Widget _buildManualSession() {
    return _card(
      child: Column(
        children: [
          Text(
            '${widget.exercise.name} • comptage manuel',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 20),
          Text(
            '$_manualRepetitions',
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
              color: SportEnergyColors.lime,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Text('répétitions'),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                tooltip: 'Retirer une répétition',
                onPressed: _manualRepetitions == 0
                    ? null
                    : () => setState(() => _manualRepetitions--),
                icon: const Icon(Icons.remove),
              ),
              const SizedBox(width: 24),
              IconButton.filled(
                tooltip: 'Ajouter une répétition',
                onPressed: () => setState(() => _manualRepetitions++),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_finished)
            _saveActions()
          else
            FilledButton.icon(
              onPressed: _finishManualSession,
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Terminer la séance'),
            ),
          TextButton(
            onPressed: () => setState(() {
              _manualMode = false;
              _finished = false;
              _startedAt = null;
            }),
            child: const Text('Annuler sans sauvegarder'),
          ),
        ],
      ),
    );
  }

  Widget _buildFinishedSession() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Séance terminée',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text('$_repetitions répétitions • ${widget.exercise.name}'),
          if (!_manualMode) ...[
            const SizedBox(height: 8),
            const Text(
              'Aucun score de qualité n’est calculé. Les angles mesurés sont des '
              'indicateurs expérimentaux.',
            ),
          ],
          const SizedBox(height: 16),
          _saveActions(),
          TextButton(
            onPressed: () => setState(() {
              _finished = false;
              _manualMode = false;
              _startedAt = null;
              _endedAt = null;
            }),
            child: const Text('Quitter sans sauvegarder'),
          ),
        ],
      ),
    );
  }

  Widget _saveActions() {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: _saving ? null : _saveSession,
        icon: _saving
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.save_outlined),
        label: Text(
          _saving ? 'Enregistrement…' : 'Sauvegarder le résumé local',
        ),
      ),
    );
  }

  Widget _buildHistory() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Historique récent',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (_historyError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_historyError!),
            )
          else if (_recentSessions.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Aucune séance enregistrée.'),
            )
          else
            for (final session in _recentSessions)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.fitness_center),
                title: Text(
                  '${session['exerciseName']} • ${session['repetitions']} rép.',
                ),
                subtitle: Text(_formatDate(session['endedAt'] as String)),
              ),
        ],
      ),
    );
  }

  Widget _buildMessage(String message, {bool isError = false}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError
            ? SportEnergyColors.warning.withValues(alpha: 0.12)
            : SportEnergyColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(message, textAlign: TextAlign.center),
    );
  }

  Widget _card({required Widget child}) {
    return Card(
      color: SportEnergyColors.surface,
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }

  String _exerciseLabel(SupportedPoseExercise type) {
    return type == SupportedPoseExercise.squat ? 'squat' : 'curl';
  }

  String _formatDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
}
