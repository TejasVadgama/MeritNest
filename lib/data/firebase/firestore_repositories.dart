import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/security/access_policy.dart';
import '../../domain/models/academic_result.dart';
import '../../domain/models/announcement.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/attendance_record.dart';
import '../../domain/models/classification_config.dart';
import '../../domain/models/faculty_evaluation.dart';
import '../../domain/models/fee_record.dart';
import '../../domain/models/homework_item.dart';
import '../../domain/models/student_profile.dart';
import '../memory/local_repositories.dart';
import 'firestore_mappers.dart';

/// Collection names used by MeritNest in Cloud Firestore.
abstract final class FirestoreCollections {
  static const users = 'users';
  static const students = 'students';
  static const attendance = 'attendance';
  static const homework = 'homework';
  static const submissions = 'homework_submissions';
  static const results = 'results';
  static const fees = 'fees';
  static const evaluations = 'evaluations';
  static const policyCurrent = 'classification_policy';
  static const policyHistory = 'classification_policy_history';
  static const announcements = 'announcements';
}

/// Splits a set into chunks of at most [maxChunk] (Firestore `whereIn` limit).
List<List<String>> _chunksOf(Set<String> items, {int maxChunk = 10}) {
  final list = items.toList();
  final chunks = <List<String>>[];
  for (var i = 0; i < list.length; i += maxChunk) {
    final end = (i + maxChunk < list.length) ? i + maxChunk : list.length;
    chunks.add(list.sublist(i, end));
  }
  return chunks;
}

/// Scoped Cloud Firestore repositories enforcing server-side rule alignment.
///
/// Non-admin queries NEVER scan entire collections.
class FirestoreStudentRepository {
  FirestoreStudentRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference<Map<String, Object?>> get _col =>
      _db.collection(FirestoreCollections.students);

  Future<List<StudentProfile>> fetchVisibleTo(
    AppUser user, {
    bool includeInactive = true,
  }) async {
    final byId = <String, StudentProfile>{};

    if (user.isAdmin) {
      final snap = await _col.get();
      for (final d in snap.docs) {
        byId[d.id] = FirestoreMappers.studentFromMap(d.id, d.data());
      }
    } else if (user.isTeacher) {
      for (final chunk in _chunksOf(user.authorizedClassIds)) {
        final snap = await _col.where('classId', whereIn: chunk).get();
        for (final d in snap.docs) {
          byId[d.id] = FirestoreMappers.studentFromMap(d.id, d.data());
        }
      }
      for (final sid in user.authorizedStudentIds) {
        if (byId.containsKey(sid)) continue;
        final doc = await _col.doc(sid).get();
        if (doc.exists && doc.data() != null) {
          byId[doc.id] = FirestoreMappers.studentFromMap(doc.id, doc.data()!);
        }
      }
    } else if (user.isStudent && user.selfStudentId != null) {
      final doc = await _col.doc(user.selfStudentId!).get();
      if (doc.exists && doc.data() != null) {
        byId[doc.id] = FirestoreMappers.studentFromMap(doc.id, doc.data()!);
      }
    } else if (user.isParent) {
      for (final sid in user.linkedStudentIds) {
        final doc = await _col.doc(sid).get();
        if (doc.exists && doc.data() != null) {
          byId[doc.id] = FirestoreMappers.studentFromMap(doc.id, doc.data()!);
        }
      }
    }

    return byId.values
        .where(
          (s) =>
              AccessPolicy.canViewStudent(user, s) &&
              (includeInactive || s.isActive),
        )
        .toList();
  }

  Future<void> add(AppUser actor, StudentProfile student) async {
    if (!AccessPolicy.canManageStudents(actor)) {
      throw const AccessDeniedException('Only Admin/HOD can add students.');
    }
    if (student.id.trim().isEmpty ||
        student.fullName.trim().isEmpty ||
        student.enrollmentNumber.trim().isEmpty ||
        student.classId.trim().isEmpty) {
      throw const ValidationException(
        'Student ID, full name, roll number, and class are required.',
      );
    }
    await _col.doc(student.id).set(FirestoreMappers.studentToMap(student));
  }

