import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/services/camera_height_calibration.dart';

void main() {
  test(
    'calculates a height and pointing interval from a known-size reference',
    () {
      final estimate = CameraHeightCalibration.estimate(
        referenceTopY: 100,
        referenceBottomY: 600,
        subjectTopY: 80,
        subjectBottomY: 930,
      );

      expect(estimate, isNotNull);
      expect(estimate!.heightCm, 170);
      expect(estimate.lowerBoundCm, lessThan(estimate.heightCm));
      expect(estimate.upperBoundCm, greaterThan(estimate.heightCm));
    },
  );

  test('rejects reversed or too-short calibration spans', () {
    expect(
      CameraHeightCalibration.estimate(
        referenceTopY: 600,
        referenceBottomY: 100,
        subjectTopY: 80,
        subjectBottomY: 930,
      ),
      isNull,
    );
    expect(
      CameraHeightCalibration.estimate(
        referenceTopY: 100,
        referenceBottomY: 104,
        subjectTopY: 80,
        subjectBottomY: 930,
      ),
      isNull,
    );
  });

  test('rejects estimates outside validated height bounds', () {
    expect(
      CameraHeightCalibration.estimate(
        referenceTopY: 100,
        referenceBottomY: 500,
        subjectTopY: 80,
        subjectBottomY: 1280,
      ),
      isNull,
    );
  });
}
