import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

/// Low-level Firebase Authentication and Google Sign-In wrapper.
class FirebaseAuthDataSource {
  FirebaseAuthDataSource(
    this._auth, {
    GoogleSignIn? googleSignIn,
  }) : _googleSignIn = googleSignIn;

  final FirebaseAuth _auth;
  final GoogleSignIn? _googleSignIn;
  Future<void>? _googleInitFuture;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<GoogleSignIn> _ensureGoogleSignInInitialized() async {
    final googleSignIn = _googleSignIn ?? GoogleSignIn.instance;
    _googleInitFuture ??= googleSignIn.initialize();
    try {
      await _googleInitFuture;
    } catch (_) {
      _googleInitFuture = null;
      rethrow;
    }
    return googleSignIn;
  }

  Future<User> signInWithGoogle() async {
    if (kIsWeb) {
      final provider = GoogleAuthProvider()
        ..addScope('email')
        ..setCustomParameters(<String, String>{'prompt': 'select_account'});
      final credential = await _auth.signInWithPopup(provider);
      final user = credential.user;
      if (user == null) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'No authenticated user was returned.',
        );
      }
      return user;
    }

    final googleSignIn = await _ensureGoogleSignInInitialized();
    final googleUser = await googleSignIn.authenticate();
    final idToken = googleUser.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw const GoogleSignInException(
        code: GoogleSignInExceptionCode.clientConfigurationError,
        description:
            'Google Sign-In did not return an ID token. Verify your OAuth client configuration.',
      );
    }

    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final userCredential = await _auth.signInWithCredential(credential);
    final user = userCredential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'No authenticated user was returned.',
      );
    }
    return user;
  }

  Future<User> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'No authenticated user was returned.',
      );
    }
    return user;
  }

  Future<User> signUpWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'operation-not-allowed',
        message: 'Account creation did not return a user.',
      );
    }
    await user.updateDisplayName(fullName);
    await user.reload();
    return _auth.currentUser ?? user;
  }

  Future<User> updateProfile({
    required String displayName,
    String? newEmail,
    String? photoUrl,
    bool removePhoto = false,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'No signed-in user was found.',
      );
    }
    await user.updateDisplayName(displayName);
    if (removePhoto) {
      await user.updatePhotoURL(null);
    } else if (photoUrl != null && photoUrl.isNotEmpty) {
      await user.updatePhotoURL(photoUrl);
    }
    if (newEmail != null &&
        newEmail.isNotEmpty &&
        newEmail.toLowerCase() != (user.email ?? '').toLowerCase()) {
      await user.verifyBeforeUpdateEmail(newEmail);
    }
    await user.reload();
    return _auth.currentUser ?? user;
  }

  Future<void> sendPasswordResetEmail({required String email}) {
    return _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> signOut() async {
    if (!kIsWeb) {
      try {
        final googleSignIn = await _ensureGoogleSignInInitialized();
        await googleSignIn.signOut();
      } catch (_) {
        // Always complete Firebase sign-out even if Google Sign-In cleanup fails.
      }
    }
    await _auth.signOut();
  }
}
