import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/providers/coach_program_provider.dart';

void main() {
  group('CoachProgramProvider', () {
    test('instantiation sans crash', () {
      final provider = CoachProgramProvider();
      expect(provider, isNotNull);
    });
  });
}
