import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kandit/app/app.dart';
import 'package:kandit/core/services/image_picker_service.dart';
import 'package:kandit/features/auth/domain/entities/app_user.dart';
import 'package:kandit/features/auth/domain/repositories/auth_repository.dart';
import 'package:kandit/features/auth/presentation/providers/auth_providers.dart';
import 'package:kandit/features/home/presentation/providers/home_providers.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';
import 'package:kandit/features/profile/presentation/edit_profile_screen.dart';
import 'package:kandit/features/profile/presentation/profile_screen.dart';
import 'package:kandit/features/profile/presentation/widgets/profile_avatar.dart';
import 'package:kandit/features/support/presentation/providers/support_providers.dart';

import '../../../helpers/fake_auth_repositories.dart';
import '../../../helpers/fake_home_repository.dart';
import '../../../helpers/fake_items_repository.dart';
import '../../../helpers/fake_support_repository.dart';

/// In-memory [AuthRepository]: no Firebase involved.
class _TrackingAuthRepository implements AuthRepository {
  _TrackingAuthRepository(this._user);

  AppUser _user;
  final _controller = StreamController<AppUser?>.broadcast();
  int updateCalls = 0;
  String? savedName;
  String? savedEmail;
  String? savedPhone;
  Uint8List? savedPhotoBytes;
  bool savedRemovePhoto = false;

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> watchAuthState() async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  Future<AppUser> updateProfile({
    required String displayName,
    String? email,
    String? phoneNumber,
    Uint8List? photoBytes,
    String? photoFileName,
    bool removePhoto = false,
  }) async {
    updateCalls++;
    savedName = displayName;
    savedEmail = email;
    savedPhone = phoneNumber;
    savedPhotoBytes = photoBytes;
    savedRemovePhoto = removePhoto;
    final nextPhotoUrl = removePhoto
        ? null
        : (photoBytes != null && photoBytes.isNotEmpty)
            ? 'https://rhscgkrlhfrceukhnbih.supabase.co/storage/v1/object/public/profile-photos/user-1/avatar.png'
            : _user.photoUrl;
    _user = AppUser(
      uid: _user.uid,
      email: (email != null && email.trim().isNotEmpty)
          ? email.trim()
          : _user.email,
      displayName: displayName.trim(),
      phoneNumber: (phoneNumber ?? '').trim(),
      photoUrl: nextPhotoUrl,
      role: _user.role,
      isEmailVerified: _user.isEmailVerified,
      createdAt: _user.createdAt,
      updatedAt: _user.updatedAt,
    );
    _controller.add(_user);
    return _user;
  }

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();

  @override
  Future<AppUser> signInWithGoogle() => throw UnimplementedError();

  @override
  Future<AppUser> signUpWithEmail({
    required String fullName,
    required String email,
    required String password,
    String? phoneNumber,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> sendPasswordResetEmail({required String email}) =>
      throw UnimplementedError();

  @override
  Future<void> signOut() => throw UnimplementedError();

  void dispose() => _controller.close();
}

class _FakeImagePickerService extends ImagePickerService {
  _FakeImagePickerService(this.nextImage);

  final PickedImageData? nextImage;

  @override
  Future<PickedImageData?> pickImage(ImageSource source) async => nextImage;
}

const _user = AppUser(
  uid: 'user-1',
  email: 'mahbubi@example.com',
  displayName: 'Mahbubi',
  phoneNumber: '9188200886',
);

Future<_TrackingAuthRepository> _pumpAtProfile(
  WidgetTester tester, {
  PickedImageData? pickedImage,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);

  final authRepo = _TrackingAuthRepository(_user);
  final onboardingRepo = FakeOnboardingRepository(completed: true);
  final homeRepo = FakeHomeRepository();
  final itemsRepo = FakeItemsRepository();
  final supportRepo = FakeSupportRepository();
  addTearDown(authRepo.dispose);
  addTearDown(homeRepo.dispose);
  addTearDown(itemsRepo.dispose);
  addTearDown(supportRepo.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepo),
        onboardingRepositoryProvider.overrideWithValue(onboardingRepo),
        homeRepositoryProvider.overrideWithValue(homeRepo),
        itemsRepositoryProvider.overrideWithValue(itemsRepo),
        supportRepositoryProvider.overrideWithValue(supportRepo),
        if (pickedImage != null)
          imagePickerServiceProvider.overrideWithValue(
            _FakeImagePickerService(pickedImage),
          ),
      ],
      child: const KanditApp(),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 2500));
  await tester.pumpAndSettle();

  await tester.tap(find.text('Profile'));
  await tester.pumpAndSettle();
  expect(find.byType(ProfileScreen), findsOneWidget);
  return authRepo;
}

