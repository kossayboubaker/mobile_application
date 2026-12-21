import 'dart:math' as math;

import '../models/exercise.dart';

enum SupportedPoseExercise { squat, curl }

class PoseExerciseSupport {
  static SupportedPoseExercise? forExercise(Exercise exercise) {
    final id = exercise.id.toLowerCase();
    final name = exercise.name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();

    if (const {
          '3',
          '5',
          'ex_bodyweight_squat',
          'ex_barbell_squat',
          'ex_barbell_full_squat',
        }.contains(id) ||
        const {
          'squat',
          'bodyweight squat',
          'barbell squat',
          'barbell full squat',
        }.contains(name)) {
      return SupportedPoseExercise.squat;
    }

    if (const {'ex_barbell_curl', 'ex_dumbbell_bicep_curl'}.contains(id) ||
        const {
          'barbell curl',
          'dumbbell bicep curl',
          'biceps curl',
          'curl biceps',
        }.contains(name)) {
      return SupportedPoseExercise.curl;
    }

    return null;
  }
}

class PoseAnalysisUpdate {
  final int repetitions;
  final double? angleDegrees;
  final double confidence;
  final String phase;
  final String feedback;
  final bool calibrated;

  const PoseAnalysisUpdate({
    required this.repetitions,
    required this.angleDegrees,
    required this.confidence,
    required this.phase,
    required this.feedback,
    required this.calibrated,
  });
}

class PoseLandmarkPoint {
  final double x;
  final double y;
  final double confidence;

  const PoseLandmarkPoint({
    required this.x,
    required this.y,
    required this.confidence,
  });

  static PoseLandmarkPoint? fromMap(Object? value) {
    if (value is! Map) return null;
    final x = value['x'];
    final y = value['y'];
    final confidence = value['confidence'];
    if (x is! num || y is! num || confidence is! num) return null;
    if (!x.isFinite || !y.isFinite || !confidence.isFinite) return null;
    return PoseLandmarkPoint(
      x: x.toDouble(),
      y: y.toDouble(),
      confidence: confidence.toDouble().clamp(0, 1).toDouble(),
    );
  }
}

class PoseAnalysisEngine {
  static const int _calibrationFrameCount = 5;
  static const double minimumConfidence = 0.55;

  final SupportedPoseExercise exercise;
  final List<double> _recentAngles = [];

  int _validFrames = 0;
  int _calibrationFrames = 0;
  int _repetitions = 0;
  int _bottomFrames = 0;
  int _topFrames = 0;
  double? _minimumAngle;
  double? _maximumAngle;
  double _confidenceTotal = 0;
  DateTime? _cycleStartedAt;
  String _phase = 'ready';

  PoseAnalysisEngine(this.exercise);

  int get repetitions => _repetitions;
  int get validFrames => _validFrames;
  double? get minimumAngle => _minimumAngle;
  double? get maximumAngle => _maximumAngle;
  double? get averageConfidence =>
      _validFrames == 0 ? null : _confidenceTotal / _validFrames;

  void resetTracking() {
    _calibrationFrames = 0;
    _recentAngles.clear();
    _phase = 'ready';
    _bottomFrames = 0;
    _topFrames = 0;
    _cycleStartedAt = null;
  }

  void resetSession() {
    resetTracking();
    _validFrames = 0;
    _repetitions = 0;
    _minimumAngle = null;
    _maximumAngle = null;
    _confidenceTotal = 0;
  }

  PoseAnalysisUpdate processLandmarks(
    Map<String, Object?> landmarks, {
    DateTime? timestamp,
  }) {
    final chain = _selectChain(landmarks);
    if (chain == null) {
      return _unavailableUpdate(
        'Repères articulaires mal visibles. Repositionne la caméra.',
      );
    }
    final confidence = chain
        .map((point) => point.confidence)
        .reduce((a, b) => a < b ? a : b);
    final angle = jointAngle(chain[0], chain[1], chain[2]);
    return processAngle(angle, confidence: confidence, timestamp: timestamp);
  }

