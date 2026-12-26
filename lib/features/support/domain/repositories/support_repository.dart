import '../entities/feedback_submission.dart';

/// Contract for submitting and reading user support feedback in Firestore.
abstract interface class SupportRepository {
  Stream<List<FeedbackSubmission>> watchUserFeedback(String userId);

  Future<FeedbackSubmission> submitFeedback({
    required String userId,
    required String userName,
    required String userEmail,
    required FeedbackCategory category,
    required String subject,
    required String message,
  });
}
