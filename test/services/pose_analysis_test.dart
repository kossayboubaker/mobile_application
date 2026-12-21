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
  });
}
