import '../../domain/enums/evaluation_enums.dart';
import '../../domain/enums/record_enums.dart';
import '../../domain/enums/user_role.dart';
import '../../domain/models/academic_result.dart';
import '../../domain/models/announcement.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/attendance_record.dart';
import '../../domain/models/classification_config.dart';
import '../../domain/models/faculty_evaluation.dart';
import '../../domain/models/fee_record.dart';
import '../../domain/models/homework_item.dart';
import '../../domain/models/student_profile.dart';

/// Pure Dart serialization mappers between MeritNest domain models and
/// Cloud Firestore document maps.
///
/// Works seamlessly in unit tests without requiring a live Firebase instance.
abstract final class FirestoreMappers {
  static String _iso(DateTime dt) => dt.toUtc().toIso8601String();

  static DateTime _parseDate(Object? raw, {DateTime? fallback}) {
    if (raw is DateTime) return raw;
    if (raw is String) {
      final parsed = DateTime.tryParse(raw);
      if (parsed != null) return parsed;
    }
    return fallback ?? DateTime.fromMillisecondsSinceEpoch(0);
  }

  static Set<String> _stringSet(Object? raw) {
    if (raw is Iterable) {
      return raw.whereType<String>().toSet();
    }
    return const {};
  }

  static Map<String, double> _doubleMap(Object? raw) {
    if (raw is Map) {
      final result = <String, double>{};
      for (final entry in raw.entries) {
        final v = entry.value;
        if (entry.key is String && v is num) {
          result[entry.key as String] = v.toDouble();
        }
      }
      return result;
    }
    return const {};
  }

  static Map<String, String> _stringMap(Object? raw) {
    if (raw is Map) {
      final result = <String, String>{};
      for (final entry in raw.entries) {
        if (entry.key is String && entry.value is String) {
          result[entry.key as String] = entry.value as String;
        }
      }
      return result;
    }
    return const {};
  }

  static T _enumByName<T extends Enum>(
    List<T> values,
    Object? raw,
    T fallback,
  ) {
    if (raw is String) {
      for (final v in values) {
        if (v.name == raw) return v;
      }
    }
    return fallback;
  }

  // ---- AppUser ----
  static Map<String, Object?> userToMap(AppUser u) => {
        'id': u.id,
        'displayName': u.displayName,
        'email': u.email,
        'role': u.role.name,
        'authorizedClassIds': u.authorizedClassIds.toList(),
        'authorizedStudentIds': u.authorizedStudentIds.toList(),
        'linkedStudentIds': u.linkedStudentIds.toList(),
        'linkedClassIds': u.linkedClassIds.toList(),
        'selfStudentId': u.selfStudentId,
      };

  static AppUser userFromMap(String id, Map<String, Object?> m) => AppUser(
        id: (m['id'] as String?) ?? id,
        displayName: (m['displayName'] as String?) ?? '',
        email: (m['email'] as String?) ?? '',
        role: _enumByName(UserRole.values, m['role'], UserRole.student),
        authorizedClassIds: _stringSet(m['authorizedClassIds']),
        authorizedStudentIds: _stringSet(m['authorizedStudentIds']),
        linkedStudentIds: _stringSet(m['linkedStudentIds']),
        linkedClassIds: _stringSet(m['linkedClassIds']),
        selfStudentId: m['selfStudentId'] as String?,
      );

  // ---- StudentProfile ----
  static Map<String, Object?> studentToMap(StudentProfile s) => {
        'id': s.id,
        'fullName': s.fullName,
        'enrollmentNumber': s.enrollmentNumber,
        'classId': s.classId,
        'className': s.className,
        'section': s.section,
        'email': s.email,
        'contactPhone': s.contactPhone,
        'guardianName': s.guardianName,
        'guardianRelationship': s.guardianRelationship,
        'guardianContact': s.guardianContact,
        'guardianIds': s.guardianIds.toList(),
        'isActive': s.isActive,
        'isDemoData': s.isDemoData,
        'updatedAt': _iso(DateTime.now()),
      };