  Future<void> update(AppUser actor, StudentProfile student) async {
    if (!AccessPolicy.canManageStudents(actor)) {
      throw const AccessDeniedException('Only Admin/HOD can edit students.');
    }
    await _col.doc(student.id).update(FirestoreMappers.studentToMap(student));
  }

  Future<void> setActiveStatus(
    AppUser actor,
    String studentId, {
    required bool isActive,
  }) async {
    if (!AccessPolicy.canManageStudents(actor)) {
      throw const AccessDeniedException(
        'Only Admin/HOD can activate or deactivate students.',
      );
    }
    await _col.doc(studentId).update({
      'isActive': isActive,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });
  }
}

class FirestoreAttendanceRepository {
  FirestoreAttendanceRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference<Map<String, Object?>> get _col =>
      _db.collection(FirestoreCollections.attendance);

  Future<List<AttendanceRecord>> fetchVisibleTo(AppUser user) async {
    final byId = <String, AttendanceRecord>{};

    if (user.isAdmin) {
      final snap = await _col.get();
      for (final d in snap.docs) {
        byId[d.id] = FirestoreMappers.attendanceFromMap(d.id, d.data());
      }
    } else if (user.isTeacher) {
      for (final chunk in _chunksOf(user.authorizedClassIds)) {
        final snap = await _col.where('classId', whereIn: chunk).get();
        for (final d in snap.docs) {
          byId[d.id] = FirestoreMappers.attendanceFromMap(d.id, d.data());
        }
      }
      for (final chunk in _chunksOf(user.authorizedStudentIds)) {
        final snap = await _col.where('studentId', whereIn: chunk).get();
        for (final d in snap.docs) {
          byId[d.id] = FirestoreMappers.attendanceFromMap(d.id, d.data());
        }
      }
    } else if (user.isStudent && user.selfStudentId != null) {
      final snap = await _col
          .where('studentId', isEqualTo: user.selfStudentId!)
          .get();
      for (final d in snap.docs) {
        byId[d.id] = FirestoreMappers.attendanceFromMap(d.id, d.data());
      }
    } else if (user.isParent) {
      for (final chunk in _chunksOf(user.linkedStudentIds)) {
        final snap = await _col.where('studentId', whereIn: chunk).get();
        for (final d in snap.docs) {
          byId[d.id] = FirestoreMappers.attendanceFromMap(d.id, d.data());
        }
      }
    }

    return byId.values
        .where((r) => AccessPolicy.canViewAttendance(user, r))
        .toList();
  }

  Future<void> record(AppUser actor, AttendanceRecord entry) async {
    if (!AccessPolicy.canMarkAttendance(
      actor,
      classId: entry.classId,
      studentId: entry.studentId,
    )) {
      throw const AccessDeniedException(
        'Not authorized to mark attendance for this student/class.',
      );
    }
    final existing = await _col
        .where('duplicateKey', isEqualTo: entry.duplicateKey)
        .limit(1)
        .get();
    if (existing.docs.isNotEmpty) {
      throw ValidationException(
        'Attendance already exists for ${entry.studentId} on ${entry.dateKey}.',
      );
    }
    await _col.doc(entry.id).set(FirestoreMappers.attendanceToMap(entry));
  }

  Future<void> update(AppUser actor, AttendanceRecord entry) async {
    if (!AccessPolicy.canMarkAttendance(
      actor,
      classId: entry.classId,
      studentId: entry.studentId,
    )) {
      throw const AccessDeniedException(
        'Not authorized to edit attendance for this student/class.',
      );
    }
    await _col.doc(entry.id).update(FirestoreMappers.attendanceToMap(entry));
  }
}

