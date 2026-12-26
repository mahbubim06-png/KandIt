import 'dart:async';
import 'dart:typed_data';

import 'package:kandit/core/error/failure.dart';
import 'package:kandit/features/auth/domain/entities/app_user.dart';
import 'package:kandit/features/auth/domain/repositories/auth_repository.dart';
import 'package:kandit/features/auth/domain/repositories/onboarding_repository.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    AppUser? initialUser,
    this.nextFailure,
    this.actionDelay = Duration.zero,
  }) : _currentUser = initialUser;

  AppUser? _currentUser;
  Failure? nextFailure;
  Duration actionDelay;

  final StreamController<AppUser?> _controller =
      StreamController<AppUser?>.broadcast();

  String? lastSignInEmail;
  String? lastSignUpFullName;
  String? lastSignUpEmail;
  String? lastSignUpPhone;
  String? lastResetEmail;
  int googleSignInCount = 0;
  int signOutCount = 0;

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Stream<AppUser?> watchAuthState() async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    lastSignInEmail = email;
    if (actionDelay > Duration.zero) {
      await Future<void>.delayed(actionDelay);
    }
    if (nextFailure != null) throw nextFailure!;

    _currentUser = AppUser(
      uid: 'uid-1',
      email: email,
      displayName: 'Alex Rivera',
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    googleSignInCount++;
    if (actionDelay > Duration.zero) {
      await Future<void>.delayed(actionDelay);
    }
    if (nextFailure != null) throw nextFailure!;

    _currentUser = const AppUser(
      uid: 'uid-google-1',
      email: 'google.user@kandit.app',
      displayName: 'Taylor Google',
      photoUrl: 'https://example.com/google-avatar.png',
      isEmailVerified: true,
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<AppUser> signUpWithEmail({
    required String fullName,
    required String email,
    required String password,
    String? phoneNumber,
  }) async {
    lastSignUpFullName = fullName;
    lastSignUpEmail = email;
    lastSignUpPhone = phoneNumber;
    if (actionDelay > Duration.zero) {
      await Future<void>.delayed(actionDelay);
    }
    if (nextFailure != null) throw nextFailure!;

    _currentUser = AppUser(
      uid: 'uid-new',
      email: email,
      displayName: fullName,
      phoneNumber: phoneNumber,
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<AppUser> updateProfile({
    required String displayName,
    String? email,
    String? phoneNumber,
    Uint8List? photoBytes,
    String? photoFileName,
    bool removePhoto = false,
  }) async {
    if (actionDelay > Duration.zero) {
      await Future<void>.delayed(actionDelay);
    }
    if (nextFailure != null) throw nextFailure!;
    final current = _currentUser;
    if (current == null) {
      throw const AuthFailure('No signed-in user.');
    }
    _currentUser = current.copyWith(
      displayName: displayName,
      email: (email != null && email.isNotEmpty) ? email : current.email,
      phoneNumber: phoneNumber ?? '',
      photoUrl: removePhoto
          ? ''
          : (photoBytes != null
              ? 'https://example.com/avatar.jpg'
              : current.photoUrl),
      updatedAt: DateTime.now(),
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    lastResetEmail = email;
    if (actionDelay > Duration.zero) {
      await Future<void>.delayed(actionDelay);
    }
    if (nextFailure != null) throw nextFailure!;
  }

  @override
  Future<void> signOut() async {
    signOutCount++;
    if (actionDelay > Duration.zero) {
      await Future<void>.delayed(actionDelay);
    }
    _currentUser = null;
    _controller.add(null);
  }

  void dispose() {
    _controller.close();
  }
}

class FakeOnboardingRepository implements OnboardingRepository {
  FakeOnboardingRepository({bool completed = false}) : _completed = completed;

  bool _completed;
  int setCalls = 0;

  @override
  bool isOnboardingCompleted() => _completed;

  @override
  Future<void> setOnboardingCompleted(bool completed) async {
    setCalls++;
    _completed = completed;
  }
}
