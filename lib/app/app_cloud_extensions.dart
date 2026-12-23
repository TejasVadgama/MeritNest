import 'package:flutter/material.dart';

import '../../app/app_controller.dart';
import '../../app/app_scope.dart';
import '../../data/backend_config.dart';
import '../../data/firebase/fcm_notification_service.dart';
import '../../data/firebase/firebase_bootstrap.dart';
import '../../data/sync/sync_engine.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Wires `AppController` with SQLite persistence and optional live Firebase
/// Auth, Firestore, SyncEngine, and FCM without breaking local/offline mode.
extension AppControllerCloudExt on AppController {
  Future<SyncEngine?> createConnectedSyncEngineIfReady() async {
    final store = sqliteStore;
    if (store == null) return null;
    final engine = SyncEngine(
      database: store.database,
      firestore:
          FirebaseBootstrap.isInitialized ? FirebaseFirestore.instance : null,
    );
    await engine.refreshPendingCount();
    return engine;
  }

  Future<bool> enablePushNotifications() async {
    if (!FirebaseBootstrap.isInitialized || currentUser == null) return false;
    final service = FcmNotificationService();
    final granted = await service.requestPermission();
    if (!granted) return false;
    await service.registerForPush();
    await service.syncTopicSubscriptions(
      currentUser!,
      classIds: classIdsForCurrentUser(),
    );
    return true;
  }

  String get backendSummary => FirebaseBootstrap.isInitialized
      ? 'Connected to ${BackendConfig.projectId} (${BackendConfig.firestoreRegion})'
      : 'Local SQLite mode (Firebase unavailable)';
}

/// Helper to bind [AppScope] cleanly in screens that query cloud sync state.
AppController appControllerOf(BuildContext context) => AppScope.of(context);
