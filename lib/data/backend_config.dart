/// Explicit Firebase backend configuration status for project `meritnest-77d0b`.
///
/// Project remains strictly on the Firebase Spark (free) plan:
/// - Firebase Authentication (Email/Password)
/// - Cloud Firestore (`asia-south1`, `(default)`)
/// - Firebase Cloud Messaging (Android)
///
/// Cloud Storage and paid Cloud Functions are intentionally NOT enabled.
abstract final class BackendConfig {
  static const bool isFirebaseConfigured = true;
  static const String projectId = 'meritnest-77d0b';
  static const String androidPackageId = 'com.meritnest.app';
  static const String firestoreRegion = 'asia-south1';

  static const String authProviderStatus =
      'Firebase Auth configured (Email/Password)';
  static const String databaseStatus =
      'Cloud Firestore configured ($projectId • $firestoreRegion)';
  static const String messagingStatus =
      'Firebase Cloud Messaging configured (Android)';
}
