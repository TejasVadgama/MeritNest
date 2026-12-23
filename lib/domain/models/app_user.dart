import '../enums/user_role.dart';

/// Represents an authenticated MeritNest user and their authorization scope.
class AppUser {
  const AppUser({
    required this.id,
    required this.displayName,
    required this.email,
    required this.role,
    this.authorizedClassIds = const {},
    this.authorizedStudentIds = const {},
    this.linkedStudentIds = const {},
    this.linkedClassIds = const {},
    this.selfStudentId,
  });

  final String id;
  final String displayName;
  final String email;
  final UserRole role;

  /// Classes a teacher/faculty member is authorized to access.
  final Set<String> authorizedClassIds;

  /// Explicit student IDs a teacher/faculty member is authorized to access.
  final Set<String> authorizedStudentIds;

  /// Student IDs linked to a parent account.
  final Set<String> linkedStudentIds;

  /// Server/Admin-provisioned class IDs for a student or linked parent's
  /// children, enabling rule-safe scoped Firestore queries.
  final Set<String> linkedClassIds;

  /// Student profile ID for a student user.
  final String? selfStudentId;

  bool get isAdmin => role == UserRole.adminHod;
  bool get isTeacher => role == UserRole.teacherFaculty;
  bool get isStudent => role == UserRole.student;
  bool get isParent => role == UserRole.parent;
}
