import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:kandit/core/error/failure.dart';

/// Uploads, replaces, and deletes user profile photos via the deployed
/// Supabase `upload-profile-photo` Edge Function.
///
/// Authentication relies exclusively on the current user's Firebase ID token
/// sent in the `x-firebase-token` header; no Supabase secrets are stored in
/// the client.
class ProfilePhotoRemoteDataSource {
  ProfilePhotoRemoteDataSource({
    http.Client? client,
    Uri? endpoint,
    Duration timeout = const Duration(seconds: 30),
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null,
        _endpoint = endpoint ?? Uri.parse(defaultEndpoint),
        _timeout = timeout;

  static const String defaultEndpoint =
      'https://rhscgkrlhfrceukhnbih.supabase.co/functions/v1/upload-profile-photo';

  /// Matches the Edge Function and Supabase `profile-photos` bucket 5 MB cap.
  static const int maxFileBytes = 5 * 1024 * 1024;

  final http.Client _client;
  final bool _ownsClient;
  final Uri _endpoint;
  final Duration _timeout;

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }

  /// Uploads [bytes] to the Edge Function and returns the public `photoUrl`.
  Future<String> uploadPhoto({
    required String firebaseIdToken,
    required Uint8List bytes,
    String? fileName,
  }) async {
    if (firebaseIdToken.trim().isEmpty) {
      throw const AuthFailure('Please sign in again to update your photo.');
    }
    if (bytes.isEmpty) {
      throw const ValidationFailure('Please choose a valid photo.');
    }
    if (bytes.length > maxFileBytes) {
      throw const ValidationFailure(
        'Profile photo must be 5 MB or smaller.',
      );
    }

    final detected = _detectSupportedImage(bytes);
    if (detected == null) {
      throw const ValidationFailure(
        'Unsupported image format. Please choose a JPEG, PNG, or WebP photo.',
      );
    }

    final request = http.MultipartRequest('POST', _endpoint)
      ..headers['x-firebase-token'] = firebaseIdToken
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: _normalizedFileName(fileName, detected.extension),
        ),
      );

    final streamedResponse = await _client.send(request).timeout(_timeout);
    final response =
        await http.Response.fromStream(streamedResponse).timeout(_timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _failureFromResponse(
        response,
        fallbackMessage: 'Could not upload your profile photo. Please try again.',
      );
    }

    final payload = _decodeJsonMap(response.body);
    final photoUrl = payload?['photoUrl'];
    if (photoUrl is! String ||
        photoUrl.isEmpty ||
        (!photoUrl.startsWith('https://') && !photoUrl.startsWith('http://'))) {
      throw const UnknownFailure(
        'Profile photo service returned an invalid photo URL.',
      );
    }

    return photoUrl;
  }

  /// Deletes all profile photos for the authenticated user via `DELETE`.
  Future<void> deletePhoto({required String firebaseIdToken}) async {
    if (firebaseIdToken.trim().isEmpty) {
      throw const AuthFailure('Please sign in again to remove your photo.');
    }

    final response = await _client.delete(
      _endpoint,
      headers: <String, String>{
        'x-firebase-token': firebaseIdToken,
      },
    ).timeout(_timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _failureFromResponse(
        response,
        fallbackMessage: 'Could not remove your profile photo. Please try again.',
      );
    }

    final payload = _decodeJsonMap(response.body);
    if (payload?['deleted'] != true) {
      throw const UnknownFailure(
        'Could not confirm profile photo removal. Please try again.',
      );
    }
  }

  static String _normalizedFileName(String? rawName, String extension) {
    final trimmed = rawName?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'avatar.$extension';
    }
    final dotIndex = trimmed.lastIndexOf('.');
    final baseName = dotIndex > 0 ? trimmed.substring(0, dotIndex) : trimmed;
    final safeBase = baseName.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    return '${safeBase.isEmpty ? 'avatar' : safeBase}.$extension';
  }

  static _SupportedImage? _detectSupportedImage(Uint8List bytes) {
    if (bytes.length < 12) return null;

    // JPEG: FF D8 FF
    if (bytes[0] == 0xff && bytes[1] == 0xd8 && bytes[2] == 0xff) {
      return const _SupportedImage(extension: 'jpg');
    }

    // PNG: 89 50 4E 47 0D 0A 1A 0A
    if (bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4e &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0d &&
        bytes[5] == 0x0a &&
        bytes[6] == 0x1a &&
        bytes[7] == 0x0a) {
      return const _SupportedImage(extension: 'png');
    }

    // WebP: "RIFF" .... "WEBP"
    if (bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return const _SupportedImage(extension: 'webp');
    }

    return null;
  }

  static Map<String, dynamic>? _decodeJsonMap(String body) {
    if (body.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Failure _failureFromResponse(
    http.Response response, {
    required String fallbackMessage,
  }) {
    final payload = _decodeJsonMap(response.body);
    final serverError = payload?['error'];
    final message = (serverError is String && serverError.trim().isNotEmpty)
        ? serverError.trim()
        : fallbackMessage;

    switch (response.statusCode) {
      case 401:
      case 403:
        return AuthFailure(
          'Your session expired. Please sign in again and retry.',
          cause: message,
        );
      case 400:
      case 413:
      case 415:
        return ValidationFailure(message);
      default:
        return UnknownFailure(fallbackMessage, cause: message);
    }
  }
}

class _SupportedImage {
  const _SupportedImage({required this.extension});

  final String extension;
}
