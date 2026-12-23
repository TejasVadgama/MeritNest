import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meritnest/data/firebase/firestore_mappers.dart';
import 'package:meritnest/data/memory/local_demo_data.dart';
import 'package:meritnest/data/sqlite/meritnest_database.dart';
import 'package:meritnest/data/sync/sync_engine.dart';
import 'package:meritnest/domain/enums/record_enums.dart';
import 'package:meritnest/domain/enums/user_role.dart';
import 'package:meritnest/domain/models/app_user.dart';
import 'package:meritnest/domain/models/homework_item.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;

  late Directory tempDir;
  late String dbPath;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meritnest_audit_test_');
    dbPath = p.join(tempDir.path, 'meritnest_local.db');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('Pre-GitHub Audit Regression Tests', () {
    test('AppUser.linkedClassIds and public signup whitelist round-trip cleanly',
        () {
      const publicStudent = AppUser(
        id: 'uid-new',
        displayName: 'New Student',
        email: 'new@student.edu',
        role: UserRole.student,
      );
      final map = FirestoreMappers.userToMap(publicStudent);
      expect(map.keys.toSet(), {
        'id',
        'displayName',
        'email',
        'role',
        'authorizedClassIds',
        'authorizedStudentIds',
        'linkedStudentIds',
        'linkedClassIds',
        'selfStudentId',
      });
      expect(map['role'], 'student');
      expect(map['selfStudentId'], isNull);
      expect((map['authorizedClassIds'] as List), isEmpty);
      expect((map['linkedClassIds'] as List), isEmpty);

      const parent = AppUser(
        id: 'uid-parent',
        displayName: 'Parent',
        email: 'parent@school.edu',
        role: UserRole.parent,
        linkedStudentIds: {'STU-1'},
        linkedClassIds: {'cls-10a'},
      );
      final restored = FirestoreMappers.userFromMap(
        parent.id,
        FirestoreMappers.userToMap(parent),
      );
      expect(restored.linkedClassIds, {'cls-10a'});
      expect(restored.linkedStudentIds, {'STU-1'});
    });

    test('HomeworkSubmission preserves classId for teacher class rules', () {
      final sub = HomeworkSubmission(
        id: 'sub-1',
        homeworkId: 'hw-1',
        studentId: 'STU-1',
        classId: 'cls-10a',
        status: HomeworkStatus.submitted,
        submissionText: 'Completed work',
      );
      final restored = FirestoreMappers.submissionFromMap(
        sub.id,
        FirestoreMappers.submissionToMap(sub),
      );
      expect(restored.classId, 'cls-10a');
      expect(restored.status, HomeworkStatus.submitted);
      expect(restored.feedback, '');
    });

    test('bidirectional synchronize offline preserves queue & excludes demo',
        () async {
      final db = await MeritNestDatabase.open(
        databasePath: dbPath,
        factory: factory,
      );
      final engine = SyncEngine(database: db);

      await engine.enqueue(
        collectionName: 'students',
        documentId: 'STU-DEMO-X',
        payload: {'id': 'STU-DEMO-X', 'isDemoData': true},
      );
      await engine.enqueue(
        collectionName: 'students',
        documentId: 'STU-REAL-X',
        payload: {'id': 'STU-REAL-X', 'isDemoData': false},
      );

      final res = await engine.synchronize(LocalDemoData.demoAdmin);
      expect(res.uploaded, 0);
      expect(res.downloaded, 0);
      expect(engine.state, SyncState.offline);
      expect(engine.pendingCount, 1);
      expect((await engine.pendingItems()).single.documentId, 'STU-REAL-X');

      await db.close();
    });
  });
}