class FirestoreHomeworkRepository {
  FirestoreHomeworkRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference<Map<String, Object?>> get _hwCol =>
      _db.collection(FirestoreCollections.homework);
  CollectionReference<Map<String, Object?>> get _subCol =>
      _db.collection(FirestoreCollections.submissions);

  Future<List<HomeworkItem>> fetchItemsVisibleTo(
    AppUser user, {
    Set<String> userClassIds = const {},
  }) async {
    final byId = <String, HomeworkItem>{};

    if (user.isAdmin) {
      final snap = await _hwCol.get();
      for (final d in snap.docs) {
        byId[d.id] = FirestoreMappers.homeworkFromMap(d.id, d.data());
      }
    } else if (user.isTeacher) {
      for (final chunk in _chunksOf(user.authorizedClassIds)) {
        final snap = await _hwCol.where('classId', whereIn: chunk).get();
        for (final d in snap.docs) {
          byId[d.id] = FirestoreMappers.homeworkFromMap(d.id, d.data());
        }
      }
    } else {
      final classes = {...user.linkedClassIds, ...userClassIds};
      for (final chunk in _chunksOf(classes)) {
        final snap = await _hwCol
            .where('classId', whereIn: chunk)
            .where('isPublished', isEqualTo: true)
            .get();
        for (final d in snap.docs) {
          byId[d.id] = FirestoreMappers.homeworkFromMap(d.id, d.data());
        }
      }
    }

    return byId.values
        .where(
          (i) => AccessPolicy.canViewHomework(
            user,
            i,
            userClassIds: {...user.linkedClassIds, ...userClassIds},
          ),
        )
        .toList();
  }

  Future<void> saveItem(AppUser actor, HomeworkItem item) async {
    if (!AccessPolicy.canManageHomework(actor, classId: item.classId)) {
      throw const AccessDeniedException(
        'Not authorized to manage homework for this class.',
      );
    }
    if (item.title.trim().isEmpty ||
        item.subject.trim().isEmpty ||
        item.description.trim().isEmpty) {
      throw const ValidationException(
        'Homework title, subject, and description are required.',
      );
    }
    await _hwCol.doc(item.id).set(FirestoreMappers.homeworkToMap(item));
  }

  Future<List<HomeworkSubmission>> fetchSubmissionsFor(
    AppUser user,
    String homeworkId, {
    String? classId,
  }) async {
    final byId = <String, HomeworkSubmission>{};

    if (user.isAdmin) {
      final snap =
          await _subCol.where('homeworkId', isEqualTo: homeworkId).get();
      for (final d in snap.docs) {
        byId[d.id] = FirestoreMappers.submissionFromMap(d.id, d.data());
      }
    } else if (user.isTeacher) {
      if (classId != null && user.authorizedClassIds.contains(classId)) {
        final snap = await _subCol
            .where('homeworkId', isEqualTo: homeworkId)
            .where('classId', isEqualTo: classId)
            .get();
        for (final d in snap.docs) {
          byId[d.id] = FirestoreMappers.submissionFromMap(d.id, d.data());
        }
      } else {
        for (final chunk in _chunksOf(user.authorizedClassIds)) {
          final snap = await _subCol
              .where('homeworkId', isEqualTo: homeworkId)
              .where('classId', whereIn: chunk)
              .get();
          for (final d in snap.docs) {
            byId[d.id] = FirestoreMappers.submissionFromMap(d.id, d.data());
          }
        }
      }
    } else if (user.isStudent && user.selfStudentId != null) {
      final snap = await _subCol
          .where('homeworkId', isEqualTo: homeworkId)
          .where('studentId', isEqualTo: user.selfStudentId!)
          .get();
      for (final d in snap.docs) {
        byId[d.id] = FirestoreMappers.submissionFromMap(d.id, d.data());
      }
    } else if (user.isParent) {
      for (final chunk in _chunksOf(user.linkedStudentIds)) {
        final snap = await _subCol
            .where('homeworkId', isEqualTo: homeworkId)
            .where('studentId', whereIn: chunk)
            .get();
        for (final d in snap.docs) {
          byId[d.id] = FirestoreMappers.submissionFromMap(d.id, d.data());
        }
      }
    }

    return byId.values
        .where(
          (s) => AccessPolicy.canViewStudentRecord(
            user,
            studentId: s.studentId,
            classId: s.classId.isEmpty ? null : s.classId,
          ),
        )
        .toList();
  }

