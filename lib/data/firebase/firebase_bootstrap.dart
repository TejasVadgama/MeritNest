import 'package:firebase_core/firebase_core.dart';

import '../../firebase_options.dart';
import '../backend_config.dart';

/// Safe, idempotent Firebase initialization boundary.
///
/// Never initializes Firebase twice, never throws uncaught errors on startup,
/// and records explicit error details so the app can fall back cleanly to
/// local SQLite mode when offline or on unsupported platforms.
abstract final class FirebaseBootstrap {
  static bool _initialized = false;
  static String? _lastError;

  static bool get isInitialized => _initialized;
  static String? get lastError => _lastError;

  /// Attempts Firebase initialization using [DefaultFirebaseOptions.currentPlatform]
  /// when [BackendConfig.isFirebaseConfigured] is true.
  static Future<bool> initializeIfConfigured({FirebaseOptions? options}) async {
    if (!BackendConfig.isFirebaseConfigured) {
      _initialized = false;
      _lastError = null;
      return false;
    }

    try {
      if (Firebase.apps.isNotEmpty) {
        _initialized = true;
        _lastError = null;
        return true;
      }

      final resolvedOptions = options ?? DefaultFirebaseOptions.currentPlatform;
      await Firebase.initializeApp(options: resolvedOptions);
      _initialized = true;
      _lastError = null;
      return true;
    } catch (e) {
      _initialized = false;
      _lastError = e.toString();
      return false;
    }
  }
}
