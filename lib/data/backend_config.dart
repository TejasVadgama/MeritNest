/// Explicit backend configuration status.
///
/// Firebase credentials have NOT been supplied yet. Do not flip this flag or
/// invent credentials until real `firebase_options.dart` and project keys are
/// integrated and verified.
abstract final class BackendConfig {
  static const bool isFirebaseConfigured = false;
  static const String authProviderStatus = 'Awaiting Firebase Auth config';
  static const String databaseStatus = 'Awaiting Cloud Firestore config';
  static const String messagingStatus = 'Awaiting Firebase Cloud Messaging config';
}
