import '../models/body_measurement.dart';

class CameraHeightEstimate {
  final double heightCm;
  final double lowerBoundCm;
  final double upperBoundCm;

  const CameraHeightEstimate({
    required this.heightCm,
    required this.lowerBoundCm,
    required this.upperBoundCm,
  });
}

class CameraHeightCalibration {
  static const double referenceHeightCm = 100;
  static const double pointingUncertaintyPx = 2;

  static CameraHeightEstimate? estimate({
    required double referenceTopY,
    required double referenceBottomY,
    required double subjectTopY,
    required double subjectBottomY,
  }) {
    final referenceSpan = referenceBottomY - referenceTopY;
    final subjectSpan = subjectBottomY - subjectTopY;
    final spanUncertainty = pointingUncertaintyPx * 2;
    if (!referenceSpan.isFinite ||
        !subjectSpan.isFinite ||
        referenceSpan <= spanUncertainty ||
        subjectSpan <= 0) {
      return null;
    }

    final lowerBound =
        (referenceHeightCm *
                (subjectSpan - spanUncertainty).clamp(0, double.infinity) /
                (referenceSpan + spanUncertainty))
            .toDouble();
    final upperBound =
        referenceHeightCm *
        (subjectSpan + spanUncertainty) /
        (referenceSpan - spanUncertainty);
    final height = referenceHeightCm * subjectSpan / referenceSpan;
    if (BodyMeasurement.validate(heightCm: height, weightKg: null) != null) {
      return null;
    }
    return CameraHeightEstimate(
      heightCm: height,
      lowerBoundCm: lowerBound,
      upperBoundCm: upperBound,
    );
  }
}
