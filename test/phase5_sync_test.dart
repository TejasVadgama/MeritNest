import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meritnest/data/backend_config.dart';
import 'package:meritnest/data/firebase/firebase_bootstrap.dart';
import 'package:meritnest/data/memory/local_demo_data.dart';
import 'package:meritnest/data/sqlite/meritnest_database.dart';
import 'package:meritnest/data/sqlite/sqlite_local_store.dart';
import 'package:meritnest/data/sync/sync_engine.dart';
import 'package:meritnest/domain/models/student_profile.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;

  late Directory tempDir;
  late String dbPath;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meritnest_p5_test_');
    dbPath = p.join(tempDir.path, 'meritnest_local.db');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('Phase 5 — Firebase Configuration & Safe Bootstrap', () {
    test('targets confirmed Firebase project meritnest-77d0b on Android', () {
      expect(BackendConfig.isFirebaseConfigured, isTrue);
      expect(BackendConfig.projectId, 'meritnest-77d0b');
      expect(BackendConfig.androidPackageId, 'com.meritnest.app');
      expect(BackendConfig.firestoreRegion, 'asia-south1');
    });

    test('handles uninitialized host platform safely without throwing',
        () async {
      final result = await FirebaseBootstrap.initializeIfConfigured();
      // On Dart VM host tests without platform channel, fails gracefully.
      expect(result, isFalse);
      expect(FirebaseBootstrap.lastError, isNotNull);
    });
  });

  group('Phase 5 — SQLite <-> Firestore Sync Engine', () {
    test('never enqueues synthetic demo records for cloud upload', () async {
      final db = await MeritNestDatabase.open(
        databasePath: dbPath,
        factory: factory,
      );
      final engine = SyncEngine(database: db);

      final queued = await engine.enqueue(
        collectionName: 'students',
        documentId: 'STU-DEMO-001',
        payload: {'id': 'STU-DEMO-001', 'isDemoData': true},
      );
      expect(queued, isFalse);
      expect(await engine.pendingItems(), isEmpty);
      expect(engine.pendingCount, 0);
      await db.close();
    });

    test('persists queued real records across database close and reopen',
        () async {
      var db = await MeritNestDatabase.open(
        databasePath: dbPath,
        factory: factory,
      );
      var engine = SyncEngine(database: db);

      final queued = await engine.enqueue(
        collectionName: 'students',
        documentId: 'STU-REAL-99',
        payload: {
          'id': 'STU-REAL-99',
          'fullName': 'Real Sync Learner',
          'isDemoData': false,
        },
      );
      expect(queued, isTrue);
      expect(engine.pendingCount, 1);

      // Flush without Firestore client marks offline & preserves queue
      final offlineRes = await engine.flushQueue(user: LocalDemoData.demoAdmin);
      expect(offlineRes.uploaded, 0);
      expect(engine.state, SyncState.offline);
      await db.close();

      // Reopen fresh DB and verify pending item survived
      db = await MeritNestDatabase.open(
        databasePath: dbPath,
        factory: factory,
      );
      engine = SyncEngine(database: db);
      await engine.refreshPendingCount();
      expect(engine.pendingCount, 1);
      final items = await engine.pendingItems();
      expect(items.single.documentId, 'STU-REAL-99');
      await db.close();
    });

    test('conflict resolution preserves newer cloud record', () {
      final olderLocal = DateTime.utc(2026, 12, 23, 10, 0);
      final newerCloud = DateTime.utc(2026, 12, 23, 12, 0);
      expect(
        SyncEngine.resolveConflict(
          localUpdatedAt: olderLocal,
          cloudUpdatedAt: newerCloud,
        ),
        MergeDecision.applyCloud,
      );
      expect(
        SyncEngine.resolveConflict(
          localUpdatedAt: newerCloud,
          cloudUpdatedAt: olderLocal,
        ),
        MergeDecision.keepLocal,
      );
    });

    test('upgrades SQLite schema v1 to v2 adding sync_queue safely', () async {
      var db = await MeritNestDatabase.open(
        databasePath: dbPath,
        factory: factory,
        schemaVersion: 1,
      );
      await SqliteLocalStore(db).upsertStudent(
        const StudentProfile(
          id: 'STU-V1-01',
          fullName: 'V1 Student',
          enrollmentNumber: 'V1-01',
          classId: 'cls-10a',
          className: 'Grade 10',
        ),
      );
      await db.close();

      db = await MeritNestDatabase.open(
        databasePath: dbPath,
        factory: factory,
        schemaVersion: 2,
      );
      final snapshot = await SqliteLocalStore(db).loadAll();
      expect(snapshot.students.single.id, 'STU-V1-01');

      final engine = SyncEngine(database: db);
      await engine.refreshPendingCount();
      expect(engine.pendingCount, 0);
      await db.close();
    });
  });
}
