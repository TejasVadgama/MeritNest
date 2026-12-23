import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../domain/models/academic_result.dart';
import '../../domain/models/announcement.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/attendance_record.dart';
import '../../domain/models/classification_config.dart';
import '../../domain/models/faculty_evaluation.dart';
import '../../domain/models/fee_record.dart';
import '../../domain/models/homework_item.dart';
import '../../domain/models/student_profile.dart';
import '../firebase/firestore_mappers.dart';
import 'meritnest_database.dart';

/// Hydrated snapshot loaded from SQLite at startup.
class PersistedSnapshot {
  const PersistedSnapshot({
    this.users = const [],
    this.students = const [],
    this.attendance = const [],
    this.homework = const [],
    this.submissions = const [],
    this.results = const [],
    this.fees = const [],
    this.evaluations = const [],
    this.activePolicy,
    this.policyHistory = const [],
    this.announcements = const [],
    this.demoDataLoaded = false,
  });

  final List<AppUser> users;
  final List<StudentProfile> students;
  final List<AttendanceRecord> attendance;
  final List<HomeworkItem> homework;
  final List<HomeworkSubmission> submissions;
  final List<AcademicResult> results;
  final List<FeeRecord> fees;
  final List<FacultyEvaluation> evaluations;
  final ClassificationConfig? activePolicy;
  final List<ClassificationConfig> policyHistory;
  final List<Announcement> announcements;
  final bool demoDataLoaded;
}

/// Durable SQLite persistence adapter reusing [FirestoreMappers] so domain
/// serialization remains single-source-of-truth across local and cloud modes.
class SqliteLocalStore {
  SqliteLocalStore(this.database);

  final MeritNestDatabase database;
  Database get _db => database.raw;

  Map<String, Object?> _decodeMap(String raw) =>
      Map<String, Object?>.from(jsonDecode(raw) as Map);

  Future<PersistedSnapshot> loadAll() async {
    final metaRows = await _db.query(
      'app_meta',
      where: 'key = ?',
      whereArgs: const ['demo_data_loaded'],
    );
    final demoLoaded =
        metaRows.isNotEmpty && metaRows.first['value'] == 'true';

    final userRows = await _db.query('users');
    final studentRows = await _db.query('students');
    final attRows = await _db.query('attendance');
    final hwRows = await _db.query('homework');
    final subRows = await _db.query('homework_submissions');
    final resultRows = await _db.query('results');
    final feeRows = await _db.query('fees');
    final evalRows = await _db.query('evaluations');
    final policyRows = await _db.query(
      'classification_policy',
      where: 'id = ?',
      whereArgs: const ['active'],
    );
    final policyHistoryRows = await _db.query(
      'classification_policy_history',
      orderBy: 'policy_version DESC',
    );
    final annRows = await _db.query('announcements');

    return PersistedSnapshot(
      users: userRows
          .map(
            (r) => FirestoreMappers.userFromMap(
              r['id'] as String,
              _decodeMap(r['payload_json'] as String),
            ),
          )
          .toList(),
      students: studentRows
          .map(
            (r) => FirestoreMappers.studentFromMap(
              r['id'] as String,
              _decodeMap(r['payload_json'] as String),
            ),
          )
          .toList(),
      attendance: attRows
          .map(
            (r) => FirestoreMappers.attendanceFromMap(
              r['id'] as String,
              _decodeMap(r['payload_json'] as String),
            ),
          )
          .toList(),
      homework: hwRows
          .map(
            (r) => FirestoreMappers.homeworkFromMap(
              r['id'] as String,
              _decodeMap(r['payload_json'] as String),
            ),
          )
          .toList(),
      submissions: subRows
          .map(
            (r) => FirestoreMappers.submissionFromMap(
              r['id'] as String,
              _decodeMap(r['payload_json'] as String),
            ),
          )
          .toList(),
      results: resultRows
          .map(
            (r) => FirestoreMappers.resultFromMap(
              r['id'] as String,
              _decodeMap(r['payload_json'] as String),
            ),
          )
          .toList(),
      fees: feeRows
          .map(
            (r) => FirestoreMappers.feeFromMap(
              r['id'] as String,
              _decodeMap(r['payload_json'] as String),
            ),
          )
          .toList(),
      evaluations: evalRows
          .map(
            (r) => FirestoreMappers.evaluationFromMap(
              r['id'] as String,
              _decodeMap(r['payload_json'] as String),
            ),
          )
          .toList(),
      activePolicy: policyRows.isEmpty
          ? null
          : FirestoreMappers.classificationConfigFromMap(
              _decodeMap(policyRows.first['payload_json'] as String),
            ),
      policyHistory: policyHistoryRows
          .map(
            (r) => FirestoreMappers.classificationConfigFromMap(
              _decodeMap(r['payload_json'] as String),
            ),
          )
          .toList(),
      announcements: annRows
          .map(
            (r) => FirestoreMappers.announcementFromMap(
              r['id'] as String,
              _decodeMap(r['payload_json'] as String),
            ),
          )
          .toList(),
      demoDataLoaded: demoLoaded,
    );
  }

