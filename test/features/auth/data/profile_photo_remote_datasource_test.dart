import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kandit/core/error/failure.dart';
import 'package:kandit/features/auth/data/datasources/profile_photo_remote_datasource.dart';

Uint8List _pngBytes([int size = 16]) {
  final bytes = Uint8List(size);
  bytes.setAll(0, const [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
  return bytes;
}

Uint8List _jpegBytes([int size = 16]) {
  final bytes = Uint8List(size);
  bytes.setAll(0, const [0xff, 0xd8, 0xff, 0xe0]);
  return bytes;
}

Uint8List _webpBytes([int size = 16]) {
  final bytes = Uint8List(size);
  bytes.setAll(0, const [0x52, 0x49, 0x46, 0x46]);
  bytes.setAll(8, const [0x57, 0x45, 0x42, 0x50]);
  return bytes;
}

void main() {
  group('ProfilePhotoRemoteDataSource', () {
    test('uploads JPEG, PNG, and WebP via POST with x-firebase-token header',
        () async {
      for (final sample in <({Uint8List bytes, String name})>[
        (bytes: _jpegBytes(), name: 'camera.jpg'),
        (bytes: _pngBytes(), name: 'gallery.png'),
        (bytes: _webpBytes(), name: 'avatar.webp'),
      ]) {
        late http.BaseRequest capturedRequest;
        final client = MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode(<String, dynamic>{
              'photoUrl':
                  'https://rhscgkrlhfrceukhnbih.supabase.co/storage/v1/object/public/profile-photos/uid-1/avatar.jpg',
              'path': 'uid-1/avatar.jpg',
              'uid': 'uid-1',
              'deletedCount': 1,
            }),
            200,
          );
        });
        final ds = ProfilePhotoRemoteDataSource(client: client);

        final url = await ds.uploadPhoto(
          firebaseIdToken: 'firebase-jwt-token',
          bytes: sample.bytes,
          fileName: sample.name,
        );

        expect(capturedRequest.method, 'POST');
        expect(
          capturedRequest.url.toString(),
          ProfilePhotoRemoteDataSource.defaultEndpoint,
        );
        expect(capturedRequest.headers['x-firebase-token'], 'firebase-jwt-token');
        expect(capturedRequest.headers.containsKey('apikey'), isFalse);
        expect(
          url,
          'https://rhscgkrlhfrceukhnbih.supabase.co/storage/v1/object/public/profile-photos/uid-1/avatar.jpg',
        );
      }
    });

    test('rejects files over 5 MB before making an HTTP request', () async {
      var called = false;
      final ds = ProfilePhotoRemoteDataSource(
        client: MockClient((_) async {
          called = true;
          return http.Response('{}', 200);
        }),
      );

      final oversized = _pngBytes(ProfilePhotoRemoteDataSource.maxFileBytes + 1);
      await expectLater(
        ds.uploadPhoto(firebaseIdToken: 'token', bytes: oversized),
        throwsA(isA<ValidationFailure>()),
      );
      expect(called, isFalse);
    });

    test('rejects unsupported file formats before making an HTTP request',
        () async {
      var called = false;
      final ds = ProfilePhotoRemoteDataSource(
        client: MockClient((_) async {
          called = true;
          return http.Response('{}', 200);
        }),
      );

      final invalidBytes = Uint8List.fromList(utf8.encode('not-an-image-file'));
      await expectLater(
        ds.uploadPhoto(firebaseIdToken: 'token', bytes: invalidBytes),
        throwsA(isA<ValidationFailure>()),
      );
      expect(called, isFalse);
    });

    test('maps 401 upload error to AuthFailure and 413/415 to ValidationFailure',
        () async {
      final authFailDs = ProfilePhotoRemoteDataSource(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({'error': 'Invalid or expired Firebase ID token.'}),
            401,
          ),
        ),
      );
      await expectLater(
        authFailDs.uploadPhoto(firebaseIdToken: 'bad', bytes: _pngBytes()),
        throwsA(isA<AuthFailure>()),
      );

      final validationFailDs = ProfilePhotoRemoteDataSource(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({'error': 'Profile photo exceeds the 5 MB limit.'}),
            413,
          ),
        ),
      );
      await expectLater(
        validationFailDs.uploadPhoto(
          firebaseIdToken: 'good',
          bytes: _pngBytes(),
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('sends DELETE with x-firebase-token and validates deleted=true',
        () async {
      late http.BaseRequest capturedRequest;
      final ds = ProfilePhotoRemoteDataSource(
        client: MockClient((request) async {
          capturedRequest = request;
          return http.Response(
            jsonEncode({'deleted': true, 'deletedCount': 1, 'uid': 'uid-1'}),
            200,
          );
        }),
      );

      await ds.deletePhoto(firebaseIdToken: 'firebase-jwt-token');

      expect(capturedRequest.method, 'DELETE');
      expect(
        capturedRequest.url.toString(),
        ProfilePhotoRemoteDataSource.defaultEndpoint,
      );
      expect(capturedRequest.headers['x-firebase-token'], 'firebase-jwt-token');
    });

    test('throws when DELETE returns 502 or deleted != true', () async {
      final ds502 = ProfilePhotoRemoteDataSource(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({'error': 'Failed to delete profile photo.'}),
            502,
          ),
        ),
      );
      await expectLater(
        ds502.deletePhoto(firebaseIdToken: 'token'),
        throwsA(isA<UnknownFailure>()),
      );

      final dsFalse = ProfilePhotoRemoteDataSource(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({'deleted': false}),
            200,
          ),
        ),
      );
      await expectLater(
        dsFalse.deletePhoto(firebaseIdToken: 'token'),
        throwsA(isA<UnknownFailure>()),
      );
    });
  });
}