  Future<void> submitWork(
    AppUser actor,
    HomeworkSubmission submission, {
    required String classId,
    Set<String> userClassIds = const {},
  }) async {
    if (!AccessPolicy.canSubmitHomework(
      actor,
      studentId: submission.studentId,
      classId: classId,
      userClassIds: {...actor.linkedClassIds, ...userClassIds},
    )) {
      throw const AccessDeniedException(
        'Only the assigned student may submit this homework.',
      );
    }
    if (submission.submissionText.trim().isEmpty) {
      throw const ValidationException(
        'Enter your submission text before submitting.',
      );
    }
    await _subCol.doc(submission.id).set(
          FirestoreMappers.submissionToMap(
            submission.copyWith(classId: classId),
          ),
        );
  }
}

class FirestoreResultRepository {
  FirestoreResultRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference<Map<String, Object?>> get _col =>
      _db.collection(FirestoreCollections.results);

  Future<List<AcademicResult>> fetchVisibleTo(AppUser user) async {
    final byId = <String, AcademicResult>{};

    if (user.isAdmin) {
      final snap = await _col.get();
      for (final d in snap.docs) {
        byId[d.id] = FirestoreMappers.resultFromMap(d.id, d.data());
      }
    } else if (user.isTeacher) {
      for (final chunk in _chunksOf(user.authorizedClassIds)) {
        final snap = await _col.where('classId', whereIn: chunk).get();
        for (final d in snap.docs) {
          byId[d.id] = FirestoreMappers.resultFromMap(d.id, d.data());
        }
      }
    } else if (user.isStudent && user.selfStudentId != null) {
      final snap = await _col
          .where('studentId', isEqualTo: user.selfStudentId!)
          .get();
      for (final d in snap.docs) {
        byId[d.id] = FirestoreMappers.resultFromMap(d.id, d.data());
      }
    } else if (user.isParent) {
      for (final chunk in _chunksOf(user.linkedStudentIds)) {
        final snap = await _col.where('studentId', whereIn: chunk).get();
        for (final d in snap.docs) {
          byId[d.id] = FirestoreMappers.resultFromMap(d.id, d.data());
        }
      }
    }

    return byId.values.where((r) => AccessPolicy.canViewResult(user, r)).toList();
  }

  Future<void> save(AppUser actor, AcademicResult result) async {
    if (!AccessPolicy.canManageResults(actor, classId: result.classId)) {
      throw const AccessDeniedException(
        'Not authorized to manage results for this class.',
      );
    }
    if (result.maxMarks <= 0 ||
        result.marksObtained < 0 ||
        result.marksObtained > result.maxMarks) {
      throw const ValidationException(
        'Marks obtained must be between 0 and maximum marks.',
      );
    }
    await _col.doc(result.id).set(FirestoreMappers.resultToMap(result));
  }
}

class FirestoreFeeRepository {
  FirestoreFeeRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference<Map<String, Object?>> get _col =>
      _db.collection(FirestoreCollections.fees);

