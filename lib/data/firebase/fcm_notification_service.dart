import 'package:firebase_messaging/firebase_messaging.dart';

import '../../domain/models/app_user.dart';

/// Notification categories supported by MeritNest FCM integration.
enum NotificationCategory {
  announcement('announcement', 'announcements'),
  homeworkPublished('homework_published', 'homework'),
  homeworkFeedback('homework_feedback', 'homework'),
  resultPublished('result_published', 'results'),
  institutionalUpdate('institutional_update', 'announcements');

  const NotificationCategory(this.wireType, this.targetModuleKey);

  final String wireType;
  final String targetModuleKey;

  static NotificationCategory fromWireType(String? raw) {
    for (final c in values) {
      if (c.wireType == raw) return c;
    }
    return institutionalUpdate;
  }
}

/// Parsed FCM data payload for in-app navigation routing.
class NotificationPayload {
  const NotificationPayload({
    required this.category,
    required this.title,
    required this.body,
    this.resourceId,
  });

  final NotificationCategory category;
  final String title;
  final String body;
  final String? resourceId;

  String get targetModuleKey => category.targetModuleKey;

  static NotificationPayload fromMap({
    required Map<String, Object?> data,
    String title = '',
    String body = '',
  }) {
    return NotificationPayload(
      category: NotificationCategory.fromWireType(data['type'] as String?),
      title: (data['title'] as String?) ?? title,
      body: (data['body'] as String?) ?? body,
      resourceId: data['resourceId'] as String?,
    );
  }
}

/// Production-ready Firebase Cloud Messaging service.
///
/// Handles permission requests, token retrieval, role/class topic subscriptions,
/// and notification tap routing once Firebase is configured.
class FcmNotificationService {
  FcmNotificationService({FirebaseMessaging? messaging})
      : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  Future<void> registerForPush() => _messaging.register();

  Stream<String> get onRegistered => _messaging.onRegistered;

  /// Computes deterministic FCM topics for a given user's role & classes.
  static Set<String> topicsForUser(
    AppUser user, {
    Set<String> classIds = const {},
  }) =>
      {
        'campus_all',
        'role_${user.role.name}',
        ...classIds.map((id) => 'class_$id'),
      };

  Future<void> syncTopicSubscriptions(
    AppUser user, {
    Set<String> classIds = const {},
  }) async {
    for (final topic in topicsForUser(user, classIds: classIds)) {
      await _messaging.subscribeToTopic(topic);
    }
  }

  void listenForMessages({
    required void Function(NotificationPayload payload) onForeground,
    required void Function(NotificationPayload payload) onOpenedApp,
  }) {
    FirebaseMessaging.onMessage.listen((message) {
      onForeground(
        NotificationPayload.fromMap(
          data: message.data,
          title: message.notification?.title ?? '',
          body: message.notification?.body ?? '',
        ),
      );
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      onOpenedApp(
        NotificationPayload.fromMap(
          data: message.data,
          title: message.notification?.title ?? '',
          body: message.notification?.body ?? '',
        ),
      );
    });
  }
}
