import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meritnest/app/app_controller.dart';
import 'package:meritnest/data/memory/local_demo_data.dart';
import 'package:meritnest/data/sqlite/meritnest_database.dart';
import 'package:meritnest/data/sqlite/sqlite_local_store.dart';
import 'package:meritnest/data/sync/sync_engine.dart';
import 'package:meritnest/domain/enums/record_enums.dart';
import 'package:meritnest/domain/enums/user_role.dart';
import 'package:meritnest/domain/models/academic_result.dart';
import 'package:meritnest/domain/models/announcement.dart';
import 'package:meritnest/domain/models/attendance_record.dart';
import 'package:meritnest/domain/models/fee_record.dart';
import 'package:meritnest/domain/models/student_profile.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;

  late Directory tempDir;
  late String dbPath;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meritnest_p6_test_');
    dbPath = p.join(tempDir.path, 'meritnest_local.db');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('Phase 6 — AppController Automatic Sync Queue Integration', () {
    test('automatically queues real mutations and excludes demo records',
        () async {
      final db = await MeritNestDatabase.open(
        databasePath: dbPath,
        factory: factory,
      );
      final syncEngine = SyncEngine(database: db);
      final controller = AppController(
        sqliteStore: SqliteLocalStore(db),
        syncEngine: syncEngine,
      );
      await controller.hydrateFromStore();
      await controller.enterLocalWorkspace(
        role: UserRole.adminHod,
        loadDemoRecords: true,
      );

      // Demo records MUST NOT enter sync_queue
      expect(await syncEngine.pendingItems(), isEmpty);

      // Real student creation MUST automatically enter sync_queue
      controller.addStudent(
        const StudentProfile(
          id: 'STU-CLOUD-01',
          fullName: 'Cloud Sync Student',
          enrollmentNumber: 'CLOUD-01',
          classId: 'cls-10a',
          className: 'Grade 10',
          section: 'A',
          isDemoData: false,
        ),
      );
      controller.recordAttendance(
        AttendanceRecord(
          id: 'ATT-CLOUD-01',
          studentId: 'STU-CLOUD-01',
          classId: 'cls-10a',
          date: DateTime(2026, 12, 23),
          status: AttendanceStatus.present,
          markedByUserId: LocalDemoData.demoAdmin.id,
          isDemoData: false,
        ),
      );
      controller.addResult(
        AcademicResult(
          id: 'RES-CLOUD-01',
          studentId: 'STU-CLOUD-01',
          classId: 'cls-10a',
          term: 'Term 1',
          subject: 'Math',
          marksObtained: 85,
          maxMarks: 100,
          recordedByUserId: LocalDemoData.demoAdmin.id,
          recordedAt: DateTime(2026, 12, 23),
          isDemoData: false,
        ),
      );
      controller.addFeeRecord(
        FeeRecord(
          id: 'FEE-CLOUD-01',
          studentId: 'STU-CLOUD-01',
          title: 'Term Fee',
          amountDue: 1000,
          amountPaid: 500,
          dueDate: DateTime(2026, 12, 31),
          status: FeeStatus.partial,
          isDemoData: false,
        ),
      );
      controller.publishAnnouncement(
        Announcement(
          id: 'ANN-CLOUD-01',
          title: 'Live Notice',
          body: 'Queued for cloud sync',
          authorUserId: LocalDemoData.demoAdmin.id,
          createdAt: DateTime(2026, 12, 23),
          isDemoData: false,
        ),
      );

      await controller.flushWrites();
      final pending = await syncEngine.pendingItems();
      expect(pending, hasLength(5));
      expect(
        pending.map((i) => i.collectionName).toSet(),
        containsAll({
          'students',
          'attendance',
          'results',
          'fees',
          'announcements',
        }),
      );

      // Sync without live Firestore client reports offline and keeps all 5 queued
      final res = await controller.syncNow();
      expect(res.uploaded, 0);
      expect(controller.syncState, SyncState.offline);
      expect(controller.pendingSyncCount, 5);

      await db.close();
    });
  });
}