  static StudentProfile studentFromMap(String id, Map<String, Object?> m) =>
      StudentProfile(
        id: (m['id'] as String?) ?? id,
        fullName: (m['fullName'] as String?) ?? '',
        enrollmentNumber: (m['enrollmentNumber'] as String?) ?? '',
        classId: (m['classId'] as String?) ?? '',
        className: (m['className'] as String?) ?? '',
        section: (m['section'] as String?) ?? '',
        email: m['email'] as String?,
        contactPhone: m['contactPhone'] as String?,
        guardianName: m['guardianName'] as String?,
        guardianRelationship: m['guardianRelationship'] as String?,
        guardianContact: m['guardianContact'] as String?,
        guardianIds: _stringSet(m['guardianIds']),
        isActive: (m['isActive'] as bool?) ?? true,
        isDemoData: (m['isDemoData'] as bool?) ?? false,
      );

  // ---- AttendanceRecord ----
  static Map<String, Object?> attendanceToMap(AttendanceRecord a) => {
        'id': a.id,
        'studentId': a.studentId,
        'classId': a.classId,
        'date': _iso(a.date),
        'dateKey': a.dateKey,
        'duplicateKey': a.duplicateKey,
        'status': a.status.name,
        'markedByUserId': a.markedByUserId,
        'subject': a.subject,
        'remarks': a.remarks,
        'isDemoData': a.isDemoData,
      };

  static AttendanceRecord attendanceFromMap(
    String id,
    Map<String, Object?> m,
  ) =>
      AttendanceRecord(
        id: (m['id'] as String?) ?? id,
        studentId: (m['studentId'] as String?) ?? '',
        classId: (m['classId'] as String?) ?? '',
        date: _parseDate(m['date']),
        status: _enumByName(
          AttendanceStatus.values,
          m['status'],
          AttendanceStatus.present,
        ),
        markedByUserId: (m['markedByUserId'] as String?) ?? '',
        subject: (m['subject'] as String?) ?? '',
        remarks: (m['remarks'] as String?) ?? '',
        isDemoData: (m['isDemoData'] as bool?) ?? false,
      );

  // ---- HomeworkItem & HomeworkSubmission ----
  static Map<String, Object?> homeworkToMap(HomeworkItem h) => {
        'id': h.id,
        'classId': h.classId,
        'subject': h.subject,
        'title': h.title,
        'description': h.description,
        'instructions': h.instructions,
        'dueDate': _iso(h.dueDate),
        'assignedByUserId': h.assignedByUserId,
        'createdAt': _iso(h.createdAt),
        'isPublished': h.isPublished,
        'isDemoData': h.isDemoData,
      };

  static HomeworkItem homeworkFromMap(String id, Map<String, Object?> m) =>
      HomeworkItem(
        id: (m['id'] as String?) ?? id,
        classId: (m['classId'] as String?) ?? '',
        subject: (m['subject'] as String?) ?? '',
        title: (m['title'] as String?) ?? '',
        description: (m['description'] as String?) ?? '',
        instructions: (m['instructions'] as String?) ?? '',
        dueDate: _parseDate(m['dueDate']),
        assignedByUserId: (m['assignedByUserId'] as String?) ?? '',
        createdAt: _parseDate(m['createdAt']),
        isPublished: (m['isPublished'] as bool?) ?? true,
        isDemoData: (m['isDemoData'] as bool?) ?? false,
      );

  static Map<String, Object?> submissionToMap(HomeworkSubmission s) => {
        'id': s.id,
        'homeworkId': s.homeworkId,
        'studentId': s.studentId,
        'classId': s.classId,
        'status': s.status.name,
        'submissionText': s.submissionText,
        'submittedAt': s.submittedAt != null ? _iso(s.submittedAt!) : null,
        'feedback': s.feedback,
        'isDemoData': s.isDemoData,
      };

  static HomeworkSubmission submissionFromMap(
    String id,
    Map<String, Object?> m,
  ) =>
      HomeworkSubmission(
        id: (m['id'] as String?) ?? id,
        homeworkId: (m['homeworkId'] as String?) ?? '',
        studentId: (m['studentId'] as String?) ?? '',
        classId: (m['classId'] as String?) ?? '',
        status: _enumByName(
          HomeworkStatus.values,
          m['status'],
          HomeworkStatus.assigned,
        ),
        submissionText: (m['submissionText'] as String?) ?? '',
        submittedAt: m['submittedAt'] != null ? _parseDate(m['submittedAt']) : null,
        feedback: (m['feedback'] as String?) ?? '',
        isDemoData: (m['isDemoData'] as bool?) ?? false,
      );

