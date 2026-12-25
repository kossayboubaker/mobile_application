import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/models/exercise.dart';
import 'package:projetmobile/services/pose_analysis.dart';

Exercise exercise(String id, String name) => Exercise(
  id: id,
  name: name,
  category: 'Musculation',
  description: '',
  imageUrl: '',
  videoUrl: '',
  difficulty: '',
  duration: 0,
  instructions: const [],
);

void main() {
  group('PoseExerciseSupport', () {
    test('supports only the initial squat and biceps curl exercises', () {
      expect(
        PoseExerciseSupport.forExercise(exercise('3', 'Squat')),
        SupportedPoseExercise.squat,
      );
      expect(
        PoseExerciseSupport.forExercise(
          exercise('ex_barbell_curl', 'Barbell Curl'),
        ),
        SupportedPoseExercise.curl,
      );
      expect(
        PoseExerciseSupport.forExercise(
          exercise('ex_ball_leg_curl', 'Ball Leg Curl'),
        ),
        isNull,
      );
    });
  });

  group('PoseAnalysisEngine', () {
    test(
      'uses calibrated, complete squat cycles and rejects partial range',
      () {
        final engine = PoseAnalysisEngine(SupportedPoseExercise.squat);
        final start = DateTime(2026, 1, 1);

        for (var i = 0; i < 5; i++) {
          engine.processAngle(
            170,
            confidence: 0.9,
            timestamp: start.add(Duration(milliseconds: i * 200)),
          );
        }
        for (var i = 0; i < 3; i++) {
          engine.processAngle(120, confidence: 0.9);
        }
        for (var i = 0; i < 4; i++) {
          engine.processAngle(160, confidence: 0.9);
        }
        expect(engine.repetitions, 0);

        for (var i = 0; i < 4; i++) {
          engine.processAngle(90, confidence: 0.9);
        }
        for (var i = 0; i < 4; i++) {
          engine.processAngle(170, confidence: 0.9);
        }
        expect(engine.repetitions, 1);
      },
    );

    test('does not count frames with insufficient landmark confidence', () {
      final engine = PoseAnalysisEngine(SupportedPoseExercise.curl);
      for (var i = 0; i < 8; i++) {
        engine.processAngle(170, confidence: 0.4);
      }

      expect(engine.repetitions, 0);
      expect(engine.validFrames, 0);
    });

    test('counts a complete curl cycle and resets per-session metrics', () {
      final engine = PoseAnalysisEngine(SupportedPoseExercise.curl);
      for (var i = 0; i < 5; i++) {
        engine.processAngle(170, confidence: 0.9);
      }
      for (var i = 0; i < 4; i++) {
        engine.processAngle(50, confidence: 0.9);
      }
      for (var i = 0; i < 4; i++) {
        engine.processAngle(170, confidence: 0.9);
      }

      expect(engine.repetitions, 1);
      expect(engine.averageConfidence, closeTo(0.9, 0.0001));

      engine.resetSession();
      expect(engine.repetitions, 0);
      expect(engine.validFrames, 0);
      expect(engine.averageConfidence, isNull);
    });

    test('maps all six Phase 5 exercises', () {
      expect(
        PoseExerciseSupport.forExercise(exercise('ex_pushup', 'Pompes')),
        SupportedPoseExercise.pushUp,
      );
      expect(
        PoseExerciseSupport.forExercise(
          exercise('ex_sh', 'Développé épaules'),
        ),
        SupportedPoseExercise.shoulderPress,
      );
      expect(
        PoseExerciseSupport.forExercise(exercise('ex_lunge', 'Fentes')),
        SupportedPoseExercise.lunge,
      );
      expect(
        PoseExerciseSupport.forExercise(exercise('ex_plank', 'Planche')),
        SupportedPoseExercise.plank,
      );
      expect(
        PoseExerciseSupport.forExercise(exercise('ex_hammer', 'Curls marteau')),
        SupportedPoseExercise.curl,
      );
      expect(
        PoseExerciseSupport.forExercise(
          exercise('ex_smith', 'Squat à la machine Smith'),
        ),
        SupportedPoseExercise.squat,
      );
      expect(
        PoseExerciseSupport.forExercise(
          exercise('ex_ball_leg_curl', 'Ball Leg Curl'),
        ),
        isNull,
      );
      expect(PoseExerciseSpec.all, hasLength(6));
    });

    test('computes a right angle from three points', () {
      expect(
        PoseAnalysisEngine.jointAngle(
          const PoseLandmarkPoint(x: 0, y: 1, confidence: 1),
          const PoseLandmarkPoint(x: 0, y: 0, confidence: 1),
          const PoseLandmarkPoint(x: 1, y: 0, confidence: 1),
        ),
        90,
      );
    });

    test('counts a push-up with amplitude, quality and no weak errors', () {
      final engine = PoseAnalysisEngine(SupportedPoseExercise.pushUp);
      final start = DateTime(2026, 1, 1);
      var step = 0;
      void frame(double angle, {double alignment = 172}) {
        engine.processAngle(
          angle,
          confidence: 0.92,
          timestamp: start.add(Duration(milliseconds: step * 300)),
          alignmentDegrees: alignment,
        );
        step++;
      }

      for (var i = 0; i < 5; i++) {
        frame(170);
      }
      for (var i = 0; i < 4; i++) {
        frame(90);
      }
      for (var i = 0; i < 4; i++) {
        frame(170);
      }

      expect(engine.repetitions, 1);
      expect(engine.incompleteAttempts, 0);
      expect(engine.reps.single.amplitudeDegrees, greaterThan(70));
      expect(engine.meanRepAmplitudeDegrees, greaterThan(70));
      expect(engine.estimatedQualityScore, isNotNull);
      expect(engine.estimatedQualityScore!, greaterThanOrEqualTo(85));
      expect(engine.qualityLabel, isNotNull);
      expect(engine.detectedErrors, isEmpty);
    });

    test('never fabricates a quality score when no repetition completes', () {
      final engine = PoseAnalysisEngine(SupportedPoseExercise.squat);
      for (var i = 0; i < 5; i++) {
        engine.processAngle(170, confidence: 0.9);
      }
      for (var i = 0; i < 3; i++) {
        engine.processAngle(120, confidence: 0.9);
      }
      for (var i = 0; i < 4; i++) {
        engine.processAngle(160, confidence: 0.9);
      }

      expect(engine.repetitions, 0);
      expect(engine.incompleteAttempts, greaterThan(0));
      expect(engine.estimatedQualityScore, isNull);
      expect(engine.qualityLabel, isNull);
      expect(
        engine.detectedErrors.map((error) => error.code),
        contains('amplitude_insuffisante'),
      );
    });

    test('accumulates plank hold time only for aligned valid frames', () {
      final engine = PoseAnalysisEngine(SupportedPoseExercise.plank);
      final start = DateTime(2026, 1, 1);
      for (var i = 0; i < 7; i++) {
        engine.processAngle(
          90,
          confidence: 0.9,
          timestamp: start.add(Duration(milliseconds: i * 500)),
          alignmentDegrees: 172,
        );
      }
      expect(engine.holdSeconds, closeTo(1.0, 0.001));
      expect(engine.repetitions, 0);
      expect(engine.estimatedQualityScore, isNotNull);
      expect(engine.estimatedQualityScore!, greaterThan(70));
      expect(engine.detectedErrors, isEmpty);

      final poor = PoseAnalysisEngine(SupportedPoseExercise.plank);
      for (var i = 0; i < 8; i++) {
        poor.processAngle(
          90,
          confidence: 0.9,
          timestamp: start.add(Duration(milliseconds: i * 500)),
          alignmentDegrees: 148,
        );
      }
      expect(poor.holdSeconds, 0);
      expect(poor.estimatedQualityScore, isNull);
      expect(
        poor.detectedErrors.map((error) => error.code),
        contains('alignement_hanches'),
      );
    });

    test('detects shoulder press lumbar compensation and lunge torso lean', () {
      final press = PoseAnalysisEngine(SupportedPoseExercise.shoulderPress);
      final start = DateTime(2026, 1, 1);
      for (var i = 0; i < 6; i++) {
        press.processAngle(
          150,
          confidence: 0.9,
          timestamp: start.add(Duration(milliseconds: i * 300)),
          alignmentDegrees: 170,
        );
      }
      // Directly shape posture history through landmarks where torso angle is low.
      for (var i = 0; i < 4; i++) {
        press.processLandmarks(
          {
            'leftShoulder': {'x': 0.45, 'y': 0.4, 'confidence': 0.9},
            'leftElbow': {'x': 0.55, 'y': 0.45, 'confidence': 0.9},
            'leftWrist': {'x': 0.65, 'y': 0.4, 'confidence': 0.9},
            'leftHip': {'x': 0.6, 'y': 0.3, 'confidence': 0.9},
            'leftKnee': {'x': 0.45, 'y': 0.2, 'confidence': 0.9},
            'leftAnkle': {'x': 0.35, 'y': 0.1, 'confidence': 0.9},
          },
          timestamp: start.add(Duration(milliseconds: 2000 + i * 300)),
        );
      }
      expect(
        press.detectedErrors.map((error) => error.code),
        contains('compensation_lombaire'),
      );

      final lunge = PoseAnalysisEngine(SupportedPoseExercise.lunge);
      for (var i = 0; i < 4; i++) {
        lunge.processLandmarks(
          {
            'leftShoulder': {'x': 0.45, 'y': 0.4, 'confidence': 0.9},
            'leftHip': {'x': 0.6, 'y': 0.3, 'confidence': 0.9},
            'leftKnee': {'x': 0.45, 'y': 0.2, 'confidence': 0.9},
            'leftAnkle': {'x': 0.35, 'y': 0.1, 'confidence': 0.9},
          },
          timestamp: start.add(Duration(milliseconds: i * 300)),
        );
      }
      expect(
        lunge.detectedErrors.map((error) => error.code),
        contains('tronc_incline'),
      );
    });
  });
}
