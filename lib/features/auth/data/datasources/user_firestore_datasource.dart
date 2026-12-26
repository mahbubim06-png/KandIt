import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user_model.dart';

/// Low-level Cloud Firestore datasource for `users/{uid}` documents.
class UserFirestoreDataSource {
  const UserFirestoreDataSource(this._firestore);

  static const String collectionPath = 'users';

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(collectionPath);

  Future<AppUserModel?> getUserProfile(String uid) async {
    final snapshot = await _users.doc(uid).get();
    if (!snapshot.exists) return null;
    return AppUserModel.fromFirestore(snapshot);
  }

  Future<void> createUserProfile(AppUserModel profile) async {
    final docRef = _users.doc(profile.uid);
    final existing = await docRef.get();
    if (existing.exists) return;

    await docRef.set(
      profile.toCreateMap(),
      SetOptions(merge: true),
    );
  }

  Future<void> updateUserProfile({
    required String uid,
    required String email,
    required String displayName,
    String? phoneNumber,
    String? photoUrl,
    bool removePhoto = false,
  }) async {
    final docRef = _users.doc(uid);
    final snapshot = await docRef.get();
    if (!snapshot.exists) {
      await docRef.set(
        AppUserModel(
          uid: uid,
          email: email,
          displayName: displayName,
          phoneNumber: phoneNumber,
          photoUrl: removePhoto ? null : photoUrl,
        ).toCreateMap(),
      );
      return;
    }

    final payload = <String, dynamic>{
      'displayName': displayName,
      'phoneNumber': (phoneNumber != null && phoneNumber.isNotEmpty)
          ? phoneNumber
          : FieldValue.delete(),
      if (removePhoto)
        'photoUrl': FieldValue.delete()
      else if (photoUrl != null && photoUrl.isNotEmpty)
        'photoUrl': photoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await docRef.update(payload);
  }
}
