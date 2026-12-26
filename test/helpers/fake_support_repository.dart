import 'dart:async';

import 'package:kandit/features/support/domain/entities/feedback_submission.dart';
import 'package:kandit/features/support/domain/repositories/support_repository.dart';

class FakeSupportRepository implements SupportRepository {
  FakeSupportRepository({
    List<FeedbackSubmission>? initialSubmissions,
    this.nextError,
  }) : _submissions =
            List<FeedbackSubmission>.from(initialSubmissions ?? const []);

  final List<FeedbackSubmission> _submissions;
  Object? nextError;
  int _counter = 0;

  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Stream<List<FeedbackSubmission>> watchUserFeedback(String userId) async* {
    yield _submissions.where((s) => s.userId == userId).toList();
    await for (final _ in _changes.stream) {
      yield _submissions.where((s) => s.userId == userId).toList();
    }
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
    if (nextError != null) throw nextError!;
    final created = FeedbackSubmission(
      id: 'fb-${++_counter}',
      userId: userId,
      userName: userName,
      userEmail: userEmail,
      category: category,
      subject: subject.trim(),
      message: message.trim(),
      status: 'submitted',
      createdAt: DateTime.now(),
    );
    _submissions.insert(0, created);
    _changes.add(null);
    return created;
  }

  void dispose() {
    _changes.close();
  }
}