  // ---- AcademicResult ----
  static Map<String, Object?> resultToMap(AcademicResult r) => {
        'id': r.id,
        'studentId': r.studentId,
        'classId': r.classId,
        'term': r.term,
        'subject': r.subject,
        'marksObtained': r.marksObtained,
        'maxMarks': r.maxMarks,
        'recordedByUserId': r.recordedByUserId,
        'recordedAt': _iso(r.recordedAt),
        'remarks': r.remarks,
        'isDemoData': r.isDemoData,
      };

  static AcademicResult resultFromMap(String id, Map<String, Object?> m) =>
      AcademicResult(
        id: (m['id'] as String?) ?? id,
        studentId: (m['studentId'] as String?) ?? '',
        classId: (m['classId'] as String?) ?? '',
        term: (m['term'] as String?) ?? '',
        subject: (m['subject'] as String?) ?? '',
        marksObtained: ((m['marksObtained'] as num?) ?? 0).toDouble(),
        maxMarks: ((m['maxMarks'] as num?) ?? 0).toDouble(),
        recordedByUserId: (m['recordedByUserId'] as String?) ?? '',
        recordedAt: _parseDate(m['recordedAt']),
        remarks: (m['remarks'] as String?) ?? '',
        isDemoData: (m['isDemoData'] as bool?) ?? false,
      );

  // ---- FeeRecord ----
  static Map<String, Object?> feeToMap(FeeRecord f) => {
        'id': f.id,
        'studentId': f.studentId,
        'title': f.title,
        'amountDue': f.amountDue,
        'amountPaid': f.amountPaid,
        'dueDate': _iso(f.dueDate),
        'status': f.status.name,
        'term': f.term,
        'receiptNumber': f.receiptNumber,
        'isDemoData': f.isDemoData,
      };

  static FeeRecord feeFromMap(String id, Map<String, Object?> m) => FeeRecord(
        id: (m['id'] as String?) ?? id,
        studentId: (m['studentId'] as String?) ?? '',
        title: (m['title'] as String?) ?? '',
        amountDue: ((m['amountDue'] as num?) ?? 0).toDouble(),
        amountPaid: ((m['amountPaid'] as num?) ?? 0).toDouble(),
        dueDate: _parseDate(m['dueDate']),
        status: _enumByName(FeeStatus.values, m['status'], FeeStatus.pending),
        term: (m['term'] as String?) ?? '',
        receiptNumber: m['receiptNumber'] as String?,
        isDemoData: (m['isDemoData'] as bool?) ?? false,
      );

  // ---- FacultyEvaluation ----
  static Map<String, Object?> evaluationToMap(FacultyEvaluation e) => {
        'id': e.id,
        'studentId': e.studentId,
        'classId': e.classId,
        'evaluatorUserId': e.evaluatorUserId,
        'term': e.term,
        'createdAt': _iso(e.createdAt),
        'status': e.status.name,
        'criteriaScores': e.criteriaScores,
        'criteriaLabels': e.criteriaLabels,
        'emojiFeedback': e.emojiFeedback?.name,
        'comments': e.comments,
        'visibleToParent': e.visibleToParent,
        'appliedPolicyVersion': e.appliedPolicyVersion,
        'recordedTier': e.recordedTier?.name,
        'recordedWeightedScore': e.recordedWeightedScore,
        'isDemoData': e.isDemoData,
      };

  static FacultyEvaluation evaluationFromMap(
    String id,
    Map<String, Object?> m,
  ) {
    final emojiRaw = m['emojiFeedback'];
    final tierRaw = m['recordedTier'];
    return FacultyEvaluation(
      id: (m['id'] as String?) ?? id,
      studentId: (m['studentId'] as String?) ?? '',
      classId: (m['classId'] as String?) ?? '',
      evaluatorUserId: (m['evaluatorUserId'] as String?) ?? '',
      term: (m['term'] as String?) ?? '',
      createdAt: _parseDate(m['createdAt']),
      status: _enumByName(
        EvaluationStatus.values,
        m['status'],
        EvaluationStatus.draft,
      ),
      criteriaScores: _doubleMap(m['criteriaScores']),
      criteriaLabels: _stringMap(m['criteriaLabels']),
      emojiFeedback: emojiRaw is String
          ? _enumByName(EmojiRating.values, emojiRaw, EmojiRating.developing)
          : null,
      comments: (m['comments'] as String?) ?? '',
      visibleToParent: (m['visibleToParent'] as bool?) ?? true,
      appliedPolicyVersion: (m['appliedPolicyVersion'] as num?)?.toInt(),
      recordedTier: tierRaw is String
          ? _enumByName(
              PerformanceTier.values,
              tierRaw,
              PerformanceTier.unconfigured,
            )
          : null,
      recordedWeightedScore: (m['recordedWeightedScore'] as num?)?.toDouble(),
      isDemoData: (m['isDemoData'] as bool?) ?? false,
    );
  }