  Future<void> setDemoDataLoaded(bool value) async {
    await _db.insert(
      'app_meta',
      {'key': 'demo_data_loaded', 'value': value ? 'true' : 'false'},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertUser(AppUser u) async {
    await _db.insert(
      'users',
      {
        'id': u.id,
        'role': u.role.name,
        'email': u.email,
        'payload_json': jsonEncode(FirestoreMappers.userToMap(u)),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertStudent(
    StudentProfile s, {
    ConflictAlgorithm conflictAlgorithm = ConflictAlgorithm.replace,
  }) async {
    await _db.insert(
      'students',
      {
        'id': s.id,
        'enrollment_number': s.enrollmentNumber,
        'class_id': s.classId,
        'section': s.section,
        'is_active': s.isActive ? 1 : 0,
        'is_demo_data': s.isDemoData ? 1 : 0,
        'payload_json': jsonEncode(FirestoreMappers.studentToMap(s)),
      },
      conflictAlgorithm: conflictAlgorithm,
    );
  }

  Future<void> upsertAttendance(
    AttendanceRecord a, {
    ConflictAlgorithm conflictAlgorithm = ConflictAlgorithm.replace,
  }) async {
    await _db.insert(
      'attendance',
      {
        'id': a.id,
        'student_id': a.studentId,
        'class_id': a.classId,
        'date_key': a.dateKey,
        'duplicate_key': a.duplicateKey,
        'status': a.status.name,
        'is_demo_data': a.isDemoData ? 1 : 0,
        'payload_json': jsonEncode(FirestoreMappers.attendanceToMap(a)),
      },
      conflictAlgorithm: conflictAlgorithm,
    );
  }

  Future<void> upsertHomework(
    HomeworkItem h, {
    ConflictAlgorithm conflictAlgorithm = ConflictAlgorithm.replace,
  }) async {
    await _db.insert(
      'homework',
      {
        'id': h.id,
        'class_id': h.classId,
        'is_published': h.isPublished ? 1 : 0,
        'is_demo_data': h.isDemoData ? 1 : 0,
        'payload_json': jsonEncode(FirestoreMappers.homeworkToMap(h)),
      },
      conflictAlgorithm: conflictAlgorithm,
    );
  }

  Future<void> upsertSubmission(HomeworkSubmission s) async {
    await _db.insert(
      'homework_submissions',
      {
        'id': s.id,
        'homework_id': s.homeworkId,
        'student_id': s.studentId,
        'status': s.status.name,
        'is_demo_data': s.isDemoData ? 1 : 0,
        'payload_json': jsonEncode(FirestoreMappers.submissionToMap(s)),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertResult(
    AcademicResult r, {
    ConflictAlgorithm conflictAlgorithm = ConflictAlgorithm.replace,
  }) async {
    await _db.insert(
      'results',
      {
        'id': r.id,
        'student_id': r.studentId,
        'class_id': r.classId,
        'term': r.term,
        'subject': r.subject,
        'is_demo_data': r.isDemoData ? 1 : 0,
        'payload_json': jsonEncode(FirestoreMappers.resultToMap(r)),
      },
      conflictAlgorithm: conflictAlgorithm,
    );
  }

  Future<void> upsertFee(
    FeeRecord f, {
    ConflictAlgorithm conflictAlgorithm = ConflictAlgorithm.replace,
  }) async {
    await _db.insert(
      'fees',
      {
        'id': f.id,
        'student_id': f.studentId,
        'status': f.status.name,
        'is_demo_data': f.isDemoData ? 1 : 0,
        'payload_json': jsonEncode(FirestoreMappers.feeToMap(f)),
      },
      conflictAlgorithm: conflictAlgorithm,
    );
  }

  Future<void> upsertEvaluation(
    FacultyEvaluation e, {
    ConflictAlgorithm conflictAlgorithm = ConflictAlgorithm.replace,
  }) async {
    await _db.insert(
      'evaluations',
      {
        'id': e.id,
        'student_id': e.studentId,
        'class_id': e.classId,
        'term': e.term,
        'status': e.status.name,
        'applied_policy_version': e.appliedPolicyVersion,
        'is_demo_data': e.isDemoData ? 1 : 0,
        'payload_json': jsonEncode(FirestoreMappers.evaluationToMap(e)),
      },
      conflictAlgorithm: conflictAlgorithm,
    );
  }

  Future<void> savePolicyVersion(ClassificationConfig config) async {
    final encoded =
        jsonEncode(FirestoreMappers.classificationConfigToMap(config));
    await database.runTransaction((txn) async {
      await txn.insert(
        'classification_policy',
        {
          'id': 'active',
          'policy_version': config.policyVersion,
          'is_approved': config.isApproved ? 1 : 0,
          'payload_json': encoded,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'classification_policy_history',
        {
          'policy_version': config.policyVersion,
          'is_approved': config.isApproved ? 1 : 0,
          'saved_at': DateTime.now().toUtc().toIso8601String(),
          'payload_json': encoded,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<void> upsertAnnouncement(
    Announcement a, {
    ConflictAlgorithm conflictAlgorithm = ConflictAlgorithm.replace,
  }) async {
    await _db.insert(
      'announcements',
      {
        'id': a.id,
        'is_published': a.isPublished ? 1 : 0,
        'is_archived': a.isArchived ? 1 : 0,
        'is_pinned': a.isPinned ? 1 : 0,
        'is_demo_data': a.isDemoData ? 1 : 0,
        'payload_json': jsonEncode(FirestoreMappers.announcementToMap(a)),
      },
      conflictAlgorithm: conflictAlgorithm,
    );
  }

  Future<void> resetAll() => database.resetAllTables();
}
