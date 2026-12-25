import 'dart:math' as math;

import '../models/exercise.dart';

enum SupportedPoseExercise { squat, curl, pushUp, shoulderPress, lunge, plank }

class PoseExerciseSpec {
  final SupportedPoseExercise type;
  final String id;
  final String label;
  final String chainLabel;
  final String camera;
  final String description;
  final bool isometric;
  final double extendedAngle;
  final double movementStart;
  final double flexedAngle;
  final double targetAmplitude;
  final double minAmplitudeRatio;
  final double tempoMinSeconds;
  final List<String> tips;
  final Map<String, String> errorLabels;

  const PoseExerciseSpec({
    required this.type,
    required this.id,
    required this.label,
    required this.chainLabel,
    required this.camera,
    required this.description,
    required this.isometric,
    required this.extendedAngle,
    required this.movementStart,
    required this.flexedAngle,
    required this.targetAmplitude,
    required this.minAmplitudeRatio,
    required this.tempoMinSeconds,
    required this.tips,
    required this.errorLabels,
  });

  static const squat = PoseExerciseSpec(
    type: SupportedPoseExercise.squat,
    id: 'squat',
    label: 'Squat',
    chainLabel: 'angle du genou',
    camera: 'Profil ou trois quarts, corps entier visible',
    description:
        'Flexion complète des genoux et des hanches puis retour en position debout.',
    isometric: false,
    extendedAngle: 155.0,
    movementStart: 148.0,
    flexedAngle: 100.0,
    targetAmplitude: 75.0,
    minAmplitudeRatio: 0.7,
    tempoMinSeconds: 0.8,
    tips: [
      'Pousse dans le sol par le milieu du pied et garde les genoux dans l’axe des orteils.',
      'Descends jusqu’à ce que les cuisses soient proches de l’horizontale si la mobilité le permet.',
    ],
    errorLabels: {
      'amplitude_insuffisante':
          'Descente trop courte : la flexion du genou reste limitée.',
      'tronc_incline':
          'Buste trop penché vers l’avant : redresse le tronc et recule les hanches avec contrôle.',
      'tempo_rapide':
          'Tempo trop rapide : contrôle la descente et marque une courte pause en bas.',
    },
  );

  static const curl = PoseExerciseSpec(
    type: SupportedPoseExercise.curl,
    id: 'biceps_curl',
    label: 'Curl Biceps',
    chainLabel: 'angle du coude',
    camera: 'Face ou trois quarts, bras visibles',
    description:
        'Flexion des coudes avec charge, puis extension contrôlée vers la position de départ.',
    isometric: false,
    extendedAngle: 150.0,
    movementStart: 128.0,
    flexedAngle: 70.0,
    targetAmplitude: 75.0,
    minAmplitudeRatio: 0.7,
    tempoMinSeconds: 0.75,
    tips: [
      'Garde les coudes fixes près du buste pendant toute la montée.',
      'Contrôle la descente sans laisser tomber la charge.',
    ],
    errorLabels: {
      'amplitude_insuffisante':
          'Flexion incomplète : monte la charge jusqu’à contracter le biceps.',
      'bras_oscillant':
          'Les coudes bougent : garde les bras fixes près du buste.',
      'tempo_rapide': 'Tempo trop rapide : ralentis la descente.',
    },
  );

  static const pushUp = PoseExerciseSpec(
    type: SupportedPoseExercise.pushUp,
    id: 'push_up',
    label: 'Pompes',
    chainLabel: 'angle du coude',
    camera: 'Profil, corps entier visible au sol',
    description:
        'Flexion des coudes au sol en gardant le corps aligné, puis poussée vers le haut.',
    isometric: false,
    extendedAngle: 155.0,
    movementStart: 142.0,
    flexedAngle: 90.0,
    targetAmplitude: 70.0,
    minAmplitudeRatio: 0.7,
    tempoMinSeconds: 0.8,
    tips: [
      'Mains légèrement plus larges que les épaules, corps aligné des chevilles à la tête.',
      'Descends jusqu’à ce que les coudes atteignent environ 90 degrés.',
    ],
    errorLabels: {
      'amplitude_insuffisante':
          'Descente trop courte : plie davantage les coudes.',
      'alignement_hanches':
          'Alignement du corps rompu (hanches qui tombent ou remontent) : gaine les abdominaux.',
      'tempo_rapide': 'Tempo trop rapide : contrôle la descente.',
    },
  );