  // ---- ClassificationConfig ----
  static Map<String, Object?> classificationConfigToMap(
    ClassificationConfig c,
  ) =>
      {
        'policyVersion': c.policyVersion,
        'policyName': c.policyName,
        'isApproved': c.isApproved,
        'approvedByUserId': c.approvedByUserId,
        'approvedAt': c.approvedAt != null ? _iso(c.approvedAt!) : null,
        'criteria': c.criteria
            .map(
              (cr) => {
                'id': cr.id,
                'name': cr.name,
                'description': cr.description,
                'maxScore': cr.maxScore,
                'isRequired': cr.isRequired,
                'weight': cr.weight,
              },
            )
            .toList(),
        'requiredCriteriaIds': c.requiredCriteriaIds.toList(),
        'goldMinScore': c.goldMinScore,
        'silverMinScore': c.silverMinScore,
        'bronzeMinScore': c.bronzeMinScore,
        'criteriaWeights': c.criteriaWeights,
      };

  static ClassificationConfig classificationConfigFromMap(
    Map<String, Object?> m,
  ) {
    final rawCriteria = m['criteria'];
    final criteria = <EvaluationCriterion>[];
    if (rawCriteria is Iterable) {
      for (final item in rawCriteria) {
        if (item is Map<String, Object?>) {
          criteria.add(
            EvaluationCriterion(
              id: (item['id'] as String?) ?? '',
              name: (item['name'] as String?) ?? '',
              description: (item['description'] as String?) ?? '',
              maxScore: ((item['maxScore'] as num?) ?? 100).toDouble(),
              isRequired: (item['isRequired'] as bool?) ?? true,
              weight: (item['weight'] as num?)?.toDouble(),
            ),
          );
        }
      }
    }
    return ClassificationConfig(
      policyVersion: ((m['policyVersion'] as num?) ?? 1).toInt(),
      policyName: (m['policyName'] as String?) ?? 'Institutional Policy',
      isApproved: (m['isApproved'] as bool?) ?? false,
      approvedByUserId: m['approvedByUserId'] as String?,
      approvedAt:
          m['approvedAt'] != null ? _parseDate(m['approvedAt']) : null,
      criteria: criteria,
      requiredCriteriaIds: _stringSet(m['requiredCriteriaIds']),
      goldMinScore: (m['goldMinScore'] as num?)?.toDouble(),
      silverMinScore: (m['silverMinScore'] as num?)?.toDouble(),
      bronzeMinScore: (m['bronzeMinScore'] as num?)?.toDouble(),
      criteriaWeights: _doubleMap(m['criteriaWeights']),
    );
  }

  // ---- Announcement ----
  static Map<String, Object?> announcementToMap(Announcement a) => {
        'id': a.id,
        'title': a.title,
        'body': a.body,
        'authorUserId': a.authorUserId,
        'createdAt': _iso(a.createdAt),
        'targetRoles': a.targetRoles.map((r) => r.name).toList(),
        'targetClassIds': a.targetClassIds.toList(),
        'isPinned': a.isPinned,
        'isPublished': a.isPublished,
        'isArchived': a.isArchived,
        'isDemoData': a.isDemoData,
      };

  static Announcement announcementFromMap(
    String id,
    Map<String, Object?> m,
  ) {
    final roleNames = _stringSet(m['targetRoles']);
    final roles = roleNames
        .map((n) => _enumByName(UserRole.values, n, UserRole.student))
        .toSet();
    return Announcement(
      id: (m['id'] as String?) ?? id,
      title: (m['title'] as String?) ?? '',
      body: (m['body'] as String?) ?? '',
      authorUserId: (m['authorUserId'] as String?) ?? '',
      createdAt: _parseDate(m['createdAt']),
      targetRoles: roles,
      targetClassIds: _stringSet(m['targetClassIds']),
      isPinned: (m['isPinned'] as bool?) ?? false,
      isPublished: (m['isPublished'] as bool?) ?? true,
      isArchived: (m['isArchived'] as bool?) ?? false,
      isDemoData: (m['isDemoData'] as bool?) ?? false,
    );
  }
}
