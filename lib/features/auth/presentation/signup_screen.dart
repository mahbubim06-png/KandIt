import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kandit/core/constants/app_routes.dart';
import 'package:kandit/core/shared/widgets/kandit_app_bar.dart';
import 'package:kandit/core/shared/widgets/kandit_banner.dart';
import 'package:kandit/core/shared/widgets/kandit_button.dart';
import 'package:kandit/core/shared/widgets/kandit_text_field.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_radii.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';
import 'package:kandit/core/utils/validators.dart';

import 'providers/auth_providers.dart';
import 'widgets/google_sign_in_button.dart';

/// Registration screen creating a Firebase Auth user and Firestore profile.
class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _googleSubmitting = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final ok = await ref.read(authControllerProvider.notifier).signUp(
          fullName: _fullNameController.text,
          email: _emailController.text,
          password: _passwordController.text,
          phoneNumber: _phoneController.text,
        );
    if (!mounted) return;
    if (ok) {
      context.go(AppRoutes.home);
    }
  }

  Future<void> _signInWithGoogle() async {
    FocusScope.of(context).unfocus();
    setState(() => _googleSubmitting = true);
    final ok = await ref.read(authControllerProvider.notifier).signInWithGoogle();
    if (!mounted) return;
    setState(() => _googleSubmitting = false);
    if (ok) {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: KanditAppBar(
        title: 'Create Account',
        showBackButton: true,
        onBack: () {
          ref.read(authControllerProvider.notifier).clearMessages();
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(AppRoutes.login);
          }
        },
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Join KandIt',
                    style: AppTextStyles.h1,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Create your profile to report items and reconnect owners safely.',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  if (authState.errorMessage != null) ...[
                    KanditBanner(
                      tone: KanditBannerTone.error,
                      message: authState.errorMessage!,
                      onDismiss: () => ref
                          .read(authControllerProvider.notifier)
                          .clearMessages(),
                    ),
                    const SizedBox(height: AppSpacing.base),
                  ],
                  Container(
                    padding: AppSpacing.cardPadding,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadii.card,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          KanditTextField(
                            controller: _fullNameController,
                            label: 'Full name',
                            hintText: 'Alex Rivera',
                            textInputAction: TextInputAction.next,
                            enabled: !authState.isLoading,
                            autofillHints: const [AutofillHints.name],
                            prefixIcon:
                                const Icon(Icons.person_outline_rounded),
                            validator: KanditValidators.fullName,
                          ),
                          const SizedBox(height: AppSpacing.base),
                          KanditTextField(
                            controller: _emailController,
                            label: 'Email address',
                            hintText: 'you@example.com',
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            enabled: !authState.isLoading,
                            autofillHints: const [AutofillHints.email],
                            prefixIcon: const Icon(Icons.mail_outline_rounded),
                            validator: KanditValidators.email,
                          ),
                          const SizedBox(height: AppSpacing.base),
                          KanditTextField(
                            controller: _phoneController,
                            label: 'Phone number (optional)',
                            hintText: '+1 555 234 5678',
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            enabled: !authState.isLoading,
                            autofillHints: const [
                              AutofillHints.telephoneNumber,
                            ],
                            prefixIcon: const Icon(Icons.phone_outlined),
                            validator: KanditValidators.optionalPhone,
                          ),
                          const SizedBox(height: AppSpacing.base),
                          KanditTextField(
                            controller: _passwordController,
                            label: 'Password',
                            hintText: 'Minimum 8 characters',
                            obscureText: true,
                            showPasswordToggle: true,
                            textInputAction: TextInputAction.next,
                            enabled: !authState.isLoading,
                            autofillHints: const [AutofillHints.newPassword],
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            validator: KanditValidators.password,
                          ),
                          const SizedBox(height: AppSpacing.base),
                          KanditTextField(
                            controller: _confirmPasswordController,
                            label: 'Confirm password',
                            hintText: 'Re-enter your password',
                            obscureText: true,
                            showPasswordToggle: true,
                            textInputAction: TextInputAction.done,
                            enabled: !authState.isLoading,
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            validator: (value) =>
                                KanditValidators.confirmPassword(
                              value,
                              _passwordController.text,
                            ),
                            onSubmitted: (_) => _submit(),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          KanditButton.primary(
                            label: 'Create Account',
                            isLoading: authState.isLoading && !_googleSubmitting,
                            onPressed: authState.isLoading ? null : _submit,
                          ),
                          const SizedBox(height: AppSpacing.base),
                          const AuthMethodDivider(),
                          const SizedBox(height: AppSpacing.base),
                          GoogleSignInButton(
                            isLoading: authState.isLoading && _googleSubmitting,
                            onPressed:
                                authState.isLoading ? null : _signInWithGoogle,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Already have an account?',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      KanditButton.text(
                        label: 'Sign In',
                        onPressed: authState.isLoading
                            ? null
                            : () {
                                ref
                                    .read(authControllerProvider.notifier)
                                    .clearMessages();
                                if (context.canPop()) {
                                  context.pop();
                                } else {
                                  context.go(AppRoutes.login);
                                }
                              },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
