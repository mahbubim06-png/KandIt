/// Categories for Help & Feedback submissions.
enum FeedbackCategory {
  bug('Bug report'),
  feature('Feature request'),
  safety('Safety concern'),
  general('General feedback');

  const FeedbackCategory(this.label);

  final String label;

  static FeedbackCategory fromName(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final value in FeedbackCategory.values) {
      if (value.name.toLowerCase() == normalized) return value;
    }
    return FeedbackCategory.general;
  }
}

/// Real user feedback/support ticket stored in Cloud Firestore.
class FeedbackSubmission {
  const FeedbackSubmission({
    required this.id,
    required this.userId,
    required this.category,
    required this.subject,
    required this.message,
    required this.status,
    required this.createdAt,
    this.userName,
    this.userEmail,
  });

  final String id;
  final String userId;
  final String? userName;
  final String? userEmail;
  final FeedbackCategory category;
  final String subject;
  final String message;
  final String status;
  final DateTime createdAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FeedbackSubmission &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          userId == other.userId &&
          userName == other.userName &&
          userEmail == other.userEmail &&
          category == other.category &&
          subject == other.subject &&
          message == other.message &&
          status == other.status &&
          createdAt == other.createdAt;

  @override
  int get hashCode => Object.hash(
        id,
        userId,
        userName,
        userEmail,
        category,
        subject,
        message,
        status,
        createdAt,
      );
}
