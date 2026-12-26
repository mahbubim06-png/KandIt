import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/feedback_submission.dart';

/// Firestore serialization wrapper for [FeedbackSubmission].
class FeedbackSubmissionModel extends FeedbackSubmission {
  const FeedbackSubmissionModel({
    required super.id,
    required super.userId,
    required super.category,
    required super.subject,
    required super.message,
    required super.status,
    required super.createdAt,
    super.userName,
    super.userEmail,
  });

  factory FeedbackSubmissionModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return FeedbackSubmissionModel.fromMap(doc.data() ?? const {}, id: doc.id);
  }

  factory FeedbackSubmissionModel.fromMap(
    Map<String, dynamic> map, {
    required String id,
  }) {
    final rawCreated = map['createdAt'];
    final createdAt = rawCreated is Timestamp
        ? rawCreated.toDate()
        : rawCreated is DateTime
            ? rawCreated
            : DateTime.now();

    return FeedbackSubmissionModel(
      id: id,
      userId: (map['userId'] as String?) ?? '',
      userName: map['userName'] as String?,
      userEmail: map['userEmail'] as String?,
      category: FeedbackCategory.fromName(map['category'] as String?),
      subject: (map['subject'] as String?) ?? '',
      message: (map['message'] as String?) ?? '',
      status: (map['status'] as String?) ?? 'submitted',
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toCreateMap() {
    return <String, dynamic>{
      'userId': userId,
      if (userName != null && userName!.isNotEmpty) 'userName': userName,
      if (userEmail != null && userEmail!.isNotEmpty) 'userEmail': userEmail,
      'category': category.name,
      'subject': subject,
      'message': message,
      'status': status,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