  Future<List<FeeRecord>> fetchVisibleTo(AppUser user) async {
    if (user.isTeacher) return const [];
    final byId = <String, FeeRecord>{};

    if (user.isAdmin) {
      final snap = await _col.get();
      for (final d in snap.docs) {
        byId[d.id] = FirestoreMappers.feeFromMap(d.id, d.data());
      }
    } else if (user.isStudent && user.selfStudentId != null) {
      final snap = await _col
          .where('studentId', isEqualTo: user.selfStudentId!)
          .get();
      for (final d in snap.docs) {
        byId[d.id] = FirestoreMappers.feeFromMap(d.id, d.data());
      }
    } else if (user.isParent) {
      for (final chunk in _chunksOf(user.linkedStudentIds)) {
        final snap = await _col.where('studentId', whereIn: chunk).get();
        for (final d in snap.docs) {
          byId[d.id] = FirestoreMappers.feeFromMap(d.id, d.data());
        }
      }
    }

    return byId.values
        .where((r) => AccessPolicy.canViewFeeRecord(user, r))
        .toList();
  }

  Future<void> save(AppUser actor, FeeRecord record) async {
    if (!AccessPolicy.canManageFees(actor)) {
      throw const AccessDeniedException(
        'Only Admin/HOD can manage fee records.',
      );
    }
    if (record.amountDue < 0 ||
        record.amountPaid < 0 ||
        record.amountPaid > record.amountDue) {
      throw const ValidationException('Invalid fee amounts.');
    }
    await _col.doc(record.id).set(FirestoreMappers.feeToMap(record));
  }
}

class FirestoreEvaluationRepository {
  FirestoreEvaluationRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  DocumentReference<Map<String, Object?>> get _policyDoc =>
      _db.collection(FirestoreCollections.policyCurrent).doc('active');
  CollectionReference<Map<String, Object?>> get _historyCol =>
      _db.collection(FirestoreCollections.policyHistory);
  CollectionReference<Map<String, Object?>> get _evalCol =>
      _db.collection(FirestoreCollections.evaluations);

  Future<ClassificationConfig> fetchConfig() async {
    final doc = await _policyDoc.get();
    if (!doc.exists || doc.data() == null) {
      return const ClassificationConfig();
    }
    return FirestoreMappers.classificationConfigFromMap(doc.data()!);
  }

  Future<List<ClassificationConfig>> fetchPolicyHistory() async {
    final snap =
        await _historyCol.orderBy('policyVersion', descending: true).get();
    return snap.docs
        .map((d) => FirestoreMappers.classificationConfigFromMap(d.data()))
        .toList();
  }

  Future<void> saveConfig(
    AppUser actor,
    ClassificationConfig nextConfig,
  ) async {
    if (!AccessPolicy.canConfigureClassificationPolicy(actor)) {
      throw const AccessDeniedException(
        'Only Admin/HOD can configure classification policy.',
      );
    }
    final errors = nextConfig.validate();
    if (errors.isNotEmpty) {
      throw ValidationException(errors.first);
    }
    final map = FirestoreMappers.classificationConfigToMap(nextConfig);
    await _policyDoc.set(map);
    await _historyCol.doc('v${nextConfig.policyVersion}').set(map);
  }

  Future<List<FacultyEvaluation>> fetchVisibleTo(AppUser user) async {
    final byId = <String, FacultyEvaluation>{};

    if (user.isAdmin) {
      final snap = await _evalCol.get();
      for (final d in snap.docs) {
        byId[d.id] = FirestoreMappers.evaluationFromMap(d.id, d.data());
      }
    } else if (user.isTeacher) {
      for (final chunk in _chunksOf(user.authorizedClassIds)) {
        final snap = await _evalCol.where('classId', whereIn: chunk).get();
        for (final d in snap.docs) {
          byId[d.id] = FirestoreMappers.evaluationFromMap(d.id, d.data());
        }
      }
      for (final chunk in _chunksOf(user.authorizedStudentIds)) {
        final snap = await _evalCol.where('studentId', whereIn: chunk).get();
        for (final d in snap.docs) {
          byId[d.id] = FirestoreMappers.evaluationFromMap(d.id, d.data());
        }
      }
    } else if (user.isStudent && user.selfStudentId != null) {
      final snap = await _evalCol
          .where('studentId', isEqualTo: user.selfStudentId!)
          .where('status', whereIn: const ['completed', 'incomplete'])
          .get();
      for (final d in snap.docs) {
        byId[d.id] = FirestoreMappers.evaluationFromMap(d.id, d.data());
      }
    } else if (user.isParent) {
      for (final chunk in _chunksOf(user.linkedStudentIds)) {
        final snap = await _evalCol
            .where('studentId', whereIn: chunk)
            .where('visibleToParent', isEqualTo: true)
            .where('status', whereIn: const ['completed', 'incomplete'])
            .get();
        for (final d in snap.docs) {
          byId[d.id] = FirestoreMappers.evaluationFromMap(d.id, d.data());
        }
      }
    }

    return byId.values
        .where((e) => AccessPolicy.canViewEvaluation(user, e))
        .toList();
  }

