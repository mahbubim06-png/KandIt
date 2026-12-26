/// Whether the user is claiming a found item or reporting they found a lost item.
enum ClaimType { claimFoundItem, reportFoundForLost }

/// Review state of a claim / handoff request.
enum ClaimStatus { pending, accepted, declined }

/// A claim or found-sighting submission tied to a [LostFoundItem].
class ItemClaim {
  const ItemClaim({
    required this.id,
    required this.itemId,
    required this.itemTitle,
    required this.itemOwnerId,
    required this.claimantId,
    required this.claimantName,
    required this.claimType,
    required this.verificationNote,
    required this.status,
    required this.createdAt,
    this.claimantEmail,
    this.contactInfo,
  });

  final String id;
  final String itemId;
  final String itemTitle;
  final String itemOwnerId;
  final String claimantId;
  final String claimantName;
  final String? claimantEmail;
  final ClaimType claimType;
  final String verificationNote;
  final String? contactInfo;
  final ClaimStatus status;
  final DateTime createdAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ItemClaim &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          itemId == other.itemId &&
          itemTitle == other.itemTitle &&
          itemOwnerId == other.itemOwnerId &&
          claimantId == other.claimantId &&
          claimantName == other.claimantName &&
          claimantEmail == other.claimantEmail &&
          claimType == other.claimType &&
          verificationNote == other.verificationNote &&
          contactInfo == other.contactInfo &&
          status == other.status &&
          createdAt == other.createdAt;

  @override
  int get hashCode => Object.hash(
        id,
        itemId,
        itemTitle,
        itemOwnerId,
        claimantId,
        claimantName,
        claimantEmail,
        claimType,
        verificationNote,
        contactInfo,
        status,
        createdAt,
      );
}
