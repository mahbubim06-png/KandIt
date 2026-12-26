import 'dart:typed_data';

import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

class UpdateProfileUseCase {
  const UpdateProfileUseCase(this._repository);

  final AuthRepository _repository;

  Future<AppUser> call({
    required String displayName,
    String? email,
    String? phoneNumber,
    Uint8List? photoBytes,
    String? photoFileName,
    bool removePhoto = false,
  }) {
    final normalizedEmail = email?.trim();
    final normalizedPhone = phoneNumber?.trim();
    return _repository.updateProfile(
      displayName: displayName.trim(),
      email: (normalizedEmail == null || normalizedEmail.isEmpty)
          ? null
          : normalizedEmail,
      phoneNumber: (normalizedPhone == null || normalizedPhone.isEmpty)
          ? null
          : normalizedPhone,
      photoBytes: photoBytes,
      photoFileName: photoFileName,
      removePhoto: removePhoto,
    );
  }
}
