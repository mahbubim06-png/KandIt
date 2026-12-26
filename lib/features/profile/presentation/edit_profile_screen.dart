import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:kandit/core/shared/widgets/kandit_app_bar.dart';
import 'package:kandit/core/shared/widgets/kandit_banner.dart';
import 'package:kandit/core/shared/widgets/kandit_button.dart';
import 'package:kandit/core/shared/widgets/kandit_loading_view.dart';
import 'package:kandit/core/shared/widgets/kandit_text_field.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_radii.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';
import 'package:kandit/core/utils/validators.dart';
import 'package:kandit/features/auth/domain/entities/app_user.dart';
import 'package:kandit/features/auth/presentation/providers/auth_providers.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';
import 'package:kandit/features/profile/presentation/widgets/profile_avatar.dart';

enum _PhotoAction { camera, gallery, remove }

/// Dedicated screen opened when tapping the Profile summary card, allowing full
/// updates to profile photo, name, email, and phone number in Firebase.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();

  String _seededUid = '';
  String _initialEmail = '';
  Uint8List? _pendingPhotoBytes;
  String? _pendingPhotoFileName;
  bool _pendingRemovePhoto = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _seedFrom(AppUser user) {
    _seededUid = user.uid;
    _initialEmail = user.email;
    _nameController.text = user.displayName;
    _emailController.text = user.email;
    _phoneController.text = user.phoneNumber ?? '';
    _pendingPhotoBytes = null;
    _pendingPhotoFileName = null;
    _pendingRemovePhoto = false;
  }

  Future<void> _pickPhoto(AppUser? currentUser) async {
    final hasExistingPhoto = (!_pendingRemovePhoto &&
            (currentUser?.photoUrl?.isNotEmpty ?? false)) ||
        _pendingPhotoBytes != null;

    final action = await showModalBottomSheet<_PhotoAction>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.bottomSheet),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppSpacing.sm),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.of(context).pop(_PhotoAction.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.of(context).pop(_PhotoAction.gallery),
            ),
            if (hasExistingPhoto)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.error,
                ),
                title: const Text(
                  'Remove photo',
                  style: TextStyle(color: AppColors.error),
                ),
                onTap: () => Navigator.of(context).pop(_PhotoAction.remove),
              ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;

    if (action == _PhotoAction.remove) {
      setState(() {
        _pendingPhotoBytes = null;
        _pendingPhotoFileName = null;
        _pendingRemovePhoto = (currentUser?.photoUrl?.isNotEmpty ?? false);
      });
      return;
    }

    final source = action == _PhotoAction.camera
        ? ImageSource.camera
        : ImageSource.gallery;
    try {
      final picked = await ref.read(imagePickerServiceProvider).pickImage(source);
      if (picked == null || !mounted) return;
      setState(() {
        _pendingPhotoBytes = picked.bytes;
        _pendingPhotoFileName = picked.fileName;
        _pendingRemovePhoto = false;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open camera or gallery.')),
      );
    }
  }

  Future<void> _saveChanges(AppUser? current) async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final trimmedName = _nameController.text.trim();
    final trimmedEmail = _emailController.text.trim();
    final trimmedPhone = _phoneController.text.trim();
    final baselineEmail = (current?.email ?? _initialEmail).trim();
    final emailChanged =
        trimmedEmail.toLowerCase() != baselineEmail.toLowerCase();

    final ok = await ref.read(authControllerProvider.notifier).updateProfile(
          displayName: trimmedName,
          email: emailChanged ? trimmedEmail : null,
          phoneNumber: trimmedPhone,
          photoBytes: _pendingPhotoBytes,
          photoFileName: _pendingPhotoFileName,
          removePhoto: _pendingRemovePhoto,
        );
    if (!mounted || !ok) return;

    final updatedUser = ref.read(authRepositoryProvider).currentUser;
    final resolvedEmail = updatedUser?.email.isNotEmpty == true
        ? updatedUser!.email
        : baselineEmail;

    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          emailChanged &&
                  resolvedEmail.toLowerCase() != trimmedEmail.toLowerCase()
              ? 'Profile updated. Verification link sent to $trimmedEmail.'
              : 'Profile updated.',
        ),
      ),
    );
    _closeScreen();
  }

  void _closeScreen() {
    FocusScope.of(context).unfocus();
    ref.read(authControllerProvider.notifier).clearMessages();
    if (GoRouter.maybeOf(context) != null && context.canPop()) {
      context.pop();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authAsync = ref.watch(authStateChangesProvider);
    final authAction = ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: KanditAppBar(
        title: 'Profile details',
        showBackButton: true,
        onBack: authAction.isLoading ? null : _closeScreen,
      ),
      body: authAsync.when(
        skipLoadingOnReload: true,
        loading: () => const KanditLoadingView(message: 'Loading profile...'),
        error: (error, _) => Center(child: Text(error.toString())),
        data: (user) {
          final current = user ?? ref.read(authRepositoryProvider).currentUser;
          if (current != null && _seededUid != current.uid) {
            _seedFrom(current);
          }

          return SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (authAction.errorMessage != null) ...[
                    KanditBanner(
                      tone: KanditBannerTone.error,
                      message: authAction.errorMessage!,
                      onDismiss: () => ref
                          .read(authControllerProvider.notifier)
                          .clearMessages(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.secondarySurface,
                      borderRadius: AppRadii.card,
                    ),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: authAction.isLoading
                              ? null
                              : () => _pickPhoto(current),
                          borderRadius: AppRadii.pillRadius,
                          child: ProfileAvatar(
                            size: 64,
                            photoBytes: _pendingPhotoBytes,
                            photoUrl:
                                _pendingRemovePhoto ? null : current?.photoUrl,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Profile photo',
                                style: AppTextStyles.labelLarge,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              KanditButton(
                                label: 'Change photo',
                                variant: KanditButtonVariant.outlined,
                                size: KanditButtonSize.compact,
                                isExpanded: false,
                                leadingIcon: const Icon(
                                  Icons.photo_camera_outlined,
                                  size: 18,
                                ),
                                onPressed: authAction.isLoading
                                    ? null
                                    : () => _pickPhoto(current),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.base),
                  KanditTextField(
                    controller: _nameController,
                    label: 'Full name',
                    hintText: 'Your full name',
                    enabled: !authAction.isLoading,
                    textInputAction: TextInputAction.next,
                    prefixIcon: const Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.darkGreen,
                    ),
                    validator: KanditValidators.fullName,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  KanditTextField(
                    controller: _emailController,
                    label: 'Email address',
                    hintText: 'you@example.com',
                    keyboardType: TextInputType.emailAddress,
                    enabled: !authAction.isLoading,
                    textInputAction: TextInputAction.next,
                    prefixIcon: const Icon(
                      Icons.mail_outline_rounded,
                      color: AppColors.darkGreen,
                    ),
                    validator: KanditValidators.email,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  KanditTextField(
                    controller: _phoneController,
                    label: 'Phone number',
                    hintText: 'Add phone number',
                    keyboardType: TextInputType.phone,
                    enabled: !authAction.isLoading,
                    textInputAction: TextInputAction.done,
                    prefixIcon: const Icon(
                      Icons.phone_android_outlined,
                      color: AppColors.darkGreen,
                    ),
                    validator: KanditValidators.optionalPhone,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: KanditButton.outlined(
                          label: 'Cancel',
                          onPressed: authAction.isLoading ? null : _closeScreen,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: KanditButton.primary(
                          label: 'Save',
                          isLoading: authAction.isLoading,
                          onPressed: () => _saveChanges(current),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
