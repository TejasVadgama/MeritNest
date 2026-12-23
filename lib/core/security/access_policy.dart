import '../../domain/enums/user_role.dart';
import '../../domain/models/academic_result.dart';
import '../../domain/models/announcement.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/attendance_record.dart';
import '../../domain/models/faculty_evaluation.dart';
import '../../domain/models/fee_record.dart';
import '../../domain/models/homework_item.dart';
import '../../domain/models/student_profile.dart';

/// Centralized RBAC and data-privacy policy engine.
///
/// Mirrors the security rules that must later be deployed to Cloud Firestore
/// Security Rules. UI navigation hiding is never treated as authorization.
abstract final class AccessPolicy {
  /// Whether [user] can view a specific [student] profile.
  static bool canViewStudent(AppUser user, StudentProfile student) {
    return switch (user.role) {
      UserRole.adminHod => true,
      UserRole.teacherFaculty =>
        user.authorizedStudentIds.contains(student.id) ||
            user.authorizedClassIds.contains(student.classId),
      UserRole.student => user.selfStudentId == student.id,
      UserRole.parent =>
        user.linkedStudentIds.contains(student.id) ||
            student.guardianIds.contains(user.id),
    };
  }

  /// Whether [user] can access a record belonging to [studentId] in [classId].
  static bool canViewStudentRecord(
    AppUser user, {
    required String studentId,
    String? classId,
  }) {
    return switch (user.role) {
      UserRole.adminHod => true,
      UserRole.teacherFaculty =>
        user.authorizedStudentIds.contains(studentId) ||
            (classId != null && user.authorizedClassIds.contains(classId)),
      UserRole.student => user.selfStudentId == studentId,
      UserRole.parent => user.linkedStudentIds.contains(studentId),
    };
  }

  /// Whether [user] can manage student profiles (create/update/deactivate).
  static bool canManageStudents(AppUser user) => user.isAdmin;

  /// Whether [user] can mark or update attendance for [classId] / [studentId].
  static bool canMarkAttendance(
    AppUser user, {
    required String classId,
    required String studentId,
  }) {
    return switch (user.role) {
      UserRole.adminHod => true,
      UserRole.teacherFaculty =>
        user.authorizedClassIds.contains(classId) ||
            user.authorizedStudentIds.contains(studentId),
      UserRole.student || UserRole.parent => false,
    };
  }

  static bool canViewAttendance(AppUser user, AttendanceRecord record) {
    return canViewStudentRecord(
      user,
      studentId: record.studentId,
      classId: record.classId,
    );
  }

  /// Whether [user] can create/edit homework for [classId].
  static bool canManageHomework(AppUser user, {required String classId}) {
    return switch (user.role) {
      UserRole.adminHod => true,
      UserRole.teacherFaculty => user.authorizedClassIds.contains(classId),
      UserRole.student || UserRole.parent => false,
    };
  }

  /// Whether [user] can view a [homework] item.
  ///
  /// Draft/unpublished homework is hidden from students and parents.
  static bool canViewHomework(
    AppUser user,
    HomeworkItem homework, {
    Set<String> userClassIds = const {},
  }) {
    if (user.isAdmin) return true;
    if (user.isTeacher) {
      return user.authorizedClassIds.contains(homework.classId);
    }
    if (!homework.isPublished) return false;
    return userClassIds.contains(homework.classId);
  }

  /// Whether [user] can submit homework for [studentId] in [classId].
  static bool canSubmitHomework(
    AppUser user, {
    required String studentId,
    required String classId,
    Set<String> userClassIds = const {},
  }) {
    return user.isStudent &&
        user.selfStudentId == studentId &&
        userClassIds.contains(classId);
  }

  /// Whether [user] can review and provide feedback on submissions for [classId].
  static bool canReviewHomeworkSubmission(
    AppUser user, {
    required String classId,
  }) =>
      canManageHomework(user, classId: classId);

  /// Fee visibility: Admin/HOD (all), Student (own), Parent (linked child).
  /// Teachers/Faculty do not have access to student fee ledgers by default.
  static bool canViewFeeRecord(AppUser user, FeeRecord record) {
    return switch (user.role) {
      UserRole.adminHod => true,
      UserRole.teacherFaculty => false,
      UserRole.student => user.selfStudentId == record.studentId,
      UserRole.parent => user.linkedStudentIds.contains(record.studentId),
    };
  }

  static bool canManageFees(AppUser user) => user.isAdmin;

  static bool canViewResult(AppUser user, AcademicResult result) {
    return canViewStudentRecord(
      user,
      studentId: result.studentId,
      classId: result.classId,
    );
  }

  static bool canManageResults(
    AppUser user, {
    required String classId,
  }) {
    return switch (user.role) {
      UserRole.adminHod => true,
      UserRole.teacherFaculty => user.authorizedClassIds.contains(classId),
      UserRole.student || UserRole.parent => false,
    };
  }

  /// Whether [user] can create/submit faculty evaluations for [studentId].
  static bool canSubmitEvaluation(
    AppUser user, {
    required String classId,
    required String studentId,
  }) {
    return switch (user.role) {
      UserRole.adminHod => true,
      UserRole.teacherFaculty =>
        user.authorizedClassIds.contains(classId) ||
            user.authorizedStudentIds.contains(studentId),
      UserRole.student || UserRole.parent => false,
    };
  }

  /// Whether [user] can create or update a specific evaluation record without
  /// impersonating or overwriting another teacher's evaluation.
  static bool canModifyEvaluation(
    AppUser user, {
    required String classId,
    required String studentId,
    required String evaluatorUserId,
    String? existingEvaluatorUserId,
  }) {
    if (user.isAdmin) return true;
    if (!canSubmitEvaluation(user, classId: classId, studentId: studentId)) {
      return false;
    }
    if (evaluatorUserId != user.id) return false;
    if (existingEvaluatorUserId != null && existingEvaluatorUserId != user.id) {
      return false;
    }
    return true;
  }

  /// Whether [user] can view a specific [evaluation].
  ///
  /// Students and parents NEVER see draft/unreleased faculty evaluations.
  static bool canViewEvaluation(AppUser user, FacultyEvaluation evaluation) {
    if ((user.isStudent || user.isParent) && !evaluation.isReleased) {
      return false;
    }
    if (user.isParent && !evaluation.visibleToParent) return false;
    return canViewStudentRecord(
      user,
      studentId: evaluation.studentId,
      classId: evaluation.classId,
    );
  }

  /// Whether [user] can modify institutional Bronze/Silver/Gold rules.
  static bool canConfigureClassificationPolicy(AppUser user) => user.isAdmin;

  /// Whether [user] can view an [announcement].
  ///
  /// Draft/unpublished and archived announcements are hidden from non-admin
  /// audiences.
  static bool canViewAnnouncement(
    AppUser user,
    Announcement announcement, {
    Set<String> userClassIds = const {},
  }) {
    if (user.isAdmin) return true;
    if (!announcement.isPublished || announcement.isArchived) return false;
    final roleAllowed = announcement.targetRoles.isEmpty ||
        announcement.targetRoles.contains(user.role);
    if (!roleAllowed) return false;
    if (announcement.targetClassIds.isEmpty) return true;
    return announcement.targetClassIds.any(userClassIds.contains);
  }

  /// Whether [user] can create, edit, publish, or archive announcements.
  static bool canManageAnnouncements(AppUser user) => user.isAdmin;

  static bool canPublishAnnouncement(AppUser user) => user.isAdmin;
}
