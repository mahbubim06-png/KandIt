import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kandit/core/error/failure.dart';
import 'package:kandit/features/auth/presentation/providers/auth_providers.dart';

import '../../domain/entities/feedback_submission.dart';
import '../../domain/repositories/support_repository.dart';

/// Overridden in the composition root (`lib/app/di/app_providers.dart`) and tests.
final supportRepositoryProvider = Provider<SupportRepository>(
  (ref) => throw UnimplementedError(
    'supportRepositoryProvider must be overridden in ProviderScope.',
  ),
);

/// Live stream of feedback submissions created by the current user.
final userFeedbackProvider =
    StreamProvider.autoDispose<List<FeedbackSubmission>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value(const <FeedbackSubmission>[]);
  return ref.watch(supportRepositoryProvider).watchUserFeedback(userId);
});

class FeedbackFormState {
  const FeedbackFormState({
    this.isSubmitting = false,
    this.errorMessage,
    this.successMessage,
  });

  final bool isSubmitting;
  final String? errorMessage;
  final String? successMessage;
}

class FeedbackController extends Notifier<FeedbackFormState> {
  @override
  FeedbackFormState build() => const FeedbackFormState();

  void clearMessages() {
    state = const FeedbackFormState();
  }

  Future<bool> submit({
    required FeedbackCategory category,
    required String subject,
    required String message,
  }) async {
    final user = ref.read(authStateChangesProvider).asData?.value ??
        ref.read(authRepositoryProvider).currentUser;
    if (user == null) {
      state = const FeedbackFormState(
        errorMessage: 'Please sign in before submitting feedback.',
      );
      return false;
    }

    state = const FeedbackFormState(isSubmitting: true);
    try {
      await ref.read(supportRepositoryProvider).submitFeedback(
            userId: user.uid,
            userName: user.displayName,
            userEmail: user.email,
            category: category,
            subject: subject,
            message: message,
          );
      if (ref.mounted) {
        state = const FeedbackFormState(
          successMessage:
              'Thank you! Your feedback has been saved for the KandIt team.',
        );
      }
      return true;
    } catch (error) {
      final msg = error is Failure
          ? error.message
          : 'Could not send feedback. Please try again.';
      if (ref.mounted) {
        state = FeedbackFormState(errorMessage: msg);
      }
      return false;
    }
  }
}

final feedbackControllerProvider =
    NotifierProvider<FeedbackController, FeedbackFormState>(
  FeedbackController.new,
);
