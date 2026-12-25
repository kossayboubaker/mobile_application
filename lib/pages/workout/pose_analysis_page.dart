import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/exercise.dart';
import '../../services/camera_pose_validation_service.dart';
import '../../services/database_helper.dart';
import '../../services/mongo_api_service.dart';
import '../../services/pose_analysis.dart';
import '../../theme/sport_energy_colors.dart';
import 'cv_analytics_page.dart';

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
  static const _backendMethod = 'heuristique_geometrique_v1';

  final _poseService = CameraPoseValidationService();
  late final PoseExerciseSpec _spec = PoseExerciseSpec.forType(
    widget.exerciseType,
  );
  late final PoseAnalysisEngine _engine = PoseAnalysisEngine(
    widget.exerciseType,
  );
  CameraController? _cameraController;
  List<Map<String, Object?>> _recentSessions = const [];
  DateTime? _startedAt;
  DateTime? _endedAt;
  DateTime? _lastFrameAt;
  PoseAnalysisUpdate? _update;
  Map<String, Object?> _lastLandmarks = const {};
  Timer? _ticker;
  int _elapsedSeconds = 0;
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

  bool get _isPlank => _spec.isometric;

  int get _repetitions =>
      _manualMode ? _manualRepetitions : _engine.repetitions;

  double get _holdSeconds =>
      _manualMode ? _manualRepetitions.toDouble() : _engine.holdSeconds;

  double? get _displayAmplitude => _manualMode
      ? null
      : _engine.meanRepAmplitudeDegrees ?? _engine.amplitudeDegrees;

  double? get _displayQuality =>
      _manualMode ? null : _engine.estimatedQualityScore;

  String? get _displayQualityLabel =>
      _manualMode ? null : _engine.qualityLabel;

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
    _stopTicker();
    unawaited(_releaseCamera());
    super.dispose();
  }

  void _startTicker() {
    _stopTicker();
    _elapsedSeconds = 0;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final startedAt = _startedAt;
      if (!mounted || startedAt == null) return;
      setState(() {
        _elapsedSeconds = DateTime.now().difference(startedAt).inSeconds;
      });
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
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
      _lastLandmarks = const {};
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
        _startTicker();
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
        _stopTicker();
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
        _stopTicker();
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
        _stopTicker();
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
      if (mounted) {
        setState(() {
          _update = update;
          _lastLandmarks = landmarks ?? const <String, Object?>{};
        });
      }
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
    _stopTicker();
    if (mounted) setState(() => _running = false);
    await _releaseCamera();
    if (mounted) {
      setState(() {
        _finished = true;
        _endedAt = DateTime.now();
        _elapsedSeconds = _startedAt == null
            ? _elapsedSeconds
            : _endedAt!.difference(_startedAt!).inSeconds;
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
    _stopTicker();
    setState(() {
      _manualMode = true;
      _running = false;
      _finished = false;
      _manualRepetitions = 0;
      _startedAt = DateTime.now();
      _endedAt = null;
      _elapsedSeconds = 0;
      _cameraError = null;
      _saveError = null;
    });
    _startTicker();
  }

  void _finishManualSession() {
    _stopTicker();
    final now = DateTime.now();
    setState(() {
      _finished = true;
      _endedAt = now;
      if (_startedAt != null) {
        _elapsedSeconds = now.difference(_startedAt!).inSeconds;
      }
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
      final errors = isManual
          ? const <PoseDetectedError>[]
          : _engine.detectedErrors;
      final quality = isManual ? null : _engine.estimatedQualityScore;
      final qualityLabel = isManual ? null : _engine.qualityLabel;
      final amplitude = isManual ? null : _engine.amplitudeDegrees;
      final meanRepAmplitude = isManual ? null : _engine.meanRepAmplitudeDegrees;
      final holdSeconds = isManual
          ? (_isPlank ? _manualRepetitions.toDouble() : null)
          : (_isPlank ? _engine.holdSeconds : null);
      final repetitions = isManual && _isPlank
          ? 0
          : (_isPlank ? 0 : _repetitions);
      final metrics = <String, Object?>{
        'source': isManual ? 'manual' : 'live',
        'isometric': _isPlank,
        'amplitudeDegrees': amplitude,
        'meanRepAmplitudeDegrees': meanRepAmplitude,
        'qualityScore': quality,
        'qualityLabel': qualityLabel,
        'holdSeconds': holdSeconds,
        'incompleteAttempts': isManual ? 0 : _engine.incompleteAttempts,
        'errors': errors.map((error) => error.toJson()).toList(),
        'exerciseBackendId': _spec.id,
        if (isManual && _isPlank) 'manualHoldCount': _manualRepetitions,
        if (!isManual) ...{
          'angleUnit': 'degrees',
          'minimumAngle': _engine.minimumAngle,
          'maximumAngle': _engine.maximumAngle,
          'validFrames': _engine.validFrames,
          'feedback': _update?.feedback,
          'reps': [
            for (final rep in _engine.reps)
              {
                'index': rep.index,
                'minAngle': rep.minAngle,
                'maxAngle': rep.maxAngle,
                'amplitudeDegrees': rep.amplitudeDegrees,
                'durationSeconds': rep.durationSeconds,
              },
          ],
        },
      };
      await DatabaseHelper().insertPoseSession(
        userId: widget.userId,
        exerciseId: widget.exercise.id,
        exerciseName: widget.exercise.name,
        startedAt: startedAt,
        endedAt: sessionEnd,
        repetitions: repetitions,
        metrics: metrics,
        modelVersion: isManual ? _manualVersion : _modelVersion,
        consentRef: isManual ? _manualVersion : _consentRef,
        confidence: isManual ? null : _engine.averageConfidence,
      );

      var syncNote = 'Séance enregistrée sur cet appareil.';
      if (!isManual) {
        final synced = await _syncSessionToBackend(
          startedAt: startedAt,
          endedAt: sessionEnd,
          repetitions: repetitions,
          holdSeconds: holdSeconds,
          amplitude: amplitude,
          meanRepAmplitude: meanRepAmplitude,
          quality: quality,
          qualityLabel: qualityLabel,
          errors: errors,
        );
        syncNote = synced
            ? 'Séance enregistrée et synchronisée avec l’historique CV.'
            : 'Séance enregistrée localement (synchronisation serveur indisponible).';
      }

      await _loadHistory();
      if (mounted) {
        setState(() {
          _saving = false;
          _manualMode = false;
          _finished = false;
          _startedAt = null;
          _endedAt = null;
          _elapsedSeconds = 0;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(syncNote)),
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

  Future<bool> _syncSessionToBackend({
    required DateTime startedAt,
    required DateTime endedAt,
    required int repetitions,
    required double? holdSeconds,
    required double? amplitude,
    required double? meanRepAmplitude,
    required double? quality,
    required String? qualityLabel,
    required List<PoseDetectedError> errors,
  }) async {
    if (!MongoApiService.hasSession) return false;
    try {
      final durationSeconds =
          endedAt.difference(startedAt).inMilliseconds / 1000.0;
      await MongoApiService.postJson(
        '/athlete/cv/sessions',
        {
          'exerciseId': _spec.id,
          'source': 'live',
          'startedAt': startedAt.toUtc().toIso8601String(),
          'endedAt': endedAt.toUtc().toIso8601String(),
          'durationSeconds': durationSeconds < 0 ? 0 : durationSeconds,
          'repetitions': repetitions,
          'holdSeconds': holdSeconds,
          'amplitudeDegrees': amplitude,
          'meanRepAmplitudeDegrees': meanRepAmplitude,
          'qualityScore': quality,
          'qualityLabel': qualityLabel,
          'errors': errors.map((error) => error.toJson()).toList(),
          'confidence': _engine.averageConfidence,
          'validFrames': _engine.validFrames,
          'totalFrames': _engine.validFrames + _engine.incompleteAttempts,
          'incompleteAttempts': _engine.incompleteAttempts,
          'method': _backendMethod,
          'modelVersion': _modelVersion,
        },
        auth: true,
      );
      return true;
    } on Exception catch (error) {
      debugPrint('CV session sync failed: ${error.runtimeType}');
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(title: Text('Analyse • ${_spec.label}')),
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
              'Seul le résumé de séance (métriques agrégées) est conservé si tu choisis de le sauvegarder.',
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
          Row(
            children: [
              Expanded(
                child: Text(
                  'Coach IA • ${_spec.label}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: SportEnergyColors.lime.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Phase 5 • CV',
                  style: TextStyle(
                    color: SportEnergyColors.lime,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(_spec.description),
          const SizedBox(height: 8),
          Text('Cadrage conseillé : ${_spec.camera}.'),
          const SizedBox(height: 10),
          Text(
            isAndroid
                ? 'Place le téléphone à environ 2–3 m. Garde les articulations utiles '
                      'visibles et réalise quelques répétitions lentes. La calibration '
                      'vérifie leur visibilité avant le comptage.'
                : 'L’analyse caméra en direct est réservée à Android. Le comptage manuel '
                      'reste disponible sans caméra.',
          ),
          const SizedBox(height: 10),
          const Text(
            'Les angles, l’amplitude et la qualité estimée sont des indicateurs '
            'géométriques de coaching : ils ne constituent ni un diagnostic médical '
            'ni une mesure clinique validée.',
          ),
          const SizedBox(height: 12),
          for (final tip in _spec.tips)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.tips_and_updates_outlined,
                    size: 16,
                    color: SportEnergyColors.lime,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(tip)),
                ],
              ),
            ),
          const SizedBox(height: 12),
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
    final errors = _engine.detectedErrors;
    final quality = _displayQuality;
    final amplitude = _displayAmplitude;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 300,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(color: const Color(0xFF0B0F0C)),
                if (controller != null && controller.value.isInitialized)
                  CameraPreview(controller),
                CustomPaint(
                  painter: _PoseSkeletonPainter(
                    landmarks: _lastLandmarks,
                    calibrated: update?.calibrated ?? false,
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: _OverlayChip(text: '${_spec.label} • coach IA'),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: _OverlayChip(text: _formatElapsed(_elapsedSeconds)),
                ),
                if (update != null)
                  Positioned(
                    bottom: 10,
                    left: 10,
                    right: 10,
                    child: _OverlayChip(
                      text: update.calibrated
                          ? '${update.phase} • ${update.angleDegrees == null ? 'angle —' : '${update.angleDegrees!.round()}°'}'
                          : 'Calibration en cours…',
                      center: true,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        _card(
          child: Column(
            children: [
              if (_isPlank) ...[
                Text(
                  _holdSeconds.toStringAsFixed(1),
                  key: const Key('pose-hold-seconds'),
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                    color: SportEnergyColors.lime,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text('secondes de maintien'),
              ] else ...[
                Text(
                  '$_repetitions',
                  key: const Key('pose-repetition-count'),
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                    color: SportEnergyColors.lime,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text('répétitions détectées'),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _MetricTile(
                      label: 'Temps',
                      value: _formatElapsed(_elapsedSeconds),
                      icon: Icons.timer_outlined,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetricTile(
                      label: 'Amplitude',
                      value: amplitude == null
                          ? '—'
                          : '${amplitude.toStringAsFixed(0)}°',
                      icon: Icons.straighten_rounded,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetricTile(
                      label: 'Qualité est.',
                      value: quality == null
                          ? '—'
                          : '${quality.toStringAsFixed(0)} • ${_displayQualityLabel ?? ''}',
                      icon: Icons.verified_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Phase : ${update?.phase ?? 'Calibration'}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      update?.angleDegrees == null
                          ? '${_spec.chainLabel} —'
                          : '${_spec.chainLabel} ${update!.angleDegrees!.round()}°',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _buildMessage(
                update?.feedback ?? 'Recherche des repères…',
                isError: update != null && !update.calibrated,
              ),
              if (errors.isNotEmpty) ...[
                const SizedBox(height: 8),
                _buildErrorChips(errors),
              ],
              if (_spec.tips.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Conseil : ${_spec.tips.first}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: SportEnergyColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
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
            minimumSize: const Size.fromHeight(52),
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

  Widget _buildErrorChips(List<PoseDetectedError> errors) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final error in errors)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: SportEnergyColors.warning.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: SportEnergyColors.warning.withValues(alpha: 0.5),
              ),
            ),
            child: Text(
              error.count > 1 ? '${error.label} ×${error.count}' : error.label,
              style: const TextStyle(
                fontSize: 11.5,
                color: SportEnergyColors.warning,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildManualSession() {
    final unitLabel = _isPlank ? 'secondes de maintien' : 'répétitions';
    return _card(
      child: Column(
        children: [
          Text(
            '${_spec.label} • comptage manuel',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text('Temps : ${_formatElapsed(_elapsedSeconds)}'),
          const SizedBox(height: 12),
          Text(
            '$_manualRepetitions',
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
              color: SportEnergyColors.lime,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(unitLabel),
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
          const SizedBox(height: 12),
          const Text(
            'Le comptage manuel n’enregistre ni amplitude ni score de qualité estimé.',
            textAlign: TextAlign.center,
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
            onPressed: () {
              _stopTicker();
              setState(() {
                _manualMode = false;
                _finished = false;
                _startedAt = null;
                _endedAt = null;
                _elapsedSeconds = 0;
              });
            },
            child: const Text('Annuler sans sauvegarder'),
          ),
        ],
      ),
    );
  }

  Widget _buildFinishedSession() {
    final quality = _displayQuality;
    final qualityLabel = _displayQualityLabel;
    final amplitude = _displayAmplitude;
    final errors = _manualMode ? const <PoseDetectedError>[] : _engine.detectedErrors;
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Séance terminée',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: _isPlank ? 'Maintien' : 'Répétitions',
                  value: _isPlank
                      ? '${_holdSeconds.toStringAsFixed(1)} s'
                      : '$_repetitions',
                  icon: Icons.repeat_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricTile(
                  label: 'Amplitude',
                  value: amplitude == null
                      ? '—'
                      : '${amplitude.toStringAsFixed(1)}°',
                  icon: Icons.straighten_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricTile(
                  label: 'Qualité est.',
                  value: quality == null
                      ? '—'
                      : quality.toStringAsFixed(0),
                  icon: Icons.verified_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text('${_spec.label} • durée ${_formatElapsed(_elapsedSeconds)}'),
          if (!_manualMode) ...[
            const SizedBox(height: 8),
            if (quality == null)
              const Text(
                'Aucune répétition complète détectée : le score de qualité n’est pas calculé.',
              )
            else ...[
              Text(
                'Qualité estimée : ${quality.toStringAsFixed(1)}/100'
                '${qualityLabel == null ? '' : ' ($qualityLabel)'} — heuristique '
                'géométrique, non clinique.',
              ),
              if (_engine.incompleteAttempts > 0)
                Text(
                  '${_engine.incompleteAttempts} tentative(s) incomplète(s) non comptée(s).',
                ),
            ],
            if (errors.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text('Erreurs détectées :'),
              const SizedBox(height: 6),
              _buildErrorChips(errors),
            ],
            const SizedBox(height: 8),
            for (final tip in _spec.tips)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('Conseil : $tip'),
              ),
          ] else
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Comptage manuel : aucun score ni amplitude calculés.',
              ),
            ),
          const SizedBox(height: 16),
          _saveActions(),
          TextButton(
            onPressed: () => setState(() {
              _finished = false;
              _manualMode = false;
              _startedAt = null;
              _endedAt = null;
              _elapsedSeconds = 0;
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
          Row(
            children: [
              Expanded(
                child: Text(
                  'Historique récent',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CvAnalyticsPage(userId: widget.userId),
                  ),
                ),
                icon: const Icon(Icons.insights_outlined, size: 18),
                label: const Text('Statistiques CV'),
              ),
            ],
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
                title: Text(_historyTitle(session)),
                subtitle: Text(
                  _formatDate(session['endedAt'] as String),
                ),
              ),
        ],
      ),
    );
  }

  String _historyTitle(Map<String, Object?> session) {
    final name = session['exerciseName'] ?? 'Exercice';
    final repetitions = session['repetitions'] ?? 0;
    double? quality;
    double? hold;
    final rawMetrics = session['metrics'];
    if (rawMetrics is String && rawMetrics.isNotEmpty) {
      final matchQuality =
          RegExp(r'"qualityScore"\s*:\s*([0-9.]+)').firstMatch(rawMetrics);
      if (matchQuality != null) {
        quality = double.tryParse(matchQuality.group(1)!);
      }
      final matchHold =
          RegExp(r'"holdSeconds"\s*:\s*([0-9.]+)').firstMatch(rawMetrics);
      if (matchHold != null) {
        hold = double.tryParse(matchHold.group(1)!);
      }
    }
    final parts = <String>[];
    if (hold != null && hold > 0) {
      parts.add('${hold.toStringAsFixed(1)} s de maintien');
    } else {
      parts.add('$repetitions rép.');
    }
    if (quality != null) parts.add('qualité ${quality.toStringAsFixed(0)}');
    return '$name • ${parts.join(' • ')}';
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

  String _formatElapsed(int seconds) {
    final safe = seconds < 0 ? 0 : seconds;
    final minutes = safe ~/ 60;
    final rest = safe % 60;
    return '${minutes.toString().padLeft(2, '0')}:${rest.toString().padLeft(2, '0')}';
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

class _OverlayChip extends StatelessWidget {
  final String text;
  final bool center;

  const _OverlayChip({required this.text, this.center = false});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.62),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: SportEnergyColors.lime.withValues(alpha: 0.45),
          ),
        ),
        child: Text(
          text,
          textAlign: center ? TextAlign.center : TextAlign.start,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: SportEnergyColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SportEnergyColors.outline),
      ),
      child: Column(
        children: [
          Icon(icon, size: 16, color: SportEnergyColors.lime),
          const SizedBox(height: 4),
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: SportEnergyColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10.5,
              color: SportEnergyColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PoseSkeletonPainter extends CustomPainter {
  static const _bones = [
    ['leftShoulder', 'rightShoulder'],
    ['leftShoulder', 'leftElbow'],
    ['leftElbow', 'leftWrist'],
    ['rightShoulder', 'rightElbow'],
    ['rightElbow', 'rightWrist'],
    ['leftShoulder', 'leftHip'],
    ['rightShoulder', 'rightHip'],
    ['leftHip', 'rightHip'],
    ['leftHip', 'leftKnee'],
    ['leftKnee', 'leftAnkle'],
    ['rightHip', 'rightKnee'],
    ['rightKnee', 'rightAnkle'],
  ];

  final Map<String, Object?> landmarks;
  final bool calibrated;

  const _PoseSkeletonPainter({
    required this.landmarks,
    required this.calibrated,
  });

  _Point? _point(String name, Size size) {
    final raw = landmarks[name];
    if (raw is! Map) return null;
    final x = raw['x'];
    final y = raw['y'];
    final confidence = raw['confidence'];
    if (x is! num || y is! num || confidence is! num) return null;
    if (!x.isFinite || !y.isFinite || !confidence.isFinite) return null;
    if (confidence < 0.55) return null;
    return _Point(
      x: x.toDouble() * size.width,
      y: y.toDouble() * size.height,
      confidence: confidence.toDouble(),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (landmarks.isEmpty) return;
    final linePaint = Paint()
      ..color = (calibrated
              ? SportEnergyColors.lime
              : SportEnergyColors.warning)
          .withValues(alpha: 0.9)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final pointPaint = Paint()..color = Colors.white;
    final haloPaint = Paint()
      ..color = SportEnergyColors.lime.withValues(alpha: 0.35);

    final points = <String, _Point>{};
    for (final name in const [
      'leftShoulder',
      'rightShoulder',
      'leftElbow',
      'rightElbow',
      'leftWrist',
      'rightWrist',
      'leftHip',
      'rightHip',
      'leftKnee',
      'rightKnee',
      'leftAnkle',
      'rightAnkle',
    ]) {
      final point = _point(name, size);
      if (point != null) points[name] = point;
    }
    for (final bone in _bones) {
      final first = points[bone[0]];
      final second = points[bone[1]];
      if (first == null || second == null) continue;
      canvas.drawLine(
        Offset(first.x, first.y),
        Offset(second.x, second.y),
        linePaint,
      );
    }
    for (final point in points.values) {
      canvas.drawCircle(Offset(point.x, point.y), 6.5, haloPaint);
      canvas.drawCircle(
        Offset(point.x, point.y),
        math.max(2.4, 3.6 * point.confidence),
        pointPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PoseSkeletonPainter oldDelegate) =>
      oldDelegate.landmarks != landmarks || oldDelegate.calibrated != calibrated;
}

class _Point {
  final double x;
  final double y;
  final double confidence;

  const _Point({required this.x, required this.y, required this.confidence});
}
