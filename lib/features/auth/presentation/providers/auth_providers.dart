import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/onboarding_repository.dart';
import '../../domain/usecases/send_password_reset_usecase.dart';
import '../../domain/usecases/sign_in_usecase.dart';
import '../../domain/usecases/sign_in_with_google_usecase.dart';
import '../../domain/usecases/sign_out_usecase.dart';
import '../../domain/usecases/sign_up_usecase.dart';
import '../../domain/usecases/update_profile_usecase.dart';
import '../../../../core/error/failure.dart';

/// Overridden in the composition root (`lib/app`) and in tests.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => throw UnimplementedError(
    'authRepositoryProvider must be overridden in ProviderScope.',
  ),
);

/// Overridden in the composition root (`lib/app`) and in tests.
final onboardingRepositoryProvider = Provider<OnboardingRepository>(
  (ref) => throw UnimplementedError(
    'onboardingRepositoryProvider must be overridden in ProviderScope.',
  ),
);

final signInUseCaseProvider = Provider<SignInUseCase>(
  (ref) => SignInUseCase(ref.watch(authRepositoryProvider)),
);

final signInWithGoogleUseCaseProvider = Provider<SignInWithGoogleUseCase>(
  (ref) => SignInWithGoogleUseCase(ref.watch(authRepositoryProvider)),
);

final signUpUseCaseProvider = Provider<SignUpUseCase>(
  (ref) => SignUpUseCase(ref.watch(authRepositoryProvider)),
);

final sendPasswordResetUseCaseProvider = Provider<SendPasswordResetUseCase>(
  (ref) => SendPasswordResetUseCase(ref.watch(authRepositoryProvider)),
);

final signOutUseCaseProvider = Provider<SignOutUseCase>(
  (ref) => SignOutUseCase(ref.watch(authRepositoryProvider)),
);

final updateProfileUseCaseProvider = Provider<UpdateProfileUseCase>(
  (ref) => UpdateProfileUseCase(ref.watch(authRepositoryProvider)),
);

/// Live stream of the signed-in [AppUser] (or `null` when signed out).
final authStateChangesProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authRepositoryProvider).watchAuthState();
});

/// Signed-in user's UID, used so Firestore stream providers only resubscribe
/// when the active account changes rather than on profile field edits.
final currentUserIdProvider = Provider<String?>((ref) {
  final authUid = ref.watch(
    authStateChangesProvider.select((async) => async.asData?.value?.uid),
  );
  return authUid ?? ref.read(authRepositoryProvider).currentUser?.uid;
});

/// Tracks whether the user has completed onboarding.
class OnboardingCompletedNotifier extends Notifier<bool> {
  @override
  bool build() {
    return ref.watch(onboardingRepositoryProvider).isOnboardingCompleted();
  }

  Future<void> completeOnboarding() async {
    await ref.read(onboardingRepositoryProvider).setOnboardingCompleted(true);
    if (ref.mounted) {
      state = true;
    }
  }
}

final onboardingCompletedProvider =
    NotifierProvider<OnboardingCompletedNotifier, bool>(
  OnboardingCompletedNotifier.new,
);

/// Immutable UI state for auth form submissions.
class AuthActionState {
  const AuthActionState({
    this.isLoading = false,
    this.errorMessage,
    this.successMessage,
  });

  final bool isLoading;
  final String? errorMessage;
  final String? successMessage;

  AuthActionState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    String? successMessage,
    bool clearSuccess = false,
  }) {
    return AuthActionState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}

/// Coordinates authentication actions and surfaces friendly errors to UI.
class AuthController extends Notifier<AuthActionState> {
  @override
  AuthActionState build() => const AuthActionState();

  void clearMessages() {
    state = state.copyWith(clearError: true, clearSuccess: true);
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    state = const AuthActionState(isLoading: true);
    try {
      await ref.read(signInUseCaseProvider)(
        email: email,
        password: password,
      );
      if (ref.mounted) {
        state = const AuthActionState();
      }
      return true;
    } catch (error) {
      if (ref.mounted) {
        state = AuthActionState(errorMessage: _messageFor(error));
      }
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    state = const AuthActionState(isLoading: true);
    try {
      await ref.read(signInWithGoogleUseCaseProvider)();
      if (ref.mounted) {
        state = const AuthActionState();
      }
      return true;
    } on AuthCancelledFailure {
      if (ref.mounted) {
        state = const AuthActionState();
      }
      return false;
    } catch (error) {
      if (ref.mounted) {
        state = AuthActionState(errorMessage: _messageFor(error));
      }
      return false;
    }
  }

  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
    String? phoneNumber,
  }) async {
    state = const AuthActionState(isLoading: true);
    try {
      await ref.read(signUpUseCaseProvider)(
        fullName: fullName,
        email: email,
        password: password,
        phoneNumber: phoneNumber,
      );
      if (ref.mounted) {
        state = const AuthActionState();
      }
      return true;
    } catch (error) {
      if (ref.mounted) {
        state = AuthActionState(errorMessage: _messageFor(error));
      }
      return false;
    }
  }

  Future<bool> sendPasswordReset({required String email}) async {
    state = const AuthActionState(isLoading: true);
    try {
      await ref.read(sendPasswordResetUseCaseProvider)(email: email);
      if (ref.mounted) {
        state = const AuthActionState(
          successMessage:
              'Password reset link sent. Please check your inbox and spam folder.',
        );
      }
      return true;
    } catch (error) {
      if (ref.mounted) {
        state = AuthActionState(errorMessage: _messageFor(error));
      }
      return false;
    }
  }

  Future<bool> updateProfile({
    required String displayName,
    String? email,
    String? phoneNumber,
    Uint8List? photoBytes,
    String? photoFileName,
    bool removePhoto = false,
  }) async {
    state = const AuthActionState(isLoading: true);
    try {
      await ref.read(updateProfileUseCaseProvider)(
        displayName: displayName,
        email: email,
        phoneNumber: phoneNumber,
        photoBytes: photoBytes,
        photoFileName: photoFileName,
        removePhoto: removePhoto,
      );
      if (ref.mounted) {
        state = const AuthActionState(
          successMessage: 'Profile updated successfully.',
        );
      }
      return true;
    } catch (error) {
      if (ref.mounted) {
        state = AuthActionState(errorMessage: _messageFor(error));
      }
      return false;
    }
  }

  Future<void> signOut() async {
    state = const AuthActionState(isLoading: true);
    try {
      await ref.read(signOutUseCaseProvider)();
      if (ref.mounted) {
        state = const AuthActionState();
      }
    } catch (error) {
      if (ref.mounted) {
        state = AuthActionState(errorMessage: _messageFor(error));
      }
    }
  }

  String _messageFor(Object error) {
    if (error is Failure) return error.message;
    return 'Something went wrong. Please try again.';
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthActionState>(AuthController.new);
