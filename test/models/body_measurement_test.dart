import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/models/body_measurement.dart';

void main() {
  group('BodyMeasurement', () {
    test(
      'parses French decimal separators and calculates BMI deterministically',
      () {
        final height = BodyMeasurement.parseLocalizedNumber('175,5');
        final weight = BodyMeasurement.parseLocalizedNumber('70,25');

        expect(height, 175.5);
        expect(weight, 70.25);
        expect(
          BodyMeasurement.calculateBmi(heightCm: height, weightKg: weight),
          closeTo(22.8, 0.1),
        );
      },
    );

    test('rejects invalid and non-finite measurements', () {
      expect(
        BodyMeasurement.validate(heightCm: double.nan, weightKg: 70),
        isNotNull,
      );
      expect(
        BodyMeasurement.calculateBmi(heightCm: 175, weightKg: double.infinity),
        isNull,
      );
    });

    test('only supplies adult BMI categories for a known adult age', () {
      expect(BodyMeasurement.adultBmiCategory(bmi: 22, ageYears: null), isNull);
      expect(BodyMeasurement.adultBmiCategory(bmi: 22, ageYears: 17), isNull);
      expect(BodyMeasurement.adultBmiCategory(bmi: 22, ageYears: 18), 'Normal');
    });

    test('flags likely unit mistakes for user confirmation', () {
      expect(
        BodyMeasurement.needsUnitConfirmation(heightCm: 175, weightKg: 70),
        isFalse,
      );
      expect(
        BodyMeasurement.needsUnitConfirmation(heightCm: 17.5, weightKg: 70),
        isTrue,
      );
    });
  });
}
