import 'package:kandit/core/error/error_mapper.dart';

import '../../domain/entities/feedback_submission.dart';
import '../../domain/repositories/support_repository.dart';
import '../datasources/support_firestore_datasource.dart';

/// [SupportRepository] backed by Cloud Firestore.
class SupportRepositoryImpl implements SupportRepository {
  const SupportRepositoryImpl(this._dataSource);

  final SupportFirestoreDataSource _dataSource;

  @override
  Stream<List<FeedbackSubmission>> watchUserFeedback(String userId) {
    return _dataSource
        .watchUserFeedback(userId)
        .handleError((Object error) => throw mapToFailure(error));
  }

  @override
  Future<FeedbackSubmission> submitFeedback({
    required String userId,
    required String userName,
    required String userEmail,
    required FeedbackCategory category,
    required String subject,
    required String message,
  }) async {
    try {
      return await _dataSource.submitFeedback(
        userId: userId,
        userName: userName,
        userEmail: userEmail,
        category: category,
        subject: subject,
        message: message,
      );
    } catch (error) {
      throw mapToFailure(error);
    }
  }
}
