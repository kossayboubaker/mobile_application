import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/services/connectivity_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Stub the connectivity_plus method channel so no real platform call is made.
  const _channel = MethodChannel('dev.fluttercommunity.plus/connectivity');
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (MethodCall call) async {
      if (call.method == 'check') {
        return ['wifi'];
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  group('ConnectivityService', () {
    test('instantiation sans crash', () {
      final service = ConnectivityService();
      expect(service, isNotNull);
    });

    test('isOnline est un bool', () {
      final service = ConnectivityService();
      expect(service.isOnline, isA<bool>());
    });
  });
}
