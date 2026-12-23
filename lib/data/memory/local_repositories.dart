import '../../core/security/access_policy.dart';
import '../../domain/enums/record_enums.dart';
import '../../domain/models/academic_result.dart';
import '../../domain/models/announcement.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/attendance_record.dart';
import '../../domain/models/classification_config.dart';
import '../../domain/models/faculty_evaluation.dart';
import '../../domain/models/fee_record.dart';
import '../../domain/models/homework_item.dart';
import '../../domain/models/student_profile.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/campus_repositories.dart';

/// Raised when an operation violates [AccessPolicy].
class AccessDeniedException implements Exception {
  const AccessDeniedException(this.message);
  final String message;

  @override
  String toString() => 'AccessDeniedException: $message';
}

/// Raised when a repository mutation violates domain validation rules.
class ValidationException implements Exception {
  const ValidationException(this.message);
  final String message;

  @override
  String toString() => 'ValidationException: $message';
}

/// Local in-memory auth adapter used strictly while Firebase is unconfigured.
class LocalAuthRepository implements AuthRepository {
  AppUser? _currentUser;

  @override
  AppUser? get currentUser => _currentUser;

  @override
  bool get isRemoteConnected => false;

  @override
  Future<AppUser?> signInLocalSession(AppUser user) async {
    _currentUser = user;
    return _currentUser;
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
  }
}

/// Empty-by-default in-memory repositories enforcing [AccessPolicy] on every
/// read and mutation. Demo preview data is loaded only when explicitly requested.
class LocalStudentRepository implements StudentRepository {
  final List<StudentProfile> _students = [];

  @override
  List<StudentProfile> listVisibleTo(
    AppUser user, {
    bool includeInactive = true,
  }) =>
      List.unmodifiable(
        _students.where(
          (s) =>
              AccessPolicy.canViewStudent(user, s) &&
              (includeInactive || s.isActive),
        ),
      );

  @override
  StudentProfile? findById(AppUser user, String studentId) {
    for (final student in _students) {
      if (student.id == studentId &&
          AccessPolicy.canViewStudent(user, student)) {
        return student;
      }
    }
    return null;
  }

  @override
  void add(AppUser actor, StudentProfile student) {
    if (!AccessPolicy.canManageStudents(actor)) {
      throw const AccessDeniedException('Only Admin/HOD can add students.');
    }
    if (student.id.trim().isEmpty ||
        student.fullName.trim().isEmpty ||
        student.enrollmentNumber.trim().isEmpty ||
        student.classId.trim().isEmpty ||
        student.className.trim().isEmpty) {
      throw const ValidationException(
        'Student ID, full name, roll number, and class assignment are required.',
      );
    }
    final duplicateId = _students.any(
      (s) => s.id.toLowerCase() == student.id.trim().toLowerCase(),
    );
    if (duplicateId) {
      throw ValidationException('Student ID "${student.id}" already exists.');
    }
    final duplicateRoll = _students.any(
      (s) =>
          s.enrollmentNumber.toLowerCase() ==
          student.enrollmentNumber.trim().toLowerCase(),
    );
    if (duplicateRoll) {
      throw ValidationException(
        'Roll number "${student.enrollmentNumber}" already exists.',
      );
    }
    _students.add(student);
  }

  @override
  void update(AppUser actor, StudentProfile student) {
    if (!AccessPolicy.canManageStudents(actor)) {
      throw const AccessDeniedException('Only Admin/HOD can edit students.');
    }
    final index = _students.indexWhere((s) => s.id == student.id);
    if (index == -1) {
      throw ValidationException('Student "${student.id}" not found.');
    }
    if (student.fullName.trim().isEmpty ||
        student.enrollmentNumber.trim().isEmpty ||
        student.classId.trim().isEmpty ||
        student.className.trim().isEmpty) {
      throw const ValidationException(
        'Full name, roll number, and class assignment are required.',
      );
    }
    final duplicateRoll = _students.any(
      (s) =>
          s.id != student.id &&
          s.enrollmentNumber.toLowerCase() ==
              student.enrollmentNumber.trim().toLowerCase(),
    );
    if (duplicateRoll) {
      throw ValidationException(
        'Roll number "${student.enrollmentNumber}" is assigned to another student.',
      );
    }
    _students[index] = student;
  }

