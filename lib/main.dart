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

  // Safely initialize Firebase using lib/firebase_options.dart (meritnest-77d0b).
  // Falls back cleanly to local SQLite mode if offline or initialization fails.
  final firebaseReady = await FirebaseBootstrap.initializeIfConfigured();

  // Open persistent local SQLite database (v2 with sync_queue) and hydrate.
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

  runApp(MeritNestApp(controller: controller));
}
