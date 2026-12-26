import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart'
    show GoogleSignInException, GoogleSignInExceptionCode;
import 'package:http/http.dart' show ClientException;
import 'package:kandit/core/error/error_mapper.dart';
import 'package:kandit/core/error/failure.dart';

void main() {
  group('mapToFailure', () {
    test('returns an existing Failure unchanged', () {
      const original = NotFoundFailure('missing');
      expect(mapToFailure(original), same(original));
    });

    test('maps wrong credentials to AuthFailure', () {
      final failure = mapToFailure(
        FirebaseAuthException(code: 'wrong-password'),
      );
      expect(failure, isA<AuthFailure>());
      expect(failure.message, 'Incorrect email or password.');
    });

    test('maps an email that is already registered to AuthFailure', () {
      final failure = mapToFailure(
        FirebaseAuthException(code: 'email-already-in-use'),
      );
      expect(failure, isA<AuthFailure>());
      expect(failure.message, 'An account already exists for this email.');
    });

    test('maps an auth network error to NetworkFailure', () {
      final failure = mapToFailure(
        FirebaseAuthException(code: 'network-request-failed'),
      );
      expect(failure, isA<NetworkFailure>());
    });

    test('maps Firestore permission-denied to PermissionFailure', () {
      final failure = mapToFailure(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
      );
      expect(failure, isA<PermissionFailure>());
    });

    test('maps Storage object-not-found to NotFoundFailure', () {
      final failure = mapToFailure(
        FirebaseException(plugin: 'firebase_storage', code: 'object-not-found'),
      );
      expect(failure, isA<NotFoundFailure>());
    });

    test('maps unavailable to NetworkFailure', () {
      final failure = mapToFailure(
        FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
      );
      expect(failure, isA<NetworkFailure>());
    });

    test('maps socket errors, client exceptions, and timeouts to NetworkFailure',
        () {
      expect(
        mapToFailure(const SocketException('offline')),
        isA<NetworkFailure>(),
      );
      expect(mapToFailure(TimeoutException('slow')), isA<NetworkFailure>());
      expect(
        mapToFailure(ClientException('connection reset')),
        isA<NetworkFailure>(),
      );
    });

    test('maps anything else to UnknownFailure and keeps the cause', () {
      final cause = StateError('boom');
      final failure = mapToFailure(cause);
      expect(failure, isA<UnknownFailure>());
      expect(failure.cause, same(cause));
    });

    test('maps GoogleSignInException canceled to AuthCancelledFailure', () {
      final failure = mapToFailure(
        const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
      );
      expect(failure, isA<AuthCancelledFailure>());
    });

    test('maps GoogleSignInException configuration error to AuthFailure', () {
      final failure = mapToFailure(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.clientConfigurationError,
        ),
      );
      expect(failure, isA<AuthFailure>());
    });

    test('maps account-exists-with-different-credential to AuthFailure', () {
      final failure = mapToFailure(
        FirebaseAuthException(code: 'account-exists-with-different-credential'),
      );
      expect(failure, isA<AuthFailure>());
    });
  });
}