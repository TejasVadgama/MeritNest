import '../models/app_user.dart';

/// Authentication boundary ready for Firebase Auth implementation.
abstract interface class AuthRepository {
  AppUser? get currentUser;

  /// Whether a live remote auth provider (Firebase Auth) is connected.
  bool get isRemoteConnected;

  Future<AppUser?> signInLocalSession(AppUser user);

  Future<void> signOut();
}