void main() {
  final fields = find.byType(TextFormField);

  testWidgets(
    'shows only avatar, name, and email on Profile card with no edit icon or separate fields',
    (tester) async {
      await _pumpAtProfile(tester);

      expect(find.text('Mahbubi'), findsOneWidget);
      expect(find.text('mahbubi@example.com'), findsOneWidget);
      expect(find.text('9188200886'), findsNothing);
      expect(find.text('Edit Profile'), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      expect(fields, findsNothing);
    },
  );

  testWidgets(
    'tapping Profile card navigates to EditProfileScreen where Cancel discards and returns',
    (tester) async {
      final repository = await _pumpAtProfile(tester);

      await tester.tap(find.text('Mahbubi'));
      await tester.pumpAndSettle();

      expect(find.byType(EditProfileScreen), findsOneWidget);
      expect(fields, findsNWidgets(3));
      expect(find.text('Change photo'), findsOneWidget);

      await tester.enterText(fields.at(0), 'Mahbubi Draft');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.byType(EditProfileScreen), findsNothing);
      expect(repository.updateCalls, 0);
      expect(find.text('Mahbubi'), findsOneWidget);
    },
  );

  testWidgets(
    'EditProfileScreen saves full edits (name, email, phone) and returns to updated Profile',
    (tester) async {
      final repository = await _pumpAtProfile(tester);

      await tester.tap(find.text('Mahbubi'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsOneWidget);

      await tester.enterText(fields.at(0), 'Mahbubi M');
      await tester.enterText(fields.at(1), 'mahbubi.new@example.com');
      await tester.enterText(fields.at(2), '9188200000');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(repository.updateCalls, 1);
      expect(repository.savedName, 'Mahbubi M');
      expect(repository.savedEmail, 'mahbubi.new@example.com');
      expect(repository.savedPhone, '9188200000');
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('Mahbubi M'), findsOneWidget);
      expect(find.text('mahbubi.new@example.com'), findsOneWidget);
      expect(find.text('Profile updated.'), findsOneWidget);
    },
  );

  testWidgets('invalid name or email blocks Save and keeps EditProfileScreen open', (
    tester,
  ) async {
    final repository = await _pumpAtProfile(tester);

    await tester.tap(find.text('Mahbubi'));
    await tester.pumpAndSettle();
    expect(find.byType(EditProfileScreen), findsOneWidget);

    await tester.enterText(fields.at(0), '');
    await tester.enterText(fields.at(1), 'not-an-email');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repository.updateCalls, 0);
    expect(find.text('Full name is required.'), findsOneWidget);
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.byType(EditProfileScreen), findsOneWidget);
  });

  testWidgets(
    'uploading and removing a profile photo refreshes ProfileScreen avatar URL',
    (tester) async {
      final samplePng = Uint8List.fromList([
        0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, //
        0x00, 0x00, 0x00, 0x0d, 0x49, 0x48, 0x44, 0x52,
        0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
        0x08, 0x06, 0x00, 0x00, 0x00, 0x1f, 0x15, 0xc4,
        0x89, 0x00, 0x00, 0x00, 0x0a, 0x49, 0x44, 0x41,
        0x54, 0x78, 0x9c, 0x63, 0x00, 0x01, 0x00, 0x00,
        0x05, 0x00, 0x01, 0x0d, 0x0a, 0x2d, 0xb4, 0x00,
        0x00, 0x00, 0x00, 0x49, 0x45, 0x4e, 0x44, 0xae,
        0x42, 0x60, 0x82,
      ]);
      final repository = await _pumpAtProfile(
        tester,
        pickedImage: PickedImageData(bytes: samplePng, fileName: 'avatar.png'),
      );

      ProfileAvatar profileAvatar() =>
          tester.widget<ProfileAvatar>(find.byType(ProfileAvatar));
      expect(profileAvatar().photoUrl, isNull);

      await tester.tap(find.text('Mahbubi'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Change photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(repository.savedPhotoBytes, samplePng);
      expect(repository.savedRemovePhoto, isFalse);
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(
        profileAvatar().photoUrl,
        'https://rhscgkrlhfrceukhnbih.supabase.co/storage/v1/object/public/profile-photos/user-1/avatar.png',
      );

      await tester.tap(find.text('Mahbubi'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Change photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove photo'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(repository.savedRemovePhoto, isTrue);
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(profileAvatar().photoUrl, isNull);
    },
  );
}
