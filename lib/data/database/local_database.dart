import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../core/config/app_config.dart';
import '../../core/errors/app_failure.dart';
import '../../core/security/key_manager.dart';
import 'schema.dart';

/// Encrypted SQLCipher database manager (ADR-002).
class LocalDatabase {
  LocalDatabase._(this._db);

  final Database _db;

  Database get raw => _db;

  /// Opens (or creates) the SQLCipher AES-256 encrypted database on device.
  static Future<LocalDatabase> openEncrypted({
    required KeyManager keyManager,
    String? customDirectory,
  }) async {
    try {
      final password = await keyManager.getOrCreateDatabaseKey();
      final dbDir = customDirectory ?? await getDatabasesPath();
      final dbPath = p.join(dbDir, AppConfig.databaseFileName);

      final db = await openDatabase(
        dbPath,
        password: password,
        version: AppConfig.databaseSchemaVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await runMigrations(db, 0, version);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          await runMigrations(db, oldVersion, newVersion);
        },
      );
      return LocalDatabase._(db);
    } on AppFailure {
      rethrow;
    } catch (e) {
      throw const AppFailure(
        code: FailureCode.databaseError,
        message: 'Could not open the encrypted local database.',
        recoveryHint:
            'Restart the app. If the problem persists, restore from a backup.',
      );
    }
  }

  /// Wraps an already-opened database (used with `sqflite_common_ffi` in tests).
  static LocalDatabase fromOpenDatabase(Database db) => LocalDatabase._(db);

  static Future<void> runMigrations(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 1 && newVersion >= 1) {
      final batch = db.batch();
      for (final stmt in DatabaseSchema.createV1Statements) {
        batch.execute(stmt);
      }
      await batch.commit(noResult: true);
    }
  }

  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) {
    return _db.transaction<T>(action);
  }

  Future<void> close() async {
    if (_db.isOpen) {
      await _db.close();
    }
  }

  /// Deletes the encrypted database file from disk (used by Delete All Data).
  static Future<void> deleteDatabaseFile({String? customDirectory}) async {
    final dbDir = customDirectory ?? await getDatabasesPath();
    final dbPath = p.join(dbDir, AppConfig.databaseFileName);
    await deleteDatabase(dbPath);
  }
}