  Future<void> save(AppUser actor, FacultyEvaluation evaluation) async {
    if (!AccessPolicy.canSubmitEvaluation(
      actor,
      classId: evaluation.classId,
      studentId: evaluation.studentId,
    )) {
      throw const AccessDeniedException(
        'Not authorized to submit evaluations for this student.',
      );
    }
    final existing = await _evalCol.doc(evaluation.id).get();
    final existingData = existing.data();
    final existingEvaluator = existing.exists && existingData != null
        ? existingData['evaluatorUserId'] as String?
        : null;
    if (!AccessPolicy.canModifyEvaluation(
      actor,
      classId: evaluation.classId,
      studentId: evaluation.studentId,
      evaluatorUserId: evaluation.evaluatorUserId,
      existingEvaluatorUserId: existingEvaluator,
    )) {
      throw const AccessDeniedException(
        'Teachers may only create or update their own evaluations.',
      );
    }
    await _evalCol
        .doc(evaluation.id)
        .set(FirestoreMappers.evaluationToMap(evaluation));
  }
}

class FirestoreAnnouncementRepository {
  FirestoreAnnouncementRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference<Map<String, Object?>> get _col =>
      _db.collection(FirestoreCollections.announcements);

  Future<List<Announcement>> fetchVisibleTo(
    AppUser user, {
    Set<String> userClassIds = const {},
  }) async {
    final effectiveClasses = user.isTeacher
        ? user.authorizedClassIds
        : {...user.linkedClassIds, ...userClassIds};

    final byId = <String, Announcement>{};
    if (user.isAdmin) {
      final snap = await _col.get();
      for (final d in snap.docs) {
        byId[d.id] = FirestoreMappers.announcementFromMap(d.id, d.data());
      }
    } else {
      final snap = await _col
          .where('isPublished', isEqualTo: true)
          .where('isArchived', isEqualTo: false)
          .get();
      for (final d in snap.docs) {
        byId[d.id] = FirestoreMappers.announcementFromMap(d.id, d.data());
      }
    }

    return byId.values
        .where(
          (a) => AccessPolicy.canViewAnnouncement(
            user,
            a,
            userClassIds: effectiveClasses,
          ),
        )
        .toList();
  }

  Future<void> save(AppUser actor, Announcement announcement) async {
    if (!AccessPolicy.canManageAnnouncements(actor)) {
      throw const AccessDeniedException(
        'Only Admin/HOD can manage announcements.',
      );
    }
    if (announcement.title.trim().isEmpty || announcement.body.trim().isEmpty) {
      throw const ValidationException(
        'Announcement title and message are required.',
      );
    }
    await _col
        .doc(announcement.id)
        .set(FirestoreMappers.announcementToMap(announcement));
  }

  Future<void> archive(AppUser actor, String announcementId) async {
    if (!AccessPolicy.canManageAnnouncements(actor)) {
      throw const AccessDeniedException(
        'Only Admin/HOD can archive announcements.',
      );
    }
    await _col.doc(announcementId).update({'isArchived': true});
  }
}
