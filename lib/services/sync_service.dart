import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'ai_proxy_service.dart';
import 'offline_queue_service.dart';
import 'connectivity_service.dart';

/// Service de synchronisation : traite la file hors ligne quand
/// la connexion est rétablie.
class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal() {
    ConnectivityService().addListener(_onConnectivityChanged);
  }

  bool _isSyncing = false;

  /// Called by ConnectivityService (ChangeNotifier) — must be VoidCallback.
  void _onConnectivityChanged() {
    if (ConnectivityService().isOnline && !_isSyncing) {
      sync();
    }
  }

  /// Traite toutes les entrées en attente dans la file hors ligne.
  Future<int> sync() async {
    if (_isSyncing) return 0;
    _isSyncing = true;
    int processed = 0;

    try {
      final queue = OfflineQueueService();
      final entries = await queue.getPending();

      for (final entry in entries) {
        await queue.updateStatus(entry.id, 'processing');
        try {
          final ai = AiProxyService();
          if (entry.type == 'calories') {
            final data = jsonDecode(entry.payload) as Map<String, dynamic>;
            final dishes =
                List<Map<String, dynamic>>.from(data['dishes'] as List);
            await ai.calculateCalories(dishes);
          } else if (entry.type == 'ask_gym') {
            final data = jsonDecode(entry.payload) as Map<String, dynamic>;
            await ai.askGymQuestion(data['question'] as String);
          }
          await queue.updateStatus(entry.id, 'done');
          processed++;
        } catch (e) {
          debugPrint('[SyncService] Error processing ${entry.id}: $e');
          await queue.updateStatus(entry.id, 'error');
        }
      }
      await queue.clearDone();
    } finally {
      _isSyncing = false;
    }

    if (processed > 0) {
      debugPrint('[SyncService] Synced $processed entries');
    }
    return processed;
  }

  void dispose() {
    ConnectivityService().removeListener(_onConnectivityChanged);
  }
}
