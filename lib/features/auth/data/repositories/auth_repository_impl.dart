import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException, User;
import 'package:firebase_storage/firebase_storage.dart';
import 'package:kandit/core/error/error_mapper.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/firebase_auth_datasource.dart';
import '../datasources/user_firestore_datasource.dart';
import '../models/app_user_model.dart';

/// [AuthRepository] backed by Firebase Authentication, Cloud Firestore, and
/// Firebase Storage (for user avatar uploads).
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required FirebaseAuthDataSource authDataSource,
    required UserFirestoreDataSource userDataSource,
    FirebaseStorage? storage,
  })  : _authDataSource = authDataSource,
        _userDataSource = userDataSource,
        _storage = storage;

  final FirebaseAuthDataSource _authDataSource;
  final UserFirestoreDataSource _userDataSource;
  final FirebaseStorage? _storage;
  final StreamController<AppUser?> _profileUpdates =
      StreamController<AppUser?>.broadcast();

  void dispose() {
    _profileUpdates.close();
  }

  @override
  AppUser? get currentUser {
    final user = _authDataSource.currentUser;
    if (user == null) return null;
    return AppUserModel.fromFirebaseUser(user);
  }

  @override
  Stream<AppUser?> watchAuthState() {
    final controller = StreamController<AppUser?>();
    StreamSubscription<User?>? authSub;
    StreamSubscription<AppUser?>? profileSub;

    controller.onListen = () {
      authSub = _authDataSource.authStateChanges().listen(
        (firebaseUser) async {
          if (firebaseUser == null) {
            if (!controller.isClosed) controller.add(null);
            return;
          }
          final hydrated = await _hydrateProfile(firebaseUser);
          if (!controller.isClosed) controller.add(hydrated);
        },
        onError: (Object error, StackTrace stack) {
          if (!controller.isClosed) controller.addError(error, stack);
        },
      );
      profileSub = _profileUpdates.stream.listen((updated) {
        if (!controller.isClosed) controller.add(updated);
      });
    };

    controller.onCancel = () async {
      await authSub?.cancel();
      await profileSub?.cancel();
      await controller.close();
    };

    return controller.stream;
  }

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final firebaseUser = await _authDataSource.signInWithEmail(
        email: email,
        password: password,
      );
      return _hydrateProfile(firebaseUser);
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    try {
      final firebaseUser = await _authDataSource.signInWithGoogle();
      final hydrated = await _hydrateProfile(firebaseUser);
      if (!_profileUpdates.isClosed) {
        _profileUpdates.add(hydrated);
      }
      return hydrated;
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  @override
  Future<AppUser> signUpWithEmail({
    required String fullName,
    required String email,
    required String password,
    String? phoneNumber,
  }) async {
    try {
      final firebaseUser = await _authDataSource.signUpWithEmail(
        fullName: fullName,
        email: email,
        password: password,
      );
      final profile = AppUserModel.fromFirebaseUser(
        firebaseUser,
        fallbackName: fullName,
        phoneNumber: phoneNumber,
      );
      await _userDataSource.createUserProfile(profile);
      return profile;
    } catch (error) {
      throw mapToFailure(error);
    }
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
    try {
      final current = _authDataSource.currentUser;
      if (current == null) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'Please sign in to update your profile.',
        );
      }

      String? uploadedPhotoUrl;
      if (!removePhoto &&
          photoBytes != null &&
          photoBytes.isNotEmpty &&
          _storage != null) {
        final lower = (photoFileName ?? '').toLowerCase();
        final contentType = lower.endsWith('.png') ? 'image/png' : 'image/jpeg';
        final ext = contentType == 'image/png' ? 'png' : 'jpg';
        final ref = _storage.ref().child(
              'avatars/${current.uid}/avatar_${DateTime.now().millisecondsSinceEpoch}.$ext',
            );
        await ref.putData(photoBytes, SettableMetadata(contentType: contentType));
        uploadedPhotoUrl = await ref.getDownloadURL();
      }

      final updatedFirebaseUser = await _authDataSource.updateProfile(
        displayName: displayName,
        newEmail: email,
        photoUrl: uploadedPhotoUrl,
        removePhoto: removePhoto,
      );

      await _userDataSource.updateUserProfile(
        uid: updatedFirebaseUser.uid,
        email: updatedFirebaseUser.email ?? '',
        displayName: displayName,
        phoneNumber: phoneNumber,
        photoUrl: uploadedPhotoUrl,
        removePhoto: removePhoto,
      );

      final hydrated = await _hydrateProfile(updatedFirebaseUser);
      if (!_profileUpdates.isClosed) {
        _profileUpdates.add(hydrated);
      }
      return hydrated;
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    try {
      await _authDataSource.sendPasswordResetEmail(email: email);
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _authDataSource.signOut();
    } catch (error) {
      throw mapToFailure(error);
    }
  }

  Future<AppUser> _hydrateProfile(User firebaseUser) async {
    final fallback = AppUserModel.fromFirebaseUser(firebaseUser);
    try {
      final stored = await _userDataSource.getUserProfile(firebaseUser.uid);
      if (stored != null) {
        return stored.copyWith(
          email: (firebaseUser.email?.isNotEmpty == true)
              ? firebaseUser.email!
              : stored.email,
          isEmailVerified: firebaseUser.emailVerified,
          photoUrl: stored.photoUrl ?? firebaseUser.photoURL,
        );
      }
      await _userDataSource.createUserProfile(fallback);
      return fallback;
    } catch (_) {
      // Keep authentication resilient if Firestore is temporarily unreachable.
      return fallback;
    }
  }
}
