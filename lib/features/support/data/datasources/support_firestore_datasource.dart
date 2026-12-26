import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/feedback_submission.dart';
import '../models/feedback_submission_model.dart';

/// Cloud Firestore datasource for `feedback/{feedbackId}`.
class SupportFirestoreDataSource {
  const SupportFirestoreDataSource(this._firestore);

  static const String feedbackCollection = 'feedback';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _feedback =>
      _firestore.collection(feedbackCollection);

  Stream<List<FeedbackSubmission>> watchUserFeedback(String userId) {
    return _feedback
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map(FeedbackSubmissionModel.fromFirestore)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<FeedbackSubmission> submitFeedback({
    required String userId,
    required String userName,
    required String userEmail,
    required FeedbackCategory category,
    required String subject,
    required String message,
  }) async {
    final docRef = _feedback.doc();
    final model = FeedbackSubmissionModel(
      id: docRef.id,
      userId: userId,
      userName: userName.trim(),
      userEmail: userEmail.trim(),
      category: category,
      subject: subject.trim(),
      message: message.trim(),
      status: 'submitted',
      createdAt: DateTime.now(),
    );
    await docRef.set(model.toCreateMap());
    return model;
  }
}
