import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/item_claim.dart';

/// Firestore serialization wrapper for [ItemClaim].
class ItemClaimModel extends ItemClaim {
  const ItemClaimModel({
    required super.id,
    required super.itemId,
    required super.itemTitle,
    required super.itemOwnerId,
    required super.claimantId,
    required super.claimantName,
    required super.claimType,
    required super.verificationNote,
    required super.status,
    required super.createdAt,
    super.claimantEmail,
    super.contactInfo,
  });

  factory ItemClaimModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return ItemClaimModel.fromMap(doc.data() ?? const {}, id: doc.id);
  }

  factory ItemClaimModel.fromMap(
    Map<String, dynamic> map, {
    required String id,
  }) {
    final rawType = (map['claimType'] as String? ?? '').trim();
    final claimType = rawType == ClaimType.reportFoundForLost.name
        ? ClaimType.reportFoundForLost
        : ClaimType.claimFoundItem;

    final rawStatus = (map['status'] as String? ?? 'pending').toLowerCase();
    final status = switch (rawStatus) {
      'accepted' => ClaimStatus.accepted,
      'declined' => ClaimStatus.declined,
      _ => ClaimStatus.pending,
    };

    final rawCreated = map['createdAt'];
    final createdAt = rawCreated is Timestamp
        ? rawCreated.toDate()
        : rawCreated is DateTime
            ? rawCreated
            : DateTime.now();

    return ItemClaimModel(
      id: id,
      itemId: (map['itemId'] as String?) ?? '',
      itemTitle: (map['itemTitle'] as String?) ?? '',
      itemOwnerId: (map['itemOwnerId'] as String?) ?? '',
      claimantId: (map['claimantId'] as String?) ?? '',
      claimantName: (map['claimantName'] as String?) ?? 'KandIt Member',
      claimantEmail: map['claimantEmail'] as String?,
      claimType: claimType,
      verificationNote: (map['verificationNote'] as String?) ?? '',
      contactInfo: map['contactInfo'] as String?,
      status: status,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toCreateMap() {
    return <String, dynamic>{
      'itemId': itemId,
      'itemTitle': itemTitle,
      'itemOwnerId': itemOwnerId,
      'claimantId': claimantId,
      'claimantName': claimantName,
      if (claimantEmail != null && claimantEmail!.isNotEmpty)
        'claimantEmail': claimantEmail,
      'claimType': claimType.name,
      'verificationNote': verificationNote,
      if (contactInfo != null && contactInfo!.isNotEmpty)
        'contactInfo': contactInfo,
      'status': status.name,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
