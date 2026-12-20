import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

/// Modèle d'une entrée dans la file d'attente hors ligne.
class OfflineQueueEntry {
  final String id;
  final String type; // 'calories' ou 'ask_gym'
  final String payload; // JSON sérialisé
  final DateTime createdAt;
  String status; // 'pending', 'processing', 'done', 'error'

  OfflineQueueEntry({
    required this.id,
    required this.type,
    required this.payload,
    required this.createdAt,
    this.status = 'pending',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type,
        'payload': payload,
        'createdAt': createdAt.toIso8601String(),
        'status': status,
      };

  factory OfflineQueueEntry.fromMap(Map<String, dynamic> m) =>
      OfflineQueueEntry(
        id: m['id'] as String,
        type: m['type'] as String,
        payload: m['payload'] as String,
        createdAt: DateTime.parse(m['createdAt'] as String),
        status: m['status'] as String,
      );
}

/// Service de file d'attente pour les requêtes IA en mode hors ligne.
class OfflineQueueService {
  static final OfflineQueueService _instance = OfflineQueueService._internal();
  factory OfflineQueueService() => _instance;
  OfflineQueueService._internal();

  static const String _table = 'offline_queue';
  Database? _db;

  Future<Database> get _database async {
    if (_db != null) return _db!;
    final String path = kIsWeb
        ? 'sport_energy_queue.db'
        : join(await getDatabasesPath(), 'sport_energy_queue.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_table (
            id TEXT PRIMARY KEY,
            type TEXT NOT NULL,
            payload TEXT NOT NULL,
            createdAt TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'pending'
          )
        ''');
      },
    );
    return _db!;
  }

  Future<void> enqueue(OfflineQueueEntry entry) async {
    final db = await _database;
    await db.insert(_table, entry.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
    debugPrint('[OfflineQueue] Enqueued: ${entry.type} (${entry.id})');
  }

  Future<List<OfflineQueueEntry>> getPending() async {
    final db = await _database;
    final maps = await db.query(_table,
        where: 'status = ?', whereArgs: ['pending'], orderBy: 'createdAt ASC');
    return maps.map(OfflineQueueEntry.fromMap).toList();
  }

  Future<void> updateStatus(String id, String status) async {
    final db = await _database;
    await db.update(_table, {'status': status},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearDone() async {
    final db = await _database;
    await db.delete(_table, where: 'status = ?', whereArgs: ['done']);
  }

  Future<int> pendingCount() async {
    final db = await _database;
    final result = await db.rawQuery(
        'SELECT COUNT(*) as c FROM $_table WHERE status = ?', ['pending']);
    return result.first['c'] as int? ?? 0;
  }
}
