class BodyMeasurement {
  static const double minimumHeightCm = 50;
  static const double maximumHeightCm = 280;
  static const double minimumWeightKg = 2;
  static const double maximumWeightKg = 650;
  static const int minimumAgeYears = 5;
  static const int maximumAgeYears = 120;
  static const String manualSource = 'manual';
  static const String manualCorrectionSource = 'manual_correction';
  static const String cameraEstimateSource = 'camera_estimate_confirmed';

  static double? parseLocalizedNumber(String value) {
    final normalized = value.trim().replaceAll(' ', '').replaceAll(',', '.');
    return normalized.isEmpty ? null : double.tryParse(normalized);
  }

  static String? validate({
    required double? heightCm,
    required double? weightKg,
    int? ageYears,
  }) {
    if (heightCm != null &&
        (!heightCm.isFinite ||
            heightCm < minimumHeightCm ||
            heightCm > maximumHeightCm)) {
      return 'La taille doit être comprise entre 50 et 280 cm.';
    }
    if (weightKg != null &&
        (!weightKg.isFinite ||
            weightKg < minimumWeightKg ||
            weightKg > maximumWeightKg)) {
      return 'Le poids doit être compris entre 2 et 650 kg.';
    }
    if (ageYears != null &&
        (ageYears < minimumAgeYears || ageYears > maximumAgeYears)) {
      return 'L’âge doit être compris entre 5 et 120 ans.';
    }
    return null;
  }

  static double? calculateBmi({
    required double? heightCm,
    required double? weightKg,
  }) {
    if (heightCm == null || weightKg == null) return null;
    if (validate(heightCm: heightCm, weightKg: weightKg) != null) return null;
    final heightM = heightCm / 100;
    return weightKg / (heightM * heightM);
  }

  static String? adultBmiCategory({
    required double? bmi,
    required int? ageYears,
  }) {
    if (bmi == null || ageYears == null || ageYears < 18) return null;
    if (bmi < 18.5) return 'Sous-poids';
    if (bmi < 25) return 'Normal';
    if (bmi < 30) return 'Surpoids';
    return 'Obésité';
  }

  static bool needsUnitConfirmation({
    required double heightCm,
    required double weightKg,
  }) {
    return heightCm < 100 || heightCm > 230 || weightKg < 25 || weightKg > 300;
  }
}