  static const shoulderPress = PoseExerciseSpec(
    type: SupportedPoseExercise.shoulderPress,
    id: 'shoulder_press',
    label: 'Développé épaules',
    chainLabel: 'angle du coude',
    camera: 'Face ou trois quarts, bras et épaules visibles',
    description:
        'Poussée au-dessus de la tête depuis la position coudes fléchis, puis retour contrôlé.',
    isometric: false,
    extendedAngle: 158.0,
    movementStart: 135.0,
    flexedAngle: 95.0,
    targetAmplitude: 60.0,
    minAmplitudeRatio: 0.7,
    tempoMinSeconds: 0.75,
    tips: [
      'Pousse la charge au-dessus de la tête en gardant le tronc gainé.',
      'Ne creuse pas le bas du dos pendant la poussée.',
    ],
    errorLabels: {
      'amplitude_insuffisante':
          'Extension incomplète des bras au-dessus de la tête.',
      'compensation_lombaire':
          'Le buste se cambre : gaine les abdominaux et réduis la charge si besoin.',
      'tempo_rapide': 'Tempo trop rapide : contrôle la descente.',
    },
  );

  static const lunge = PoseExerciseSpec(
    type: SupportedPoseExercise.lunge,
    id: 'lunge',
    label: 'Fente',
    chainLabel: 'angle du genou avant',
    camera: 'Profil ou trois quarts, jambes visibles',
    description:
        'Pas en avant avec flexion du genou avant, puis retour en position debout.',
    isometric: false,
    extendedAngle: 160.0,
    movementStart: 148.0,
    flexedAngle: 95.0,
    targetAmplitude: 70.0,
    minAmplitudeRatio: 0.7,
    tempoMinSeconds: 0.8,
    tips: [
      'Garde le genou avant aligné avec le pied, le buste droit.',
      'Répartis le poids entre le pied avant et l’arrière du pied arrière.',
    ],
    errorLabels: {
      'amplitude_insuffisante':
          'Fente trop courte : descends davantage en contrôlant.',
      'tronc_incline': 'Buste trop penché : garde le tronc droit.',
      'tempo_rapide': 'Tempo trop rapide : contrôle la descente.',
    },
  );

  static const plank = PoseExerciseSpec(
    type: SupportedPoseExercise.plank,
    id: 'plank',
    label: 'Gainage (Planche)',
    chainLabel: 'angle du coude',
    camera: 'Profil, corps entier visible au sol',
    description:
        'Maintien isométrique du corps aligné, appui sur les avant-bras ou les mains.',
    isometric: true,
    extendedAngle: 155.0,
    movementStart: 140.0,
    flexedAngle: 95.0,
    targetAmplitude: 0.0,
    minAmplitudeRatio: 0.0,
    tempoMinSeconds: 0.0,
    tips: [
      'Aligne épaules, hanches et chevilles ; pousse le sol avec les avant-bras.',
      'Contracte les fessiers et les abdominaux, respire régulièrement.',
    ],
    errorLabels: {
      'alignement_hanches':
          'Hanches trop basses ou trop hautes : réaligne le corps.',
      'epaule_non_alignee':
          'Épaules mal placées au-dessus des coudes : avance ou recule légèrement.',
    },
  );

  static const all = <PoseExerciseSpec>[
    squat,
    curl,
    pushUp,
    shoulderPress,
    lunge,
    plank,
  ];

  static PoseExerciseSpec forType(SupportedPoseExercise type) {
    for (final spec in all) {
      if (spec.type == type) return spec;
    }
    return squat;
  }
}

