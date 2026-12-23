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
    this.isPublished = true,
    this.isArchived = false,
    this.isDemoData = false,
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

  /// Draft/unpublished announcements are hidden from unauthorized audiences.
  final bool isPublished;

  /// Archived announcements are hidden from regular role feeds.
  final bool isArchived;

  final bool isDemoData;

  Announcement copyWith({
    String? id,
    String? title,
    String? body,
    String? authorUserId,
    DateTime? createdAt,
    Set<UserRole>? targetRoles,
    Set<String>? targetClassIds,
    bool? isPinned,
    bool? isPublished,
    bool? isArchived,
    bool? isDemoData,
  }) {
    return Announcement(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      authorUserId: authorUserId ?? this.authorUserId,
      createdAt: createdAt ?? this.createdAt,
      targetRoles: targetRoles ?? this.targetRoles,
      targetClassIds: targetClassIds ?? this.targetClassIds,
      isPinned: isPinned ?? this.isPinned,
      isPublished: isPublished ?? this.isPublished,
      isArchived: isArchived ?? this.isArchived,
      isDemoData: isDemoData ?? this.isDemoData,
    );
  }
}
