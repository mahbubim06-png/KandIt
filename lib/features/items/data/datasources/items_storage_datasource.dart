import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

/// Firebase Storage datasource for Lost & Found item photos and user avatars.
class ItemsStorageDataSource {
  const ItemsStorageDataSource(this._storage);

  final FirebaseStorage _storage;

  Future<String> uploadItemPhoto({
    required String reporterId,
    required String itemId,
    required Uint8List bytes,
    String? fileName,
  }) async {
    final contentType = _contentTypeFor(fileName);
    final ext = contentType == 'image/png' ? 'png' : 'jpg';
    final ref = _storage
        .ref()
        .child('items/$reporterId/${itemId}_${DateTime.now().millisecondsSinceEpoch}.$ext');

    await ref.putData(bytes, SettableMetadata(contentType: contentType));
    return ref.getDownloadURL();
  }

  Future<void> deleteByUrlIfPossible(String? url) async {
    if (url == null || url.trim().isEmpty) return;
    try {
      await _storage.refFromURL(url).delete();
    } catch (_) {
      // Best-effort cleanup; ignore missing or external URLs.
    }
  }

  static String _contentTypeFor(String? fileName) {
    final lower = (fileName ?? '').toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