  @override
  void setActiveStatus(
    AppUser actor,
    String studentId, {
    required bool isActive,
  }) {
    if (!AccessPolicy.canManageStudents(actor)) {
      throw const AccessDeniedException(
        'Only Admin/HOD can activate or deactivate students.',
      );
    }
    final index = _students.indexWhere((s) => s.id == studentId);
    if (index == -1) {
      throw ValidationException('Student "$studentId" not found.');
    }
    _students[index] = _students[index].copyWith(isActive: isActive);
  }

  void clearDemoData() {
    _students.removeWhere((s) => s.isDemoData);
  }

  void hydrate(List<StudentProfile> items) {
    _students
      ..clear()
      ..addAll(items);
  }
}

class LocalAttendanceRepository implements AttendanceRepository {
  final List<AttendanceRecord> _records = [];

  @override
  List<AttendanceRecord> listVisibleTo(AppUser user) => List.unmodifiable(
        _records.where((r) => AccessPolicy.canViewAttendance(user, r)),
      );

  @override
  void record(AppUser actor, AttendanceRecord entry) {
    if (!AccessPolicy.canMarkAttendance(
      actor,
      classId: entry.classId,
      studentId: entry.studentId,
    )) {
      throw const AccessDeniedException(
        'Not authorized to mark attendance for this student/class.',
      );
    }
    final duplicate = _records.any((r) => r.duplicateKey == entry.duplicateKey);
    if (duplicate) {
      throw ValidationException(
        'Attendance already recorded for student "${entry.studentId}" on ${entry.dateKey}.',
      );
    }
    _records.insert(0, entry);
  }

  @override
  void update(AppUser actor, AttendanceRecord entry) {
    if (!AccessPolicy.canMarkAttendance(
      actor,
      classId: entry.classId,
      studentId: entry.studentId,
    )) {
      throw const AccessDeniedException(
        'Not authorized to modify attendance for this student/class.',
      );
    }
    final index = _records.indexWhere((r) => r.id == entry.id);
    if (index == -1) {
      throw ValidationException('Attendance record "${entry.id}" not found.');
    }
    final duplicate = _records.any(
      (r) => r.id != entry.id && r.duplicateKey == entry.duplicateKey,
    );
    if (duplicate) {
      throw ValidationException(
        'Another attendance entry already exists for "${entry.studentId}" on ${entry.dateKey}.',
      );
    }
    _records[index] = entry;
  }

  void hydrate(List<AttendanceRecord> items) {
    _records
      ..clear()
      ..addAll(items);
  }
}

class LocalHomeworkRepository implements HomeworkRepository {
  final List<HomeworkItem> _items = [];
  final List<HomeworkSubmission> _submissions = [];

  @override
  List<HomeworkItem> listItemsVisibleTo(
    AppUser user, {
    Set<String> userClassIds = const {},
  }) =>
      List.unmodifiable(
        _items.where(
          (i) => AccessPolicy.canViewHomework(
            user,
            i,
            userClassIds: userClassIds,
          ),
        ),
      );

  @override
  void addItem(AppUser actor, HomeworkItem item) {
    if (!AccessPolicy.canManageHomework(actor, classId: item.classId)) {
      throw const AccessDeniedException(
        'Not authorized to assign homework for this class.',
      );
    }
    if (item.title.trim().isEmpty ||
        item.subject.trim().isEmpty ||
        item.description.trim().isEmpty) {
      throw const ValidationException(
        'Homework title, subject, and description are required.',
      );
    }
    final duplicate = _items.any((i) => i.id == item.id);
    if (duplicate) {
      throw ValidationException('Homework "${item.id}" already exists.');
    }
    _items.insert(0, item);
  }

