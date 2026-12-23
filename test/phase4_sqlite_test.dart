import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meritnest/app/app_controller.dart';
import 'package:meritnest/data/memory/local_demo_data.dart';
import 'package:meritnest/data/memory/local_repositories.dart';
import 'package:meritnest/data/sqlite/meritnest_database.dart';
import 'package:meritnest/data/sqlite/sqlite_local_store.dart';
import 'package:meritnest/domain/enums/evaluation_enums.dart';
import 'package:meritnest/domain/enums/record_enums.dart';
import 'package:meritnest/domain/enums/user_role.dart';
import 'package:meritnest/domain/models/academic_result.dart';
import 'package:meritnest/domain/models/announcement.dart';
import 'package:meritnest/domain/models/app_user.dart';
import 'package:meritnest/domain/models/attendance_record.dart';
import 'package:meritnest/domain/models/classification_config.dart';
import 'package:meritnest/domain/models/faculty_evaluation.dart';
import 'package:meritnest/domain/models/fee_record.dart';
import 'package:meritnest/domain/models/homework_item.dart';
import 'package:meritnest/domain/models/student_profile.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;

  late Directory tempDir;
  late String dbPath;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meritnest_sqlite_test_');
    dbPath = p.join(tempDir.path, 'meritnest_local.db');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<MeritNestDatabase> openTestDb({int version = 1}) =>
      MeritNestDatabase.open(
        databasePath: dbPath,
        factory: factory,
        schemaVersion: version,
      );

  group('Phase 4 — SQLite Persistence & Durability', () {
    test('creates all 12 required schema tables', () async {
      final db = await openTestDb();
      final rows = await db.raw.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      final tables = rows.map((r) => r['name'] as String).toSet();

      expect(
        tables,
        containsAll({
          'app_meta',
          'users',
          'students',
          'attendance',
          'homework',
          'homework_submissions',
          'results',
          'fees',
          'evaluations',
          'classification_policy',
          'classification_policy_history',
          'announcements',
        }),
      );
      await db.close();
    });

    test('persists every module across database close and reopen', () async {
      // ---- Session 1: write real records across all modules ----
      var db = await openTestDb();
      var controller = AppController(sqliteStore: SqliteLocalStore(db));
      await controller.hydrateFromStore();
      await controller.enterLocalWorkspace(role: UserRole.adminHod);

      const student = StudentProfile(
        id: 'STU-REAL-01',
        fullName: 'Persisted Learner',
        enrollmentNumber: 'R-901',
        classId: 'cls-10a',
        className: 'Grade 10',
        section: 'A',
        guardianName: 'Guardian One',
        guardianRelationship: 'Parent',
      );
      controller.addStudent(student);

      controller.recordAttendance(
        AttendanceRecord(
          id: 'ATT-REAL-01',
          studentId: student.id,
          classId: student.classId,
          date: DateTime(2026, 12, 23),
          status: AttendanceStatus.present,
          markedByUserId: LocalDemoData.demoAdmin.id,
          subject: 'CPMAD',
        ),
      );

      final hw = HomeworkItem(
        id: 'HW-REAL-01',
        classId: student.classId,
        subject: 'CPMAD',
        title: 'Persistence Check Sheet',
        description: 'Verify SQLite round trip',
        dueDate: DateTime(2026, 12, 30),
        assignedByUserId: LocalDemoData.demoAdmin.id,
        createdAt: DateTime(2026, 12, 23),
      );
      controller.addHomework(hw);

      // Submit as student matching STU-REAL-01
      await controller.authRepository.signInLocalSession(
        LocalDemoData.demoStudent.copyWithStudentId(student.id),
      );
      controller.submitHomework(
        classId: student.classId,
        submission: HomeworkSubmission(
          id: 'SUB-REAL-01',
          homeworkId: hw.id,
          studentId: student.id,
          status: HomeworkStatus.submitted,
          submissionText: 'SQLite survived!',
        ),
      );

      await controller.enterLocalWorkspace(role: UserRole.adminHod);
      controller.addResult(
        AcademicResult(
          id: 'RES-REAL-01',
          studentId: student.id,
          classId: student.classId,
          term: 'Term 1',
          subject: 'CPMAD',
          marksObtained: 91,
          maxMarks: 100,
          recordedByUserId: LocalDemoData.demoAdmin.id,
          recordedAt: DateTime(2026, 12, 23),
        ),
      );

      controller.addFeeRecord(
        FeeRecord(
          id: 'FEE-REAL-01',
          studentId: student.id,
          title: 'Tuition',
          amountDue: 10000,
          amountPaid: 5000,
          dueDate: DateTime(2026, 12, 31),
          status: FeeStatus.partial,
        ),
      );

      controller.publishAnnouncement(
        Announcement(
          id: 'ANN-REAL-01',
          title: 'Persisted Notice',
          body: 'Should survive restart',
          authorUserId: LocalDemoData.demoAdmin.id,
          createdAt: DateTime(2026, 12, 23),
        ),
      );

      controller.updateClassificationConfig(
        const ClassificationConfig(
          policyName: 'Real Policy',
          isApproved: true,
          criteria: [
            EvaluationCriterion(id: 'c1', name: 'Core', maxScore: 100),
          ],
          requiredCriteriaIds: {'c1'},
          goldMinScore: 85,
          silverMinScore: 70,
          bronzeMinScore: 50,
        ),
      );

      controller.saveEvaluation(
        evaluation: FacultyEvaluation(
          id: 'EVAL-REAL-01',
          studentId: student.id,
          classId: student.classId,
          evaluatorUserId: LocalDemoData.demoAdmin.id,
          term: 'Term 1',
          createdAt: DateTime(2026, 12, 23),
          status: EvaluationStatus.completed,
          criteriaScores: const {'c1': 90},
          emojiFeedback: EmojiRating.excellent,
        ),
        isUpdate: false,
      );

      await controller.flushWrites();
      await db.close();

      // ---- Session 2: reopen completely fresh DB & controller ----
      db = await openTestDb();
      controller = AppController(sqliteStore: SqliteLocalStore(db));
      await controller.hydrateFromStore();
      await controller.enterLocalWorkspace(role: UserRole.adminHod);

      expect(
        controller.studentRepository.findById(
          LocalDemoData.demoAdmin,
          'STU-REAL-01',
        )?.fullName,
        'Persisted Learner',
      );
      expect(
        controller.attendanceRepository
            .listVisibleTo(LocalDemoData.demoAdmin),
        hasLength(1),
      );
      expect(
        controller.homeworkRepository
            .listItemsVisibleTo(LocalDemoData.demoAdmin),
        hasLength(1),
      );
      expect(
        controller.homeworkRepository
            .listSubmissionsFor(LocalDemoData.demoAdmin, 'HW-REAL-01'),
        hasLength(1),
      );
      expect(
        controller.resultRepository.listVisibleTo(LocalDemoData.demoAdmin),
        hasLength(1),
      );
      expect(
        controller.feeRepository.listVisibleTo(LocalDemoData.demoAdmin),
        hasLength(1),
      );
      expect(
        controller.announcementRepository
            .listVisibleTo(LocalDemoData.demoAdmin),
        hasLength(1),
      );
      expect(controller.evaluationRepository.config.isApproved, isTrue);
      expect(controller.evaluationRepository.policyHistory, hasLength(1));
      expect(
        controller.evaluationRepository
            .listVisibleTo(LocalDemoData.demoAdmin)
            .single
            .recordedTier,
        PerformanceTier.gold,
      );

      // RBAC preserved after hydration
      expect(
        controller.feeRepository.listVisibleTo(LocalDemoData.demoTeacher),
        isEmpty,
      );

      // Non-admin reset rejected
      await controller.enterLocalWorkspace(role: UserRole.teacherFaculty);
      expect(
        controller.resetLocalDatabase,
        throwsA(isA<AccessDeniedException>()),
      );

      await db.close();
    });

    test('demo data load is idempotent and preserves real user records',
        () async {
      var db = await openTestDb();
      var controller = AppController(sqliteStore: SqliteLocalStore(db));
      await controller.hydrateFromStore();
      await controller.enterLocalWorkspace(
        role: UserRole.adminHod,
        loadDemoRecords: true,
      );
      controller.addStudent(
        const StudentProfile(
          id: 'STU-USER-01',
          fullName: 'Real User Student',
          enrollmentNumber: 'USER-01',
          classId: 'cls-10a',
          className: 'Grade 10',
          section: 'A',
        ),
      );
      controller.loadDemoPreviewData(); // Second call must be a no-op
      await controller.flushWrites();
      await db.close();

      db = await openTestDb();
      controller = AppController(sqliteStore: SqliteLocalStore(db));
      await controller.hydrateFromStore();
      await controller.enterLocalWorkspace(
        role: UserRole.adminHod,
        loadDemoRecords: true,
      );

      expect(controller.isDemoDataLoaded, isTrue);
      expect(
        controller.studentRepository.listVisibleTo(LocalDemoData.demoAdmin),
        hasLength(5), // 4 demo + 1 real user student
      );
      await db.close();
    });

    test('database schema upgrade preserves existing records', () async {
      var db = await openTestDb(version: 1);
      final store = SqliteLocalStore(db);
      await store.upsertStudent(
        const StudentProfile(
          id: 'STU-MIG-01',
          fullName: 'Before Upgrade',
          enrollmentNumber: 'MIG-01',
          classId: 'cls-10a',
          className: 'Grade 10',
        ),
      );
      await db.close();

      db = await openTestDb(version: 2);
      final snapshot = await SqliteLocalStore(db).loadAll();
      expect(snapshot.students.single.id, 'STU-MIG-01');
      await db.close();
    });
  });
}

extension on AppUser {
  AppUser copyWithStudentId(String id) => AppUser(
        id: this.id,
        displayName: displayName,
        email: email,
        role: role,
        authorizedClassIds: authorizedClassIds,
        authorizedStudentIds: authorizedStudentIds,
        linkedStudentIds: linkedStudentIds,
        selfStudentId: id,
      );
}
