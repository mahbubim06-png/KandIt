import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException, User;
import 'package:kandit/core/error/error_mapper.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/firebase_auth_datasource.dart';
import '../datasources/profile_photo_remote_datasource.dart';
import '../datasources/user_firestore_datasource.dart';
import '../models/app_user_model.dart';

/// [AuthRepository] backed by Firebase Authentication, Cloud Firestore, and
/// the Supabase `upload-profile-photo` Edge Function (for avatar storage).
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required FirebaseAuthDataSource authDataSource,
    required UserFirestoreDataSource userDataSource,
    ProfilePhotoRemoteDataSource? profilePhotoDataSource,
  })  : _authDataSource = authDataSource,
        _userDataSource = userDataSource,
        _profilePhotoDataSource =
            profilePhotoDataSource ?? ProfilePhotoRemoteDataSource();

  final FirebaseAuthDataSource _authDataSource;
  final UserFirestoreDataSource _userDataSource;
  final ProfilePhotoRemoteDataSource _profilePhotoDataSource;
  final StreamController<AppUser?> _profileUpdates =
      StreamController<AppUser?>.broadcast();

  void dispose() {
    _profilePhotoDataSource.dispose();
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

      final hasNewPhoto =
          !removePhoto && photoBytes != null && photoBytes.isNotEmpty;
      String? uploadedPhotoUrl;
      if (hasNewPhoto || removePhoto) {
        final idToken = await current.getIdToken();
        if (idToken == null || idToken.trim().isEmpty) {
          throw FirebaseAuthException(
            code: 'requires-recent-login',
            message: 'Please sign in again to update your profile photo.',
          );
        }

        if (removePhoto) {
          await _profilePhotoDataSource.deletePhoto(firebaseIdToken: idToken);
        } else if (photoBytes != null && photoBytes.isNotEmpty) {
          uploadedPhotoUrl = await _profilePhotoDataSource.uploadPhoto(
            firebaseIdToken: idToken,
            bytes: photoBytes,
            fileName: photoFileName,
          );
        }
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