  @override
  void updateItem(AppUser actor, HomeworkItem item) {
    if (!AccessPolicy.canManageHomework(actor, classId: item.classId)) {
      throw const AccessDeniedException(
        'Not authorized to edit homework for this class.',
      );
    }
    final index = _items.indexWhere((i) => i.id == item.id);
    if (index == -1) {
      throw ValidationException('Homework "${item.id}" not found.');
    }
    if (item.title.trim().isEmpty ||
        item.subject.trim().isEmpty ||
        item.description.trim().isEmpty) {
      throw const ValidationException(
        'Homework title, subject, and description are required.',
      );
    }
    _items[index] = item;
  }

  @override
  List<HomeworkSubmission> listSubmissionsFor(AppUser user, String homeworkId) {
    return List.unmodifiable(
      _submissions.where(
        (s) =>
            s.homeworkId == homeworkId &&
            AccessPolicy.canViewStudentRecord(user, studentId: s.studentId),
      ),
    );
  }

  @override
  void submitWork(
    AppUser actor,
    HomeworkSubmission submission, {
    required String classId,
    Set<String> userClassIds = const {},
  }) {
    if (!AccessPolicy.canSubmitHomework(
      actor,
      studentId: submission.studentId,
      classId: classId,
      userClassIds: userClassIds,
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
    final hwExists = _items.any((i) => i.id == submission.homeworkId && i.isPublished);
    if (!hwExists) {
      throw const ValidationException(
        'Homework is not published or no longer exists.',
      );
    }
    final existingIdx = _submissions.indexWhere(
      (s) =>
          s.homeworkId == submission.homeworkId &&
          s.studentId == submission.studentId,
    );
    final saved = submission.copyWith(
      status: HomeworkStatus.submitted,
      submittedAt: submission.submittedAt ?? DateTime.now(),
    );
    if (existingIdx == -1) {
      _submissions.insert(0, saved);
    } else {
      _submissions[existingIdx] = saved;
    }
  }

  @override
  void reviewSubmission(
    AppUser actor, {
    required String submissionId,
    required String classId,
    required String feedback,
  }) {
    if (!AccessPolicy.canReviewHomeworkSubmission(actor, classId: classId)) {
      throw const AccessDeniedException(
        'Not authorized to review submissions for this class.',
      );
    }
    final index = _submissions.indexWhere((s) => s.id == submissionId);
    if (index == -1) {
      throw ValidationException('Submission "$submissionId" not found.');
    }
    _submissions[index] = _submissions[index].copyWith(
      status: HomeworkStatus.reviewed,
      feedback: feedback.trim(),
    );
  }

  void hydrate({
    required List<HomeworkItem> items,
    required List<HomeworkSubmission> submissions,
  }) {
    _items
      ..clear()
      ..addAll(items);
    _submissions
      ..clear()
      ..addAll(submissions);
  }
}

class LocalFeeRepository implements FeeRepository {
  final List<FeeRecord> _records = [];

  @override
  List<FeeRecord> listVisibleTo(AppUser user) => List.unmodifiable(
        _records.where((r) => AccessPolicy.canViewFeeRecord(user, r)),
      );

  void _validate(FeeRecord record) {
    if (record.studentId.trim().isEmpty || record.title.trim().isEmpty) {
      throw const ValidationException('Student and fee title are required.');
    }
    if (record.amountDue < 0 || record.amountPaid < 0) {
      throw const ValidationException('Fee amounts cannot be negative.');
    }
    if (record.amountPaid > record.amountDue) {
      throw const ValidationException(
        'Amount paid cannot exceed amount due.',
      );
    }
  }

  @override
  void add(AppUser actor, FeeRecord record) {
    if (!AccessPolicy.canManageFees(actor)) {
      throw const AccessDeniedException('Only Admin/HOD can manage fee records.');
    }
    _validate(record);
    if (_records.any((r) => r.id == record.id)) {
      throw ValidationException('Fee record "${record.id}" already exists.');
    }
    _records.insert(0, record);
  }

  @override
  void update(AppUser actor, FeeRecord record) {
    if (!AccessPolicy.canManageFees(actor)) {
      throw const AccessDeniedException('Only Admin/HOD can update fee records.');
    }
    final index = _records.indexWhere((r) => r.id == record.id);
    if (index == -1) {
      throw ValidationException('Fee record "${record.id}" not found.');
    }
    _validate(record);
    _records[index] = record;
  }

  void hydrate(List<FeeRecord> items) {
    _records
      ..clear()
      ..addAll(items);
  }
}

class LocalResultRepository implements ResultRepository {
  final List<AcademicResult> _results = [];

  @override
  List<AcademicResult> listVisibleTo(AppUser user) => List.unmodifiable(
        _results.where((r) => AccessPolicy.canViewResult(user, r)),
      );

  void _validate(AcademicResult result) {
    if (result.subject.trim().isEmpty || result.term.trim().isEmpty) {
      throw const ValidationException(
        'Subject and assessment period/term are required.',
      );
    }
    if (result.maxMarks <= 0) {
      throw const ValidationException('Maximum marks must be greater than 0.');
    }
    if (result.marksObtained < 0 || result.marksObtained > result.maxMarks) {
      throw const ValidationException(
        'Marks obtained must be between 0 and maximum marks.',
      );
    }
  }

  @override
  void add(AppUser actor, AcademicResult result) {
    if (!AccessPolicy.canManageResults(actor, classId: result.classId)) {
      throw const AccessDeniedException(
        'Not authorized to record results for this class.',
      );
    }
    _validate(result);
    if (_results.any((r) => r.id == result.id)) {
      throw ValidationException('Result "${result.id}" already exists.');
    }
    _results.insert(0, result);
  }

  @override
  void update(AppUser actor, AcademicResult result) {
    if (!AccessPolicy.canManageResults(actor, classId: result.classId)) {
      throw const AccessDeniedException(
        'Not authorized to edit results for this class.',
      );
    }
    final index = _results.indexWhere((r) => r.id == result.id);
    if (index == -1) {
      throw ValidationException('Result "${result.id}" not found.');
    }
    _validate(result);
    _results[index] = result;
  }

  void hydrate(List<AcademicResult> items) {
    _results
      ..clear()
      ..addAll(items);
  }
}

class LocalEvaluationRepository implements EvaluationRepository {
  ClassificationConfig _config = const ClassificationConfig();
  final List<ClassificationConfig> _policyHistory = [];
  final List<FacultyEvaluation> _evaluations = [];

  @override
  ClassificationConfig get config => _config;

  @override
  List<ClassificationConfig> get policyHistory =>
      List.unmodifiable(_policyHistory);

  /// Updates institutional policy after validating thresholds & weights.
  ///
  /// Existing evaluations are intentionally NOT modified or recalculated —
  /// their recorded policy version and tier snapshots stay intact.
  @override
  void updateConfig(AppUser actor, ClassificationConfig nextConfig) {
    if (!AccessPolicy.canConfigureClassificationPolicy(actor)) {
      throw const AccessDeniedException(
        'Only Admin/HOD can configure classification thresholds.',
      );
    }
    final errors = nextConfig.validate();
    if (errors.isNotEmpty) {
      throw ValidationException(errors.first);
    }

    final nextVersion =
        _policyHistory.isEmpty ? nextConfig.policyVersion : _config.policyVersion + 1;

    final normalizedRequiredIds = {
      ...nextConfig.requiredCriteriaIds,
      ...nextConfig.criteria.where((c) => c.isRequired).map((c) => c.id),
    };
    final normalizedWeights = <String, double>{
      ...nextConfig.criteriaWeights,
      for (final c in nextConfig.criteria)
        if (c.weight != null) c.id: c.weight!,
    };

    final saved = nextConfig.copyWith(
      policyVersion: nextVersion,
      requiredCriteriaIds: normalizedRequiredIds,
      criteriaWeights: normalizedWeights,
      approvedByUserId: nextConfig.isApproved ? actor.id : null,
      approvedAt: nextConfig.isApproved ? DateTime.now() : null,
      clearApproval: !nextConfig.isApproved,
    );

    _config = saved;
    _policyHistory.insert(0, saved);
  }

  @override
  List<FacultyEvaluation> listVisibleTo(AppUser user) => List.unmodifiable(
        _evaluations.where((e) => AccessPolicy.canViewEvaluation(user, e)),
      );

  @override
  void add(AppUser actor, FacultyEvaluation evaluation) {
    if (!AccessPolicy.canSubmitEvaluation(
      actor,
      classId: evaluation.classId,
      studentId: evaluation.studentId,
    )) {
      throw const AccessDeniedException(
        'Not authorized to evaluate this student.',
      );
    }
    if (evaluation.term.trim().isEmpty) {
      throw const ValidationException('Assessment period/term is required.');
    }
    for (final entry in evaluation.criteriaScores.entries) {
      if (entry.value < 0 || entry.value > 100) {
        throw ValidationException(
          'Normalized score for "${entry.key}" must be between 0 and 100.',
        );
      }
    }
    final duplicate = _evaluations.any((e) => e.id == evaluation.id);
    if (duplicate) {
      throw ValidationException('Evaluation "${evaluation.id}" already exists.');
    }
    _evaluations.insert(0, evaluation);
  }

  @override
  void update(AppUser actor, FacultyEvaluation evaluation) {
    if (!AccessPolicy.canSubmitEvaluation(
      actor,
      classId: evaluation.classId,
      studentId: evaluation.studentId,
    )) {
      throw const AccessDeniedException(
        'Not authorized to modify this evaluation.',
      );
    }
    final index = _evaluations.indexWhere((e) => e.id == evaluation.id);
    if (index == -1) {
      throw ValidationException('Evaluation "${evaluation.id}" not found.');
    }
    if (evaluation.term.trim().isEmpty) {
      throw const ValidationException('Assessment period/term is required.');
    }
    for (final entry in evaluation.criteriaScores.entries) {
      if (entry.value < 0 || entry.value > 100) {
        throw ValidationException(
          'Normalized score for "${entry.key}" must be between 0 and 100.',
        );
      }
    }
    _evaluations[index] = evaluation;
  }

  void hydrate({
    ClassificationConfig? activePolicy,
    required List<ClassificationConfig> policyHistory,
    required List<FacultyEvaluation> evaluations,
  }) {
    _config = activePolicy ?? const ClassificationConfig();
    _policyHistory
      ..clear()
      ..addAll(policyHistory);
    _evaluations
      ..clear()
      ..addAll(evaluations);
  }
}

class LocalAnnouncementRepository implements AnnouncementRepository {
  final List<Announcement> _announcements = [];

  @override
  List<Announcement> listVisibleTo(
    AppUser user, {
    Set<String> userClassIds = const {},
  }) =>
      List.unmodifiable(
        _announcements.where(
          (a) => AccessPolicy.canViewAnnouncement(
            user,
            a,
            userClassIds: userClassIds,
          ),
        ),
      );

  @override
  void publish(AppUser actor, Announcement announcement) {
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
    if (_announcements.any((a) => a.id == announcement.id)) {
      throw ValidationException(
        'Announcement "${announcement.id}" already exists.',
      );
    }
    _announcements.insert(0, announcement);
  }

  @override
  void update(AppUser actor, Announcement announcement) {
    if (!AccessPolicy.canManageAnnouncements(actor)) {
      throw const AccessDeniedException(
        'Only Admin/HOD can edit announcements.',
      );
    }
    final index = _announcements.indexWhere((a) => a.id == announcement.id);
    if (index == -1) {
      throw ValidationException('Announcement "${announcement.id}" not found.');
    }
    if (announcement.title.trim().isEmpty || announcement.body.trim().isEmpty) {
      throw const ValidationException(
        'Announcement title and message are required.',
      );
    }
    _announcements[index] = announcement;
  }

  @override
  void archive(AppUser actor, String announcementId) {
    if (!AccessPolicy.canManageAnnouncements(actor)) {
      throw const AccessDeniedException(
        'Only Admin/HOD can archive announcements.',
      );
    }
    final index = _announcements.indexWhere((a) => a.id == announcementId);
    if (index == -1) {
      throw ValidationException('Announcement "$announcementId" not found.');
    }
    _announcements[index] = _announcements[index].copyWith(isArchived: true);
  }

  void hydrate(List<Announcement> items) {
    _announcements
      ..clear()
      ..addAll(items);
  }
}
