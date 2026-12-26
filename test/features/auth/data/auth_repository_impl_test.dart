import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:kandit/core/error/failure.dart';
import 'package:kandit/features/auth/data/datasources/firebase_auth_datasource.dart';
import 'package:kandit/features/auth/data/datasources/user_firestore_datasource.dart';
import 'package:kandit/features/auth/data/models/app_user_model.dart';
import 'package:kandit/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:kandit/features/auth/domain/usecases/sign_in_with_google_usecase.dart';

class _FakeUserMetadata implements UserMetadata {
  _FakeUserMetadata(this._creationTime);

  final DateTime? _creationTime;

  @override
  DateTime? get creationTime => _creationTime;

  @override
  DateTime? get lastSignInTime => _creationTime;
}

class _FakeFirebaseUser implements User {
  _FakeFirebaseUser({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoURL,
  });

  @override
  final String uid;

  @override
  final String? email;

  @override
  final String? displayName;

  @override
  final String? photoURL;

  @override
  bool get emailVerified => true;

  @override
  String? get phoneNumber => null;

  @override
  UserMetadata get metadata => _FakeUserMetadata(DateTime.utc(2026, 12, 25));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFirebaseAuthDataSource implements FirebaseAuthDataSource {
  User? googleUser;
  Object? nextError;
  User? current;

  @override
  User? get currentUser => current;

  @override
  Stream<User?> authStateChanges() => Stream<User?>.value(current);

  @override
  Future<User> signInWithGoogle() async {
    if (nextError != null) throw nextError!;
    current = googleUser;
    return googleUser!;
  }

  @override
  Future<void> signOut() async {
    current = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUserFirestoreDataSource implements UserFirestoreDataSource {
  final Map<String, AppUserModel> profiles = <String, AppUserModel>{};
  int createCalls = 0;

  @override
  Future<AppUserModel?> getUserProfile(String uid) async => profiles[uid];

  @override
  Future<void> createUserProfile(AppUserModel profile) async {
    if (profiles.containsKey(profile.uid)) return;
    createCalls++;
    profiles[profile.uid] = profile;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('AuthRepositoryImpl.signInWithGoogle', () {
    test('creates Firestore user profile for a new Google user', () async {
      final authDs = _FakeFirebaseAuthDataSource()
        ..googleUser = _FakeFirebaseUser(
          uid: 'google-uid-1',
          email: 'alex.google@kandit.app',
          displayName: 'Alex Google',
          photoURL: 'https://lh3.googleusercontent.com/avatar.jpg',
        );
      final userDs = _FakeUserFirestoreDataSource();
      final repo = AuthRepositoryImpl(
        authDataSource: authDs,
        userDataSource: userDs,
      );
      addTearDown(repo.dispose);

      final useCase = SignInWithGoogleUseCase(repo);
      final user = await useCase();

      expect(user.uid, 'google-uid-1');
      expect(user.email, 'alex.google@kandit.app');
      expect(user.displayName, 'Alex Google');
      expect(user.photoUrl, 'https://lh3.googleusercontent.com/avatar.jpg');
      expect(user.isEmailVerified, isTrue);
      expect(userDs.createCalls, 1);
      expect(userDs.profiles['google-uid-1']?.email, 'alex.google@kandit.app');
    });

    test('preserves existing Firestore profile details on returning Google sign-in',
        () async {
      final authDs = _FakeFirebaseAuthDataSource()
        ..googleUser = _FakeFirebaseUser(
          uid: 'existing-uid',
          email: 'existing@kandit.app',
          displayName: 'Google Name',
          photoURL: 'https://lh3.googleusercontent.com/new.jpg',
        );
      final userDs = _FakeUserFirestoreDataSource()
        ..profiles['existing-uid'] = const AppUserModel(
          uid: 'existing-uid',
          email: 'existing@kandit.app',
          displayName: 'Custom KandIt Name',
          phoneNumber: '+15550001111',
        );
      final repo = AuthRepositoryImpl(
        authDataSource: authDs,
        userDataSource: userDs,
      );
      addTearDown(repo.dispose);

      final user = await repo.signInWithGoogle();

      expect(user.displayName, 'Custom KandIt Name');
      expect(user.phoneNumber, '+15550001111');
      expect(user.photoUrl, 'https://lh3.googleusercontent.com/new.jpg');
      expect(user.isEmailVerified, isTrue);
      expect(userDs.createCalls, 0);
    });

    test('maps GoogleSignInException canceled to AuthCancelledFailure', () async {
      final authDs = _FakeFirebaseAuthDataSource()
        ..nextError = const GoogleSignInException(
          code: GoogleSignInExceptionCode.canceled,
        );
      final userDs = _FakeUserFirestoreDataSource();
      final repo = AuthRepositoryImpl(
        authDataSource: authDs,
        userDataSource: userDs,
      );
      addTearDown(repo.dispose);

      expect(
        repo.signInWithGoogle(),
        throwsA(isA<AuthCancelledFailure>()),
      );
    });

    test('maps account-exists-with-different-credential to AuthFailure', () async {
      final authDs = _FakeFirebaseAuthDataSource()
        ..nextError = FirebaseAuthException(
          code: 'account-exists-with-different-credential',
        );
      final userDs = _FakeUserFirestoreDataSource();
      final repo = AuthRepositoryImpl(
        authDataSource: authDs,
        userDataSource: userDs,
      );
      addTearDown(repo.dispose);

      expect(
        repo.signInWithGoogle(),
        throwsA(isA<AuthFailure>()),
      );
    });
  });
}
