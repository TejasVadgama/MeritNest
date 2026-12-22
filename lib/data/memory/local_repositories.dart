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
    _records.add(entry);
  }
}

class LocalHomeworkRepository implements HomeworkRepository {
  final List<HomeworkItem> _items = [];
  final List<HomeworkSubmission> _submissions = [];

  @override
  List<HomeworkItem> listItemsVisibleTo(
    AppUser user, {
    Set<String> userClassIds = const {},
  }) {
    if (user.isAdmin) return List.unmodifiable(_items);
    if (user.isTeacher) {
      return List.unmodifiable(
        _items.where((i) => user.authorizedClassIds.contains(i.classId)),
      );
    }
    return List.unmodifiable(
      _items.where((i) => userClassIds.contains(i.classId)),
    );
  }

  @override
  void addItem(AppUser actor, HomeworkItem item) {
    if (!AccessPolicy.canManageHomework(actor, classId: item.classId)) {
      throw const AccessDeniedException(
        'Not authorized to assign homework for this class.',
      );
    }
    _items.add(item);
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
}

class LocalFeeRepository implements FeeRepository {
  final List<FeeRecord> _records = [];

  @override
  List<FeeRecord> listVisibleTo(AppUser user) => List.unmodifiable(
        _records.where((r) => AccessPolicy.canViewFeeRecord(user, r)),
      );

  @override
  void add(AppUser actor, FeeRecord record) {
    if (!AccessPolicy.canManageFees(actor)) {
      throw const AccessDeniedException('Only Admin/HOD can manage fee records.');
    }
    _records.add(record);
  }
}

class LocalResultRepository implements ResultRepository {
  final List<AcademicResult> _results = [];

  @override
  List<AcademicResult> listVisibleTo(AppUser user) => List.unmodifiable(
        _results.where((r) => AccessPolicy.canViewResult(user, r)),
      );

  @override
  void add(AppUser actor, AcademicResult result) {
    if (!AccessPolicy.canManageResults(actor, classId: result.classId)) {
      throw const AccessDeniedException(
        'Not authorized to record results for this class.',
      );
    }
    _results.add(result);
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
    _evaluations.add(evaluation);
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
    if (!AccessPolicy.canPublishAnnouncement(actor)) {
      throw const AccessDeniedException(
        'Not authorized to publish announcements.',
      );
    }
    _announcements.add(announcement);
  }
}
