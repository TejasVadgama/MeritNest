import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// SQLite database manager for MeritNest local persistence.
///
/// Manages schema creation, foreign-key enforcement, versioned migrations,
/// transactions, and safe explicit database resets.
class MeritNestDatabase {
  MeritNestDatabase._(this._db);

  static const String databaseFileName = 'meritnest_local.db';
  static const int currentSchemaVersion = 2;

  final Database _db;
  Database get raw => _db;

  bool get isOpen => _db.isOpen;

  /// Opens (or creates) the persistent MeritNest SQLite database.
  ///
  /// Pass [databasePath] or [factory] for isolated unit tests using
  /// `sqflite_common_ffi`.
  static Future<MeritNestDatabase> open({
    String? databasePath,
    DatabaseFactory? factory,
    int schemaVersion = currentSchemaVersion,
  }) async {
    final dbFactory = factory ?? databaseFactory;
    final resolvedPath = databasePath ??
        p.join(await dbFactory.getDatabasesPath(), databaseFileName);

    final db = await dbFactory.openDatabase(
      resolvedPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (database) async {
          await database.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    return MeritNestDatabase._(db);
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.transaction((txn) async {
      await txn.execute('''
        CREATE TABLE app_meta (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');

      await txn.execute('''
        CREATE TABLE users (
          id TEXT PRIMARY KEY,
          role TEXT NOT NULL,
          email TEXT NOT NULL,
          payload_json TEXT NOT NULL
        )
      ''');

      await txn.execute('''
        CREATE TABLE students (
          id TEXT PRIMARY KEY,
          enrollment_number TEXT NOT NULL UNIQUE,
          class_id TEXT NOT NULL,
          section TEXT NOT NULL,
          is_active INTEGER NOT NULL DEFAULT 1,
          is_demo_data INTEGER NOT NULL DEFAULT 0,
          payload_json TEXT NOT NULL
        )
      ''');

      await txn.execute('''
        CREATE TABLE attendance (
          id TEXT PRIMARY KEY,
          student_id TEXT NOT NULL,
          class_id TEXT NOT NULL,
          date_key TEXT NOT NULL,
          duplicate_key TEXT NOT NULL UNIQUE,
          status TEXT NOT NULL,
          is_demo_data INTEGER NOT NULL DEFAULT 0,
          payload_json TEXT NOT NULL
        )
      ''');

      await txn.execute('''
        CREATE TABLE homework (
          id TEXT PRIMARY KEY,
          class_id TEXT NOT NULL,
          is_published INTEGER NOT NULL DEFAULT 1,
          is_demo_data INTEGER NOT NULL DEFAULT 0,
          payload_json TEXT NOT NULL
        )
      ''');

      await txn.execute('''
        CREATE TABLE homework_submissions (
          id TEXT PRIMARY KEY,
          homework_id TEXT NOT NULL,
          student_id TEXT NOT NULL,
          status TEXT NOT NULL,
          is_demo_data INTEGER NOT NULL DEFAULT 0,
          payload_json TEXT NOT NULL,
          UNIQUE(homework_id, student_id),
          FOREIGN KEY (homework_id) REFERENCES homework(id) ON DELETE CASCADE
        )
      ''');

      await txn.execute('''
        CREATE TABLE results (
          id TEXT PRIMARY KEY,
          student_id TEXT NOT NULL,
          class_id TEXT NOT NULL,
          term TEXT NOT NULL,
          subject TEXT NOT NULL,
          is_demo_data INTEGER NOT NULL DEFAULT 0,
          payload_json TEXT NOT NULL
        )
      ''');

      await txn.execute('''
        CREATE TABLE fees (
          id TEXT PRIMARY KEY,
          student_id TEXT NOT NULL,
          status TEXT NOT NULL,
          is_demo_data INTEGER NOT NULL DEFAULT 0,
          payload_json TEXT NOT NULL
        )
      ''');

      await txn.execute('''
        CREATE TABLE evaluations (
          id TEXT PRIMARY KEY,
          student_id TEXT NOT NULL,
          class_id TEXT NOT NULL,
          term TEXT NOT NULL,
          status TEXT NOT NULL,
          applied_policy_version INTEGER,
          is_demo_data INTEGER NOT NULL DEFAULT 0,
          payload_json TEXT NOT NULL
        )
      ''');

      await txn.execute('''
        CREATE TABLE classification_policy (
          id TEXT PRIMARY KEY,
          policy_version INTEGER NOT NULL,
          is_approved INTEGER NOT NULL DEFAULT 0,
          payload_json TEXT NOT NULL
        )
      ''');

      await txn.execute('''
        CREATE TABLE classification_policy_history (
          policy_version INTEGER PRIMARY KEY,
          is_approved INTEGER NOT NULL DEFAULT 0,
          saved_at TEXT NOT NULL,
          payload_json TEXT NOT NULL
        )
      ''');

      await txn.execute('''
        CREATE TABLE announcements (
          id TEXT PRIMARY KEY,
          is_published INTEGER NOT NULL DEFAULT 1,
          is_archived INTEGER NOT NULL DEFAULT 0,
          is_pinned INTEGER NOT NULL DEFAULT 0,
          is_demo_data INTEGER NOT NULL DEFAULT 0,
          payload_json TEXT NOT NULL
        )
      ''');

      await txn.execute(
        'CREATE INDEX idx_students_class ON students(class_id)',
      );
      await txn.execute(
        'CREATE INDEX idx_attendance_class_date ON attendance(class_id, date_key)',
      );
      await txn.execute(
        'CREATE INDEX idx_evaluations_student ON evaluations(student_id)',
      );
      await txn.execute(
        'CREATE INDEX idx_results_student ON results(student_id)',
      );
      await txn.execute(
        'CREATE INDEX idx_fees_student ON fees(student_id)',
      );
      await txn.execute('''
        CREATE TABLE sync_queue (
          id TEXT PRIMARY KEY,
          collection_name TEXT NOT NULL,
          document_id TEXT NOT NULL,
          payload_json TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          attempts INTEGER NOT NULL DEFAULT 0,
          last_error TEXT,
          UNIQUE(collection_name, document_id)
        )
      ''');
    });
  }

  /// Versioned migration runner. Future schema changes add targeted
  /// `if (oldVersion < N)` blocks without dropping existing user data.
  static Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 1) {
      await _onCreate(db, newVersion);
      return;
    }
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS sync_queue (
          id TEXT PRIMARY KEY,
          collection_name TEXT NOT NULL,
          document_id TEXT NOT NULL,
          payload_json TEXT NOT NULL,
          updated_at TEXT NOT NULL,
          attempts INTEGER NOT NULL DEFAULT 0,
          last_error TEXT,
          UNIQUE(collection_name, document_id)
        )
      ''');
    }
  }

  Future<T> runTransaction<T>(
    Future<T> Function(Transaction txn) action,
  ) =>
      _db.transaction(action);

  /// Permanently removes all local records. Must only be invoked after explicit
  /// user confirmation.
  Future<void> resetAllTables() async {
    await _db.transaction((txn) async {
      await txn.delete('sync_queue');
      await txn.delete('homework_submissions');
      await txn.delete('homework');
      await txn.delete('attendance');
      await txn.delete('results');
      await txn.delete('fees');
      await txn.delete('evaluations');
      await txn.delete('classification_policy_history');
      await txn.delete('classification_policy');
      await txn.delete('announcements');
      await txn.delete('students');
      await txn.delete('users');
      await txn.delete('app_meta');
    });
  }

  Future<void> close() async {
    if (_db.isOpen) {
      await _db.close();
    }
  }
}
