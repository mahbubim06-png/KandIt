import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/features/auth/data/models/app_user_model.dart';

void main() {
  group('AppUserModel', () {
    test('parses Firestore map fields and serializes create payload', () {
      final created = DateTime.utc(2026, 12, 22, 10, 0);
      final model = AppUserModel.fromMap(
        {
          'uid': 'user-42',
          'email': 'alex@kandit.app',
          'displayName': 'Alex Rivera',
          'phoneNumber': '+15551234567',
          'role': 'user',
          'isEmailVerified': true,
          'createdAt': Timestamp.fromDate(created),
        },
        uid: 'user-42',
      );

      expect(model.uid, 'user-42');
      expect(model.email, 'alex@kandit.app');
      expect(model.displayName, 'Alex Rivera');
      expect(model.phoneNumber, '+15551234567');
      expect(model.isEmailVerified, isTrue);
      expect(model.createdAt?.toUtc(), created);

      final createMap = model.toCreateMap();
      expect(createMap['uid'], 'user-42');
      expect(createMap['email'], 'alex@kandit.app');
      expect(createMap['displayName'], 'Alex Rivera');
      expect(createMap['phoneNumber'], '+15551234567');
      expect(createMap['role'], 'user');
      expect(createMap['createdAt'], isA<FieldValue>());
      expect(createMap['updatedAt'], isA<FieldValue>());
    });

    test('omits oversized photoUrl in toCreateMap to satisfy Firestore rules', () {
      final oversized = 'https://example.com/${'a' * 500}';
      final model = AppUserModel(
        uid: 'u-google',
        email: 'google@kandit.app',
        displayName: 'Google User',
        photoUrl: oversized,
        isEmailVerified: true,
      );

      final createMap = model.toCreateMap();
      expect(createMap.containsKey('photoUrl'), isFalse);
      expect(createMap['isEmailVerified'], isTrue);
    });
  });
}
