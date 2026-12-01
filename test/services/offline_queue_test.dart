import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/services/offline_queue_service.dart';

void main() {
  group('OfflineQueueEntry', () {
    test('toMap et fromMap round-trip', () {
      final entry = OfflineQueueEntry(
        id: 'test-id',
        type: 'calories',
        payload: '{"dishes":[]}',
        createdAt: DateTime(2026, 12, 1),
      );
      final map = entry.toMap();
      final restored = OfflineQueueEntry.fromMap(map);
      expect(restored.id, entry.id);
      expect(restored.type, entry.type);
      expect(restored.payload, entry.payload);
      expect(restored.status, 'pending');
    });
  });
}
