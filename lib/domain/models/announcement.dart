import '../enums/user_role.dart';

/// Institution, class, or role-targeted announcement (FCM-ready).
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.authorUserId,
    required this.createdAt,
    this.targetRoles = const {},
    this.targetClassIds = const {},
    this.isPinned = false,
  });

  final String id;
  final String title;
  final String body;
  final String authorUserId;
  final DateTime createdAt;

  /// Empty means visible to all authenticated roles.
  final Set<UserRole> targetRoles;

  /// Empty means institution-wide (subject to [targetRoles]).
  final Set<String> targetClassIds;

  final bool isPinned;
}
