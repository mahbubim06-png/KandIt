import '../entities/app_user.dart';
import '../repositories/auth_repository.dart';

class SignUpUseCase {
  const SignUpUseCase(this._repository);

  final AuthRepository _repository;

  Future<AppUser> call({
    required String fullName,
    required String email,
    required String password,
    String? phoneNumber,
  }) {
    final normalizedPhone = phoneNumber?.trim();
    return _repository.signUpWithEmail(
      fullName: fullName.trim(),
      email: email.trim(),
      password: password,
      phoneNumber: (normalizedPhone == null || normalizedPhone.isEmpty)
          ? null
          : normalizedPhone,
    );
  }
}
