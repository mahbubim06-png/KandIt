import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:firebase_core/firebase_core.dart' show FirebaseException;

import 'failure.dart';

/// Converts any error thrown while talking to Firebase into a [Failure].
///
/// Used by repository implementations in the data layer, so Firebase types
/// never reach the domain or presentation layers.
Failure mapToFailure(Object error) {
  if (error is Failure) return error;
  if (error is FirebaseAuthException) return _fromAuth(error);
  if (error is FirebaseException) return _fromFirebase(error);
  if (error is SocketException || error is TimeoutException) {
    return NetworkFailure(
      'No internet connection. Please try again.',
      cause: error,
    );
  }
  return UnknownFailure('Something went wrong. Please try again.', cause: error);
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
    case 'weak-password':
      return AuthFailure('Please choose a stronger password.', cause: e);
    case 'requires-recent-login':
      return AuthFailure('Please sign in again to continue.', cause: e);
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