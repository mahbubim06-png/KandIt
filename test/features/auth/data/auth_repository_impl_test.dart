import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:kandit/core/error/failure.dart';
import 'package:kandit/features/auth/data/datasources/firebase_auth_datasource.dart';
import 'package:kandit/features/auth/data/datasources/profile_photo_remote_datasource.dart';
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
    this.idToken = 'firebase-id-token-123',
  });

  @override
  final String uid;

  @override
  String? email;

  @override
  String? displayName;

  @override
  String? photoURL;

  final String? idToken;

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async => idToken;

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
  Future<User> updateProfile({
    required String displayName,
    String? newEmail,
    String? photoUrl,
    bool removePhoto = false,
  }) async {
    final user = current! as _FakeFirebaseUser;
    user.displayName = displayName;
    if (removePhoto) {
      user.photoURL = null;
    } else if (photoUrl != null && photoUrl.isNotEmpty) {
      user.photoURL = photoUrl;
    }
    return user;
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
  Future<void> updateUserProfile({
    required String uid,
    required String email,
    required String displayName,
    String? phoneNumber,
    String? photoUrl,
    bool removePhoto = false,
  }) async {
    final existing = profiles[uid];
    profiles[uid] = AppUserModel(
      uid: uid,
      email: email,
      displayName: displayName,
      phoneNumber: phoneNumber,
      photoUrl: removePhoto ? null : (photoUrl ?? existing?.photoUrl),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProfilePhotoRemoteDataSource
    implements ProfilePhotoRemoteDataSource {
  String? uploadedToken;
  Uint8List? uploadedBytes;
  String? uploadedFileName;
  String returnedUrl =
      'https://rhscgkrlhfrceukhnbih.supabase.co/storage/v1/object/public/profile-photos/uid-1/avatar_new.png';
  String? deletedToken;
  int deleteCalls = 0;
  Object? nextError;

  @override
  Future<String> uploadPhoto({
    required String firebaseIdToken,
    required Uint8List bytes,
    String? fileName,
  }) async {
    if (nextError != null) throw nextError!;
    uploadedToken = firebaseIdToken;
    uploadedBytes = bytes;
    uploadedFileName = fileName;
    return returnedUrl;
  }

  @override
  Future<void> deletePhoto({required String firebaseIdToken}) async {
    if (nextError != null) throw nextError!;
    deleteCalls++;
    deletedToken = firebaseIdToken;
  }

  @override
  void dispose() {}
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

  group('AuthRepositoryImpl.updateProfile (Supabase Edge Function)', () {
    test('uploads photo with Firebase ID token, persists photoUrl, and emits update',
        () async {
      final firebaseUser = _FakeFirebaseUser(
        uid: 'uid-1',
        email: 'user@kandit.app',
        displayName: 'User One',
        idToken: 'fb-id-token-abc',
      );
      final authDs = _FakeFirebaseAuthDataSource()..current = firebaseUser;
      final userDs = _FakeUserFirestoreDataSource()
        ..profiles['uid-1'] = const AppUserModel(
          uid: 'uid-1',
          email: 'user@kandit.app',
          displayName: 'User One',
        );
      final photoDs = _FakeProfilePhotoRemoteDataSource();
      final repo = AuthRepositoryImpl(
        authDataSource: authDs,
        userDataSource: userDs,
        profilePhotoDataSource: photoDs,
      );
      addTearDown(repo.dispose);

      final emittedFuture = repo.watchAuthState().firstWhere(
            (u) => u?.photoUrl == photoDs.returnedUrl,
          );

      final bytes = Uint8List.fromList([
        0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0, 0, 0, 0,
      ]);
      final updated = await repo.updateProfile(
        displayName: 'User Updated',
        photoBytes: bytes,
        photoFileName: 'avatar.png',
      );

      expect(photoDs.uploadedToken, 'fb-id-token-abc');
      expect(photoDs.uploadedBytes, bytes);
      expect(photoDs.uploadedFileName, 'avatar.png');
      expect(updated.photoUrl, photoDs.returnedUrl);
      expect(userDs.profiles['uid-1']?.photoUrl, photoDs.returnedUrl);
      expect((await emittedFuture)?.photoUrl, photoDs.returnedUrl);
    });

    test('deletes photo via Edge Function DELETE and clears Firestore photoUrl',
        () async {
      final firebaseUser = _FakeFirebaseUser(
        uid: 'uid-1',
        email: 'user@kandit.app',
        displayName: 'User One',
        photoURL: 'https://example.com/old.png',
        idToken: 'fb-id-token-del',
      );
      final authDs = _FakeFirebaseAuthDataSource()..current = firebaseUser;
      final userDs = _FakeUserFirestoreDataSource()
        ..profiles['uid-1'] = const AppUserModel(
          uid: 'uid-1',
          email: 'user@kandit.app',
          displayName: 'User One',
          photoUrl: 'https://example.com/old.png',
        );
      final photoDs = _FakeProfilePhotoRemoteDataSource();
      final repo = AuthRepositoryImpl(
        authDataSource: authDs,
        userDataSource: userDs,
        profilePhotoDataSource: photoDs,
      );
      addTearDown(repo.dispose);

      final emittedFuture = repo.watchAuthState().firstWhere(
            (u) => u != null && u.photoUrl == null,
          );

      final updated = await repo.updateProfile(
        displayName: 'User One',
        removePhoto: true,
      );

      expect(photoDs.deleteCalls, 1);
      expect(photoDs.deletedToken, 'fb-id-token-del');
      expect(updated.photoUrl, isNull);
      expect(userDs.profiles['uid-1']?.photoUrl, isNull);
      expect((await emittedFuture)?.photoUrl, isNull);
    });

    test('does not mutate Firestore when Edge Function upload fails', () async {
      final firebaseUser = _FakeFirebaseUser(
        uid: 'uid-1',
        email: 'user@kandit.app',
        displayName: 'User One',
        photoURL: 'https://example.com/old.png',
      );
      final authDs = _FakeFirebaseAuthDataSource()..current = firebaseUser;
      final userDs = _FakeUserFirestoreDataSource()
        ..profiles['uid-1'] = const AppUserModel(
          uid: 'uid-1',
          email: 'user@kandit.app',
          displayName: 'User One',
          photoUrl: 'https://example.com/old.png',
        );
      final photoDs = _FakeProfilePhotoRemoteDataSource()
        ..nextError = const ValidationFailure('Profile photo must be 5 MB or smaller.');
      final repo = AuthRepositoryImpl(
        authDataSource: authDs,
        userDataSource: userDs,
        profilePhotoDataSource: photoDs,
      );
      addTearDown(repo.dispose);

      await expectLater(
        repo.updateProfile(
          displayName: 'User New Name',
          photoBytes: Uint8List.fromList([1, 2, 3]),
        ),
        throwsA(isA<ValidationFailure>()),
      );
      expect(userDs.profiles['uid-1']?.displayName, 'User One');
      expect(
        userDs.profiles['uid-1']?.photoUrl,
        'https://example.com/old.png',
      );
    });
  });
}
