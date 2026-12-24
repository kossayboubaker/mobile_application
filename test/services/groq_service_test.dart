import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/services/groq_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dev.fluttercommunity.plus/connectivity');
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
          if (call.method == 'check') return ['wifi'];
          return null;
        });
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('GroqService server proxy', () {
    test('instantiates without a client-side provider key', () {
      expect(GroqService(), isNotNull);
    });

    test(
      'does not fabricate a calorie result when the backend is absent',
      () async {
        final result = await GroqService().calculateCalories([
          {'name': 'meal', 'portionG': 100},
        ]);

        expect(result, contains('indisponible'));
        expect(result, isNot(contains('"total_kcal"')));
      },
    );

    test('does not fabricate an answer when the backend is absent', () async {
      final result = await GroqService().askGymQuestion('How do I train?');

      expect(result, contains('indisponible'));
    });
  });
}
