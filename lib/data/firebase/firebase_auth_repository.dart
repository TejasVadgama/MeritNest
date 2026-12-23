import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/enums/user_role.dart';
import '../../domain/models/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import 'firestore_mappers.dart';

/// User-facing exception thrown by [FirebaseAuthRepository].
class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.code});
  final String message;
  final String? code;

  @override
  String toString() => 'AuthFailure($code): $message';
}

/// Production Firebase Authentication adapter implementing [AuthRepository].
///
/// SECURITY: Public registration NEVER allows self-selection of privileged
/// roles (`adminHod`, `teacherFaculty`). New public sign-ups default to the
/// least-privileged `student` role until an Admin/HOD updates their profile
/// document in Cloud Firestore (`users/{uid}`).
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _auth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  AppUser? _cachedUser;

  @override
  AppUser? get currentUser => _cachedUser;

  @override
  bool get isRemoteConnected => true;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Loads the authoritative role & scope profile from `users/{uid}`.
  Future<AppUser?> loadUserProfile(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    _cachedUser = FirestoreMappers.userFromMap(doc.id, doc.data()!);
    return _cachedUser;
  }

  /// Signs in with email and password, then resolves the Firestore user profile.
  Future<AppUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = credential.user?.uid;
      if (uid == null) {
        throw const AuthFailure('Sign-in succeeded without a user ID.');
      }
      final profile = await loadUserProfile(uid);
      if (profile == null) {
        await _auth.signOut();
        throw const AuthFailure(
          'Account profile not provisioned yet. Contact your Admin/HOD.',
          code: 'profile-missing',
        );
      }
      return profile;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_friendlyAuthMessage(e.code), code: e.code);
    }
  }

  /// Registers a new account with the least-privileged role (`student`).
  ///
  /// Privileged roles MUST be granted server-side or by an authorized Admin/HOD.
  Future<AppUser> registerWithEmailAndPassword({
    required String displayName,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = credential.user?.uid;
      if (uid == null) {
        throw const AuthFailure('Registration succeeded without a user ID.');
      }

      final newUser = AppUser(
        id: uid,
        displayName: displayName.trim(),
        email: email.trim(),
        role: UserRole.student, // Enforced least-privilege default.
      );

      await _firestore
          .collection('users')
          .doc(uid)
          .set(FirestoreMappers.userToMap(newUser));
      _cachedUser = newUser;
      return newUser;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_friendlyAuthMessage(e.code), code: e.code);
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_friendlyAuthMessage(e.code), code: e.code);
    }
  }

  @override
  Future<AppUser?> signInLocalSession(AppUser user) async {
    throw const AuthFailure(
      'Local preview sessions are disabled when Firebase Auth is active.',
      code: 'local-session-disabled',
    );
  }

  @override
  Future<void> signOut() async {
    _cachedUser = null;
    await _auth.signOut();
  }

  static String _friendlyAuthMessage(String code) => switch (code) {
        'invalid-email' => 'Enter a valid email address.',
        'user-disabled' => 'This account has been disabled.',
        'user-not-found' || 'invalid-credential' =>
          'Incorrect email or password.',
        'wrong-password' => 'Incorrect email or password.',
        'email-already-in-use' => 'An account already exists for this email.',
        'weak-password' => 'Password is too weak. Use at least 6 characters.',
        'too-many-requests' => 'Too many attempts. Please try again later.',
        'network-request-failed' => 'Network error. Check your connection.',
        _ => 'Authentication failed ($code). Please try again.',
      };
}