class PoseExerciseSupport {
  static String _normalize(String value) {
    const replacements = {
      'à': 'a', 'â': 'a', 'ä': 'a', 'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
      'î': 'i', 'ï': 'i', 'ô': 'o', 'ö': 'o', 'ù': 'u', 'û': 'u', 'ü': 'u',
      'ç': 'c', 'œ': 'oe',
    };
    final lower = value.toLowerCase();
    final buffer = StringBuffer();
    for (final rune in lower.runes) {
      final char = String.fromCharCode(rune);
      buffer.write(replacements[char] ?? char);
    }
    return buffer
        .toString()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();
  }

  static SupportedPoseExercise? forExercise(Exercise exercise) {
    final id = exercise.id.toLowerCase();
    final name = _normalize(exercise.name);

    if (const {
          '3',
          '5',
          'ex_bodyweight_squat',
          'ex_barbell_squat',
          'ex_barbell_full_squat',
        }.contains(id) ||
        RegExp(r'\bsquat\b').hasMatch(name)) {
      return SupportedPoseExercise.squat;
    }

    final isLegCurl = RegExp(r'leg|jamb|ischio|nordic').hasMatch(name) ||
        RegExp(r'leg_?curl').hasMatch(id);
    if (const {'ex_barbell_curl', 'ex_dumbbell_bicep_curl'}.contains(id) ||
        (!isLegCurl && RegExp(r'curl|biceps|marteau').hasMatch(name))) {
      return SupportedPoseExercise.curl;
    }

    if (RegExp(r'push ?ups?|pompes?').hasMatch(name) ||
        RegExp(r'push_?up').hasMatch(id)) {
      return SupportedPoseExercise.pushUp;
    }

    if (RegExp(r'(shoulder|overhead|military) press|developpe epaules')
            .hasMatch(name) ||
        RegExp(r'shoulder_?press|overhead_?press|military_?press')
            .hasMatch(id)) {
      return SupportedPoseExercise.shoulderPress;
    }

    if (RegExp(r'lunge?s?|fentes?').hasMatch(name) ||
        RegExp(r'lunge|fente').hasMatch(id)) {
      return SupportedPoseExercise.lunge;
    }

    if (RegExp(r'plank|planche|gainage').hasMatch(name) ||
        RegExp(r'plank|planche|gainage').hasMatch(id)) {
      return SupportedPoseExercise.plank;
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
  final double? holdSeconds;
  final double? amplitudeDegrees;
  final double? qualityScore;
  final String? qualityLabel;
  final List<String> advice;

  const PoseAnalysisUpdate({
    required this.repetitions,
    required this.angleDegrees,
    required this.confidence,
    required this.phase,
    required this.feedback,
    required this.calibrated,
    this.holdSeconds,
    this.amplitudeDegrees,
    this.qualityScore,
    this.qualityLabel,
    this.advice = const [],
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

class PoseRepRecord {
  final int index;
  final double minAngle;
  final double maxAngle;
  final double amplitudeDegrees;
  final double? durationSeconds;

  const PoseRepRecord({
    required this.index,
    required this.minAngle,
    required this.maxAngle,
    required this.amplitudeDegrees,
    required this.durationSeconds,
  });
}

class PoseDetectedError {
  final String code;
  final String label;
  final int count;

  const PoseDetectedError({
    required this.code,
    required this.label,
    required this.count,
  });

  Map<String, Object?> toJson() => {'code': code, 'label': label, 'count': count};
}

class PoseAnalysisEngine {
  static const int _calibrationFrameCount = 5;
  static const double minimumConfidence = 0.55;
  static const double _alignmentThreshold = 155.0;
  static const double _maxHoldFrameDeltaSeconds = 1.0;

  final SupportedPoseExercise exercise;
  late final PoseExerciseSpec spec = PoseExerciseSpec.forType(exercise);
  final List<double> _recentAngles = [];

  int _validFrames = 0;
  int _calibrationFrames = 0;
  int _repetitions = 0;
  int _incompleteAttempts = 0;
  int _bottomFrames = 0;
  int _topFrames = 0;
  double? _minimumAngle;
  double? _maximumAngle;
  double? _cycleMinAngle;
  double? _cycleMaxAngle;
  double _confidenceTotal = 0;
  DateTime? _cycleStartedAt;
  String _phase = 'ready';
  final List<PoseRepRecord> _reps = [];
  final List<double> _torsoAngles = [];
  final List<double> _alignmentAngles = [];
  final List<double> _upperArmAngles = [];
  double? _currentAlignment;

  double _holdSeconds = 0;
  DateTime? _holdLastTimestamp;

  PoseAnalysisEngine(this.exercise);

  int get repetitions => _repetitions;
  int get validFrames => _validFrames;
  double? get minimumAngle => _minimumAngle;
  double? get maximumAngle => _maximumAngle;
  double get holdSeconds => _holdSeconds;
  int get incompleteAttempts => _incompleteAttempts;
  int get fastRepetitions => _fastReps().length;
  List<PoseRepRecord> get reps => List.unmodifiable(_reps);
  double? get averageConfidence =>
      _validFrames == 0 ? null : _confidenceTotal / _validFrames;

  double? get meanRepAmplitudeDegrees {
    if (_reps.isEmpty) return null;
    final total = _reps.fold<double>(0, (sum, rep) => sum + rep.amplitudeDegrees);
    return total / _reps.length;
  }

  double? get amplitudeDegrees {
    final meanAmplitude = meanRepAmplitudeDegrees;
    if (meanAmplitude != null) return meanAmplitude;
    if (_minimumAngle == null || _maximumAngle == null) return null;
    return _maximumAngle! - _minimumAngle!;
  }

  double? get alignmentMean {
    if (_alignmentAngles.isEmpty) return null;
    return _alignmentAngles.reduce((a, b) => a + b) / _alignmentAngles.length;
  }

  String? get qualityLabel {
    final score = estimatedQualityScore;
    if (score == null) return null;
    if (score >= 85) return 'Très bon';
    if (score >= 70) return 'Bon';
    if (score >= 50) return 'Correct';
    return 'À améliorer';
  }

  List<PoseRepRecord> _fastReps() => _reps
      .where(
        (rep) =>
            rep.durationSeconds != null &&
            rep.durationSeconds! < spec.tempoMinSeconds,
      )
      .toList();

  List<PoseDetectedError> get detectedErrors {
    final errors = <PoseDetectedError>[];
    String label(String code) => spec.errorLabels[code] ?? code;

    if (spec.isometric) {
      final alignMean = alignmentMean;
      if (alignMean != null && alignMean < _alignmentThreshold) {
        errors.add(
          PoseDetectedError(
            code: 'alignement_hanches',
            label: label('alignement_hanches'),
            count: 1,
          ),
        );
      }
      final elbowMean = _isometricElbowMean;
      if (elbowMean != null && (elbowMean < 60 || elbowMean > 140)) {
        errors.add(
          PoseDetectedError(
            code: 'epaule_non_alignee',
            label: label('epaule_non_alignee'),
            count: 1,
          ),
        );
      }
      return errors;
    }

    final meanAmplitude = meanRepAmplitudeDegrees;
    final lowAmplitude = meanAmplitude != null &&
        meanAmplitude < spec.targetAmplitude * spec.minAmplitudeRatio;
    if (lowAmplitude) {
      errors.add(
        PoseDetectedError(
          code: 'amplitude_insuffisante',
          label: label('amplitude_insuffisante'),
          count: math.max(1, _incompleteAttempts > 0 ? _incompleteAttempts : _reps.length),
        ),
      );
    } else if (_incompleteAttempts > 0 && _reps.isEmpty) {
      errors.add(
        PoseDetectedError(
          code: 'amplitude_insuffisante',
          label: label('amplitude_insuffisante'),
          count: _incompleteAttempts,
        ),
      );
    }

    switch (spec.type) {
      case SupportedPoseExercise.squat:
      case SupportedPoseExercise.lunge:
        final fraction = _fraction(_torsoAngles, (value) => value < 70.0);
        if (fraction != null && fraction > 0.15) {
          errors.add(
            PoseDetectedError(
              code: 'tronc_incline',
              label: label('tronc_incline'),
              count: math.max(1, (fraction * 10).round()),
            ),
          );
        }
        break;
      case SupportedPoseExercise.pushUp:
        final fraction =
            _fraction(_alignmentAngles, (value) => value < 150.0);
        if (fraction != null && fraction > 0.15) {
          errors.add(
            PoseDetectedError(
              code: 'alignement_hanches',
              label: label('alignement_hanches'),
              count: math.max(1, (fraction * 10).round()),
            ),
          );
        }
        break;
      case SupportedPoseExercise.curl:
        if (_upperArmAngles.length >= 2) {
          final spread = _upperArmAngles.reduce(math.max) -
              _upperArmAngles.reduce(math.min);
          if (spread > 25.0) {
            errors.add(
              PoseDetectedError(
                code: 'bras_oscillant',
                label: label('bras_oscillant'),
                count: 1,
              ),
            );
          }
        }
        break;
      case SupportedPoseExercise.shoulderPress:
        final torsoMean = _mean(_torsoAngles);
        if (torsoMean != null && torsoMean < 160.0) {
          errors.add(
            PoseDetectedError(
              code: 'compensation_lombaire',
              label: label('compensation_lombaire'),
              count: 1,
            ),
          );
        }
        break;
      default:
        break;
    }

    final fast = _fastReps();
    if (fast.isNotEmpty) {
      errors.add(
        PoseDetectedError(
          code: 'tempo_rapide',
          label: label('tempo_rapide'),
          count: fast.length,
        ),
      );
    }
    return errors;
  }

  double? get estimatedQualityScore {
    if (spec.isometric) {
      final alignMean = alignmentMean;
      if (_holdSeconds <= 0 || alignMean == null) return null;
      final alignmentScore = ((alignMean - 140.0) / 35.0).clamp(0.0, 1.0);
      final range = _alignmentAngles.length >= 2
          ? _alignmentAngles.reduce(math.max) -
              _alignmentAngles.reduce(math.min)
          : 0.0;
      final stability = 1.0 - (range / 40.0).clamp(0.0, 1.0);
      return _round1(100.0 * (0.75 * alignmentScore + 0.25 * stability));
    }

    final measured = meanRepAmplitudeDegrees;
    if (_repetitions <= 0 || measured == null) return null;
    final amplitudeRatio = spec.targetAmplitude > 0
        ? (measured / spec.targetAmplitude).clamp(0.0, 1.0)
        : 0.0;
    var formScore = 1.0;
    const postureCodes = {
      'tronc_incline',
      'alignement_hanches',
      'bras_oscillant',
      'compensation_lombaire',
    };
    if (detectedErrors.any((error) => postureCodes.contains(error.code))) {
      formScore -= 0.35;
    }
    final fast = _fastReps().length;
    if (fast > 0 && _reps.isNotEmpty) {
      formScore -= 0.15 * (fast / _reps.length);
    }
    formScore = formScore.clamp(0.0, 1.0);
    return _round1(100.0 * (0.7 * amplitudeRatio + 0.3 * formScore));
  }

  void resetTracking() {
    _calibrationFrames = 0;
    _recentAngles.clear();
    _phase = 'ready';
    _bottomFrames = 0;
    _topFrames = 0;
    _cycleStartedAt = null;
    _cycleMinAngle = null;
    _cycleMaxAngle = null;
    _holdLastTimestamp = null;
  }

  final List<double> _isometricElbowSamples = [];

  void resetSession() {
    resetTracking();
    _validFrames = 0;
    _repetitions = 0;
    _incompleteAttempts = 0;
    _minimumAngle = null;
    _maximumAngle = null;
    _confidenceTotal = 0;
    _reps.clear();
    _torsoAngles.clear();
    _alignmentAngles.clear();
    _upperArmAngles.clear();
    _currentAlignment = null;
    _holdSeconds = 0;
    _isometricElbowSamples.clear();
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

    _recordPostureMetrics(landmarks);
    final update = processAngle(
      angle,
      confidence: confidence,
      timestamp: timestamp,
      alignmentDegrees: _currentAlignment,
    );
    if (!update.calibrated) return update;
    final advice = _postureAdvice();
    if (advice == null) return update;
    return PoseAnalysisUpdate(
      repetitions: update.repetitions,
      angleDegrees: update.angleDegrees,
      confidence: update.confidence,
      phase: update.phase,
      feedback: advice,
      calibrated: update.calibrated,
      holdSeconds: update.holdSeconds,
      amplitudeDegrees: update.amplitudeDegrees,
      qualityScore: update.qualityScore,
      qualityLabel: update.qualityLabel,
      advice: update.advice,
    );
  }

  PoseAnalysisUpdate processAngle(
    double angle, {
    required double confidence,
    DateTime? timestamp,
    double? alignmentDegrees,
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
    if (alignmentDegrees != null && alignmentDegrees.isFinite) {
      _currentAlignment = alignmentDegrees;
      if (_alignmentAngles.length > 600) _alignmentAngles.removeAt(0);
      _alignmentAngles.add(alignmentDegrees);
    }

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

    if (spec.isometric) {
      return _processIsometricFrame(
        angle: smoothedAngle,
        rawAngle: angle,
        confidence: confidence,
        timestamp: now,
        alignmentDegrees: alignmentDegrees ?? _currentAlignment,
      );
    }

    return _processDynamicFrame(
      angle: smoothedAngle,
      rawAngle: angle,
      confidence: confidence,
      timestamp: now,
    );
  }

  PoseAnalysisUpdate _processIsometricFrame({
    required double angle,
    required double rawAngle,
    required double confidence,
    required DateTime timestamp,
    required double? alignmentDegrees,
  }) {
    final aligned = alignmentDegrees != null &&
        alignmentDegrees >= _alignmentThreshold;
    final elbowOk = angle >= 60.0 && angle <= 140.0;
    final isValid = aligned && elbowOk;
    if (isValid) {
      final previous = _holdLastTimestamp;
      if (previous != null) {
        final delta = timestamp.difference(previous).inMilliseconds / 1000.0;
        if (delta > 0 &&
            delta <= _maxHoldFrameDeltaSeconds &&
            _holdSeconds < 3600) {
          _holdSeconds += delta;
        }
      }
      _holdLastTimestamp = timestamp;
    } else {
      _holdLastTimestamp = null;
    }

    // Elbow mean is derived from the recent smoothed window.
    _isometricElbowSamples.add(rawAngle);
    if (_isometricElbowSamples.length > 200) _isometricElbowSamples.removeAt(0);

    final feedback = isValid
        ? (alignmentDegrees >= 155.0
            ? 'Alignement correct, maintiens la position.'
            : 'Réaligne épaules, hanches et chevilles.')
        : (alignmentDegrees == null
            ? 'Alignement du corps non mesuré : garde tout le corps visible.'
            : alignmentDegrees < _alignmentThreshold
                ? 'Hanches trop basses ou trop hautes : réaligne le corps.'
                : 'Épaules mal placées : avance ou recule légèrement.');

    return _update(
      angle: angle,
      confidence: confidence,
      calibrated: true,
      feedback: feedback,
      isometricPhase: isValid ? 'Maintien' : 'Correction',
    );
  }

  double? get _isometricElbowMean => _mean(_isometricElbowSamples);

  PoseAnalysisUpdate _processDynamicFrame({
    required double angle,
    required double rawAngle,
    required double confidence,
    required DateTime timestamp,
  }) {
    var feedback = 'Position de départ détectée.';
    final upperBody = spec.type == SupportedPoseExercise.curl ||
        spec.type == SupportedPoseExercise.pushUp ||
        spec.type == SupportedPoseExercise.shoulderPress;

    switch (_phase) {
      case 'ready':
        if (angle < spec.movementStart) {
          _phase = 'descending';
          _cycleStartedAt = timestamp;
          _cycleMinAngle = angle;
          _cycleMaxAngle = angle;
          _bottomFrames = angle <= spec.flexedAngle ? 1 : 0;
          feedback = upperBody
              ? 'Plie les coudes avec contrôle.'
              : 'Descends avec contrôle.';
        }
        break;
      case 'descending':
        _cycleMinAngle = _cycleMinAngle == null
            ? angle
            : math.min(_cycleMinAngle!, angle).toDouble();
        _cycleMaxAngle = _cycleMaxAngle == null
            ? angle
            : math.max(_cycleMaxAngle!, angle).toDouble();
        _bottomFrames =
            angle <= spec.flexedAngle ? _bottomFrames + 1 : 0;
        if (_bottomFrames >= 2) {
          _phase = 'flexed';
          feedback = 'Position basse détectée, remonte.';
        } else if (angle >= spec.extendedAngle) {
          _incompleteAttempts++;
          feedback = 'Amplitude insuffisante — recommence le mouvement.';
          _resetCycle();
        } else {
          feedback =
              upperBody ? 'Plie davantage le coude.' : 'Descends davantage avec contrôle.';
        }
        break;
      case 'flexed':
        _cycleMinAngle = _cycleMinAngle == null
            ? angle
            : math.min(_cycleMinAngle!, angle).toDouble();
        _cycleMaxAngle = _cycleMaxAngle == null
            ? angle
            : math.max(_cycleMaxAngle!, angle).toDouble();
        if (angle >= spec.extendedAngle) {
          _topFrames++;
          if (_topFrames >= 2) {
            _repetitions++;
            final duration = _cycleStartedAt == null
                ? null
                : timestamp.difference(_cycleStartedAt!).inMilliseconds / 1000.0;
            final minAngle = _cycleMinAngle ?? rawAngle;
            final maxAngle = _cycleMaxAngle ?? rawAngle;
            _reps.add(
              PoseRepRecord(
                index: _repetitions,
                minAngle: minAngle,
                maxAngle: maxAngle,
                amplitudeDegrees: math.max(0, maxAngle - minAngle),
                durationSeconds: duration,
              ),
            );
            final fast =
                duration != null && duration < spec.tempoMinSeconds;
            feedback = fast
                ? 'Répétition comptée — ralentis le tempo.'
                : 'Répétition comptée.';
            _resetCycle();
          } else {
            feedback = 'Reviens complètement à la position de départ.';
          }
        } else {
          _topFrames = 0;
          feedback = 'Position basse détectée, remonte.';
        }
        break;
      default:
        break;
    }

    return _update(
      angle: angle,
      confidence: confidence,
      calibrated: true,
      feedback: feedback,
    );
  }

  void _recordPostureMetrics(Map<String, Object?> landmarks) {
    final torso = _landmarkAngle(
      landmarks,
      ['Shoulder', 'Hip', 'Knee'],
    );
    if (torso != null) {
      if (_torsoAngles.length > 600) _torsoAngles.removeAt(0);
      _torsoAngles.add(torso);
    }
    final alignment = _landmarkAngle(
      landmarks,
      ['Shoulder', 'Hip', 'Ankle'],
    );
    _currentAlignment = alignment;
    final upperArm = _landmarkAngle(
      landmarks,
      ['Hip', 'Shoulder', 'Elbow'],
    );
    if (upperArm != null) {
      if (_upperArmAngles.length > 600) _upperArmAngles.removeAt(0);
      _upperArmAngles.add(upperArm);
    }
  }

  String? _postureAdvice() {
    switch (spec.type) {
      case SupportedPoseExercise.squat:
      case SupportedPoseExercise.lunge:
        if (_torsoAngles.isNotEmpty &&
            _torsoAngles.length >= 2 &&
            _torsoAngles.last < 70.0) {
          return spec.type == SupportedPoseExercise.squat
              ? 'Buste trop penché : redresse le tronc et recule les hanches avec contrôle.'
              : 'Buste trop penché : garde le tronc droit.';
        }
        break;
      case SupportedPoseExercise.pushUp:
        if (_alignmentAngles.isNotEmpty && _alignmentAngles.last < 150.0) {
          return 'Alignement du corps rompu : gaine les abdominaux.';
        }
        break;
      case SupportedPoseExercise.curl:
        if (_upperArmAngles.length >= 3) {
          final baseline = _upperArmAngles.first;
          if ((_upperArmAngles.last - baseline).abs() > 18.0) {
            return 'Garde les coudes fixes près du buste.';
          }
        }
        break;
      case SupportedPoseExercise.shoulderPress:
        if (_torsoAngles.isNotEmpty && _torsoAngles.last < 160.0) {
          return 'Ne creuse pas le bas du dos : gaine le tronc.';
        }
        break;
      default:
        break;
    }
    return null;
  }

  double? _landmarkAngle(
    Map<String, Object?> landmarks,
    List<String> jointNames,
  ) {
    double? best;
    var bestConfidence = 0.0;
    for (final side in const ['left', 'right']) {
      final points = [
        for (final joint in jointNames)
          PoseLandmarkPoint.fromMap(landmarks['$side$joint']),
      ];
      if (points.any((point) => point == null)) continue;
      final chain = points.cast<PoseLandmarkPoint>();
      final confidence =
          chain.map((point) => point.confidence).reduce(math.min);
      if (confidence < minimumConfidence || confidence <= bestConfidence) {
        continue;
      }
      final value = jointAngle(chain[0], chain[1], chain[2]);
      if (!value.isFinite) continue;
      best = value;
      bestConfidence = confidence;
    }
    return best;
  }

  static double? _mean(List<double> values) {
    if (values.isEmpty) return null;
    return values.reduce((a, b) => a + b) / values.length;
  }

  static double? _fraction(List<double> values, bool Function(double) test) {
    if (values.isEmpty) return null;
    final matched = values.where(test).length;
    return matched / values.length;
  }

  static double _round1(double value) => (value * 10).round() / 10;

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
    final names = spec.type == SupportedPoseExercise.squat ||
            spec.type == SupportedPoseExercise.lunge
        ? ['Hip', 'Knee', 'Ankle']
        : ['Shoulder', 'Elbow', 'Wrist'];
    List<PoseLandmarkPoint>? bestChain;
    var bestConfidence = 0.0;

    for (final side in const ['left', 'right']) {
      final points = names
          .map((joint) => PoseLandmarkPoint.fromMap(landmarks['$side$joint']))
          .toList();
      if (points.any((point) => point == null)) continue;
      final chain = points.cast<PoseLandmarkPoint>();
      final confidence =
          chain.map((point) => point.confidence).reduce(math.min);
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
    String? isometricPhase,
  }) {
    final phase = isometricPhase ??
        switch (_phase) {
          'descending' => 'Descente',
          'flexed' => 'Position basse',
          _ => 'Position de départ',
        };
    final measured = amplitudeDegrees;
    double? displayAmplitude;
    if (measured != null) displayAmplitude = _round1(measured);
    final hold = spec.isometric ? _round1(_holdSeconds) : null;
    final score = estimatedQualityScore;
    return PoseAnalysisUpdate(
      repetitions: _repetitions,
      angleDegrees: angle,
      confidence: confidence,
      phase: phase,
      feedback: feedback,
      calibrated: calibrated,
      holdSeconds: hold,
      amplitudeDegrees: displayAmplitude,
      qualityScore: score,
      qualityLabel: qualityLabel,
      advice: spec.tips,
    );
  }

  void _resetCycle() {
    _phase = 'ready';
    _bottomFrames = 0;
    _topFrames = 0;
    _cycleStartedAt = null;
    _cycleMinAngle = null;
    _cycleMaxAngle = null;
  }
}
