import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;

import '../../domain/entities/app_user.dart';

/// Firestore & Firebase Auth serialization wrapper for [AppUser].
class AppUserModel extends AppUser {
  const AppUserModel({
    required super.uid,
    required super.email,
    required super.displayName,
    super.phoneNumber,
    super.photoUrl,
    super.role = 'user',
    super.isEmailVerified = false,
    super.createdAt,
    super.updatedAt,
  });

  factory AppUserModel.fromEntity(AppUser user) {
    return AppUserModel(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      phoneNumber: user.phoneNumber,
      photoUrl: user.photoUrl,
      role: user.role,
      isEmailVerified: user.isEmailVerified,
      createdAt: user.createdAt,
      updatedAt: user.updatedAt,
    );
  }

  factory AppUserModel.fromFirebaseUser(
    User user, {
    String? fallbackName,
    String? phoneNumber,
    String? photoUrl,
  }) {
    final resolvedName = (user.displayName?.trim().isNotEmpty ?? false)
        ? user.displayName!.trim()
        : (fallbackName?.trim().isNotEmpty ?? false)
            ? fallbackName!.trim()
            : _nameFromEmail(user.email ?? '');

    return AppUserModel(
      uid: user.uid,
      email: user.email ?? '',
      displayName: resolvedName,
      phoneNumber: phoneNumber ?? user.phoneNumber,
      photoUrl: photoUrl ?? user.photoURL,
      isEmailVerified: user.emailVerified,
      createdAt: user.metadata.creationTime,
      updatedAt: DateTime.now(),
    );
  }

  factory AppUserModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return AppUserModel.fromMap(data, uid: doc.id);
  }

  factory AppUserModel.fromMap(
    Map<String, dynamic> map, {
    required String uid,
  }) {
    return AppUserModel(
      uid: (map['uid'] as String?) ?? uid,
      email: (map['email'] as String?) ?? '',
      displayName: (map['displayName'] as String?) ?? '',
      phoneNumber: map['phoneNumber'] as String?,
      photoUrl: map['photoUrl'] as String?,
      role: (map['role'] as String?) ?? 'user',
      isEmailVerified: (map['isEmailVerified'] as bool?) ?? false,
      createdAt: _parseTimestamp(map['createdAt']),
      updatedAt: _parseTimestamp(map['updatedAt']),
    );
  }

  Map<String, dynamic> toCreateMap() {
    return <String, dynamic>{
      'uid': uid,
      'email': email,
      'displayName': displayName,
      if (phoneNumber != null && phoneNumber!.isNotEmpty)
        'phoneNumber': phoneNumber,
      if (photoUrl != null &&
          photoUrl!.isNotEmpty &&
          photoUrl!.length <= 500 &&
          (photoUrl!.startsWith('https://') ||
              photoUrl!.startsWith('http://')))
        'photoUrl': photoUrl,
      'role': role,
      'isEmailVerified': isEmailVerified,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static DateTime? _parseTimestamp(Object? raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  static String _nameFromEmail(String email) {
    final atIndex = email.indexOf('@');
    if (atIndex <= 0) return 'KandIt User';
    return email.substring(0, atIndex);
  }
}