  PoseAnalysisUpdate processAngle(
    double angle, {
    required double confidence,
    DateTime? timestamp,
  }) {
    if (!angle.isFinite ||
        angle < 0 ||
        angle > 180 ||
        !confidence.isFinite ||
        confidence < minimumConfidence) {
      return _unavailableUpdate(
        'Analyse indisponible — vérifie le cadrage et la visibilité.',
      );
    }

    final now = timestamp ?? DateTime.now();
    _validFrames++;
    _calibrationFrames++;
    _confidenceTotal += confidence.clamp(0, 1).toDouble();
    _minimumAngle = _minimumAngle == null
        ? angle
        : math.min(_minimumAngle!, angle).toDouble();
    _maximumAngle = _maximumAngle == null
        ? angle
        : math.max(_maximumAngle!, angle).toDouble();
    _recentAngles.add(angle);
    if (_recentAngles.length > 3) _recentAngles.removeAt(0);
    final smoothedAngle =
        _recentAngles.reduce((total, sample) => total + sample) /
        _recentAngles.length;
    final calibrated = _calibrationFrames >= _calibrationFrameCount;

    if (!calibrated) {
      return _update(
        angle: smoothedAngle,
        confidence: confidence,
        calibrated: false,
        feedback: 'Calibration du cadrage… garde les articulations visibles.',
      );
    }

    final isSquat = exercise == SupportedPoseExercise.squat;
    final movementStart = isSquat ? 150.0 : 130.0;
    final bottomThreshold = isSquat ? 100.0 : 70.0;
    final topThreshold = isSquat ? 155.0 : 150.0;
    var feedback = 'Position de départ détectée.';

    switch (_phase) {
      case 'ready':
        if (smoothedAngle < movementStart) {
          _phase = 'descending';
          _cycleStartedAt = now;
          _bottomFrames = smoothedAngle <= bottomThreshold ? 1 : 0;
          feedback = isSquat ? 'Descends avec contrôle.' : 'Plie le coude.';
        }
        break;
      case 'descending':
        _bottomFrames = smoothedAngle <= bottomThreshold
            ? _bottomFrames + 1
            : 0;
        if (_bottomFrames >= 2) {
          _phase = 'bottom';
          feedback = isSquat
              ? 'Position basse détectée, remonte.'
              : 'Flexion détectée, tends le bras.';
        } else if (smoothedAngle >= topThreshold) {
          feedback = 'Amplitude insuffisante — recommence le mouvement.';
          _resetCycle();
        } else {
          feedback = isSquat
              ? 'Descends davantage avec contrôle.'
              : 'Plie davantage le coude.';
        }
        break;
      case 'bottom':
        if (smoothedAngle >= topThreshold) {
          _topFrames++;
          if (_topFrames >= 2) {
            _repetitions++;
            final cycleDuration = _cycleStartedAt == null
                ? null
                : now.difference(_cycleStartedAt!);
            feedback =
                cycleDuration != null &&
                    cycleDuration < const Duration(milliseconds: 750)
                ? 'Répétition comptée — ralentis le tempo.'
                : 'Répétition comptée.';
            _resetCycle();
          } else {
            feedback = 'Reviens complètement à la position de départ.';
          }
        } else {
          _topFrames = 0;
          feedback = isSquat
              ? 'Position basse détectée, remonte.'
              : 'Flexion détectée, tends le bras.';
        }
        break;
    }

    return _update(
      angle: smoothedAngle,
      confidence: confidence,
      calibrated: true,
      feedback: feedback,
    );
  }

  static double jointAngle(
    PoseLandmarkPoint first,
    PoseLandmarkPoint vertex,
    PoseLandmarkPoint last,
  ) {
    final firstX = first.x - vertex.x;
    final firstY = first.y - vertex.y;
    final lastX = last.x - vertex.x;
    final lastY = last.y - vertex.y;
    final dot = firstX * lastX + firstY * lastY;
    final firstLength = math.sqrt(firstX * firstX + firstY * firstY);
    final lastLength = math.sqrt(lastX * lastX + lastY * lastY);
    if (firstLength == 0 || lastLength == 0) return double.nan;
    final cosine = (dot / (firstLength * lastLength)).clamp(-1.0, 1.0);
    return math.acos(cosine) * 180 / math.pi;
  }

  List<PoseLandmarkPoint>? _selectChain(Map<String, Object?> landmarks) {
    final sideNames = ['left', 'right'];
    List<PoseLandmarkPoint>? bestChain;
    var bestConfidence = 0.0;

    for (final side in sideNames) {
      final names = exercise == SupportedPoseExercise.squat
          ? ['${side}Hip', '${side}Knee', '${side}Ankle']
          : ['${side}Shoulder', '${side}Elbow', '${side}Wrist'];
      final points = names
          .map((name) => PoseLandmarkPoint.fromMap(landmarks[name]))
          .toList();
      if (points.any((point) => point == null)) continue;
      final chain = points.cast<PoseLandmarkPoint>();
      final confidence = chain
          .map((point) => point.confidence)
          .reduce((a, b) => a < b ? a : b);
      if (confidence > bestConfidence) {
        bestChain = chain;
        bestConfidence = confidence;
      }
    }
    return bestChain;
  }

  PoseAnalysisUpdate _unavailableUpdate(String feedback) {
    _recentAngles.clear();
    resetTracking();
    return _update(
      angle: null,
      confidence: 0,
      calibrated: false,
      feedback: feedback,
    );
  }

  PoseAnalysisUpdate _update({
    required double? angle,
    required double confidence,
    required bool calibrated,
    required String feedback,
  }) {
    final isSquat = exercise == SupportedPoseExercise.squat;
    final phase = switch (_phase) {
      'descending' => isSquat ? 'Descente' : 'Flexion',
      'bottom' => isSquat ? 'Position basse' : 'Bras fléchi',
      _ => isSquat ? 'Position haute' : 'Bras tendu',
    };
    return PoseAnalysisUpdate(
      repetitions: _repetitions,
      angleDegrees: angle,
      confidence: confidence,
      phase: phase,
      feedback: feedback,
      calibrated: calibrated,
    );
  }

  void _resetCycle() {
    _phase = 'ready';
    _bottomFrames = 0;
    _topFrames = 0;
    _cycleStartedAt = null;
  }
}
