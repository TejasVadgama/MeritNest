import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/app_controller.dart';
import 'data/firebase/firebase_auth_repository.dart';
import 'data/firebase/firebase_bootstrap.dart';
import 'data/sqlite/meritnest_database.dart';
import 'data/sqlite/sqlite_local_store.dart';
import 'data/sync/sync_engine.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Safely initialize Firebase using lib/firebase_options.dart (meritnest-77d0b).
  final firebaseReady = await FirebaseBootstrap.initializeIfConfigured();

  // 2. Open persistent local SQLite database (v2 with sync_queue) and hydrate.
  final database = await MeritNestDatabase.open();
  final store = SqliteLocalStore(database);
  final syncEngine = SyncEngine(
    database: database,
    firestore: firebaseReady ? FirebaseFirestore.instance : null,
  );
  await syncEngine.refreshPendingCount();

  final controller = AppController(
    authRepository: firebaseReady ? FirebaseAuthRepository() : null,
    sqliteStore: store,
    syncEngine: syncEngine,
  );
  await controller.hydrateFromStore();

  // 3. Restore any existing Firebase Auth session and pull authorized cloud data.
  if (firebaseReady) {
    await controller.restoreFirebaseSession();
  }

  runApp(MeritNestApp(controller: controller));
}
