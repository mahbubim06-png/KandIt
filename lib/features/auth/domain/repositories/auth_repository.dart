import 'dart:typed_data';

import '../entities/app_user.dart';

/// Contract for user authentication and profile persistence.
abstract interface class AuthRepository {
  /// Emits the signed-in [AppUser] or `null` whenever auth state changes.
  Stream<AppUser?> watchAuthState();

  /// Returns the currently cached signed-in user if available.
  AppUser? get currentUser;

  /// Signs in with email and password.
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  });

  /// Signs in with Google and ensures the user's profile exists in Firestore.
  Future<AppUser> signInWithGoogle();

  /// Creates an account and persists the user's profile in Cloud Firestore.
  Future<AppUser> signUpWithEmail({
    required String fullName,
    required String email,
    required String password,
    String? phoneNumber,
  });

  /// Updates the signed-in user's profile details and optional avatar photo.
  Future<AppUser> updateProfile({
    required String displayName,
    String? email,
    String? phoneNumber,
    Uint8List? photoBytes,
    String? photoFileName,
    bool removePhoto = false,
  });

  /// Sends a password reset email to [email].
  Future<void> sendPasswordResetEmail({required String email});

  /// Signs out the current user.
  Future<void> signOut();
}
