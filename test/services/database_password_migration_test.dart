import 'package:bcrypt/bcrypt.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/services/database_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('upgrading a v11 database preserves existing password hashes', () async {
    final adminHash = BCrypt.hashpw('admin-pass', BCrypt.gensalt());
    final athleteHash = BCrypt.hashpw('athlete-pass', BCrypt.gensalt());
    final db = await openDatabase(
      inMemoryDatabasePath,
      singleInstance: false,
      version: 11,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users(
            idUtilisateur TEXT PRIMARY KEY,
            motDePasse TEXT NOT NULL
          )
        ''');
        await db.insert('users', {
          'idUtilisateur': 'admin-uuid',
          'motDePasse': adminHash,
        });
        await db.insert('users', {
          'idUtilisateur': 'athlete-1',
          'motDePasse': athleteHash,
        });
      },
    );

    try {
      await DatabaseHelper().upgradeDatabase(db, 11, 13);

      final users = await db.query('users', orderBy: 'idUtilisateur');
      expect(
        BCrypt.checkpw('admin-pass', users[0]['motDePasse']! as String),
        isTrue,
      );
      expect(
        BCrypt.checkpw('athlete-pass', users[1]['motDePasse']! as String),
        isTrue,
      );
    } finally {
      await db.close();
    }
  });
}
