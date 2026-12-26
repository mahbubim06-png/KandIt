import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:google_sign_in/google_sign_in.dart'
    show GoogleSignInException, GoogleSignInExceptionCode;
import 'package:http/http.dart' show ClientException;

import 'failure.dart';

/// Converts any error thrown while talking to Firebase or remote HTTP services
/// into a [Failure].
///
/// Used by repository implementations in the data layer, so Firebase or HTTP
/// types never reach the domain or presentation layers.
Failure mapToFailure(Object error) {
  if (error is Failure) return error;
  if (error is GoogleSignInException) return _fromGoogleSignIn(error);
  if (error is FirebaseAuthException) return _fromAuth(error);
  if (error is FirebaseException) return _fromFirebase(error);
  if (error is SocketException ||
      error is TimeoutException ||
      error is ClientException) {
    return NetworkFailure(
      'No internet connection. Please try again.',
      cause: error,
    );
  }
  return UnknownFailure('Something went wrong. Please try again.', cause: error);
}

Failure _fromGoogleSignIn(GoogleSignInException e) {
  switch (e.code) {
    case GoogleSignInExceptionCode.canceled:
      return AuthCancelledFailure('Google sign-in was cancelled.', cause: e);
    case GoogleSignInExceptionCode.interrupted:
    case GoogleSignInExceptionCode.uiUnavailable:
      return AuthFailure(
        'Google sign-in was interrupted. Please try again.',
        cause: e,
      );
    case GoogleSignInExceptionCode.clientConfigurationError:
    case GoogleSignInExceptionCode.providerConfigurationError:
      return AuthFailure(
        'Google Sign-In is not configured properly. Please check your setup.',
        cause: e,
      );
    case GoogleSignInExceptionCode.userMismatch:
      return AuthFailure(
        'Google account mismatch. Please sign out and try again.',
        cause: e,
      );
    case GoogleSignInExceptionCode.unknownError:
      return AuthFailure(
        'Google sign-in failed. Please try again.',
        cause: e,
      );
  }
}

Failure _fromAuth(FirebaseAuthException e) {
  switch (e.code) {
    case 'invalid-email':
      return AuthFailure('Please enter a valid email address.', cause: e);
    case 'user-disabled':
      return AuthFailure('This account has been disabled.', cause: e);
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return AuthFailure('Incorrect email or password.', cause: e);
    case 'email-already-in-use':
      return AuthFailure('An account already exists for this email.', cause: e);
    case 'account-exists-with-different-credential':
      return AuthFailure(
        'An account already exists with the same email using a different sign-in method.',
        cause: e,
      );
    case 'popup-closed-by-user':
    case 'cancelled-popup-request':
      return AuthCancelledFailure('Google sign-in was cancelled.', cause: e);
    case 'weak-password':
      return AuthFailure('Please choose a stronger password.', cause: e);
    case 'requires-recent-login':
      return AuthFailure('Please sign in again to continue.', cause: e);
    case 'operation-not-allowed':
      return AuthFailure(
        'This update requires recent sign-in or email verification.',
        cause: e,
      );
    case 'too-many-requests':
      return AuthFailure(
        'Too many attempts. Please try again later.',
        cause: e,
      );
    case 'network-request-failed':
      return NetworkFailure(
        'No internet connection. Please try again.',
        cause: e,
      );
    default:
      return AuthFailure('Authentication failed. Please try again.', cause: e);
  }
}

Failure _fromFirebase(FirebaseException e) {
  switch (e.code) {
    case 'permission-denied':
    case 'unauthenticated':
    case 'unauthorized':
      return PermissionFailure(
        'You do not have permission to do that.',
        cause: e,
      );
    case 'not-found':
    case 'object-not-found':
      return NotFoundFailure(
        'We could not find what you were looking for.',
        cause: e,
      );
    case 'unavailable':
    case 'deadline-exceeded':
    case 'retry-limit-exceeded':
      return NetworkFailure(
        'Network problem. Please check your connection and try again.',
        cause: e,
      );
    case 'already-exists':
      return ValidationFailure('This already exists.', cause: e);
    case 'canceled':
      return UnknownFailure('The operation was cancelled.', cause: e);
    default:
      return UnknownFailure(
        'Something went wrong. Please try again.',
        cause: e,
      );
  }
}