import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kandit/core/error/failure.dart';
import 'package:kandit/core/shared/widgets/kandit_app_bar.dart';
import 'package:kandit/core/shared/widgets/kandit_banner.dart';
import 'package:kandit/core/shared/widgets/kandit_button.dart';
import 'package:kandit/core/shared/widgets/kandit_filter_chip.dart';
import 'package:kandit/core/shared/widgets/kandit_loading_view.dart';
import 'package:kandit/core/shared/widgets/kandit_text_field.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_radii.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';

import '../domain/entities/feedback_submission.dart';
import 'providers/support_providers.dart';

/// Help & Feedback screen with FAQs, a real Firestore feedback form, and
/// live user submission history.
class HelpFeedbackScreen extends ConsumerStatefulWidget {
  const HelpFeedbackScreen({super.key});

  @override
  ConsumerState<HelpFeedbackScreen> createState() => _HelpFeedbackScreenState();
}

class _HelpFeedbackScreenState extends ConsumerState<HelpFeedbackScreen> {
  static const List<({String question, String answer})> _faqs = [
    (
      question: 'How do I report a lost or found item?',
      answer:
          'Open the Report tab, switch between Lost or Found mode, attach a photo if available, and submit the item details. KandIt immediately publishes it and checks for matches.',
    ),
    (
      question: 'How does AI matching work?',
      answer:
          'When you file a report, KandIt compares its category, keywords, photo labels, and location against active opposite-type reports and alerts you in Matches and Notifications.',
    ),
    (
      question: 'How are ownership claims verified safely?',
      answer:
          'Claimants submit unique identifying details (like a keychain, sticker, or inside contents). Only the original reporter can review and accept or decline a claim before coordinating pickup.',
    ),
    (
      question: 'Can I update or delete a report later?',
      answer:
          'Yes. Open Profile -> My reports, select any report, and mark it resolved once returned or delete it permanently.',
    ),
  ];

  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();
  FeedbackCategory _selectedCategory = FeedbackCategory.general;

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final ok = await ref.read(feedbackControllerProvider.notifier).submit(
          category: _selectedCategory,
          subject: _subjectController.text,
          message: _messageController.text,
        );
    if (!mounted || !ok) return;

    _subjectController.clear();
    _messageController.clear();
    setState(() => _selectedCategory = FeedbackCategory.general);
  }

  @override
  Widget build(BuildContext context) {
    final formState = ref.watch(feedbackControllerProvider);
    final historyAsync = ref.watch(userFeedbackProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const KanditAppBar(
        title: 'Help & Feedback',
        showBackButton: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Quick Help', style: AppTextStyles.h3),
              const SizedBox(height: AppSpacing.sm),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadii.card,
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < _faqs.length; i++) ...[
                      if (i > 0)
                        const Divider(height: 1, color: AppColors.border),
                      Theme(
                        data: Theme.of(context).copyWith(
                          dividerColor: Colors.transparent,
                        ),
                        child: ExpansionTile(
                          tilePadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.base,
                            vertical: AppSpacing.xs,
                          ),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            AppSpacing.base,
                            0,
                            AppSpacing.base,
                            AppSpacing.base,
                          ),
                          iconColor: AppColors.darkGreen,
                          collapsedIconColor: AppColors.textMuted,
                          title: Text(
                            _faqs[i].question,
                            style: AppTextStyles.labelLarge,
                          ),
                          children: [
                            Text(
                              _faqs[i].answer,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const Text('Send Feedback', style: AppTextStyles.h3),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Share an issue, safety concern, or suggestion directly with the KandIt team.',
                style: AppTextStyles.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              if (formState.errorMessage != null) ...[
                KanditBanner(
                  tone: KanditBannerTone.error,
                  message: formState.errorMessage!,
                  onDismiss: () => ref
                      .read(feedbackControllerProvider.notifier)
                      .clearMessages(),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (formState.successMessage != null) ...[
                KanditBanner(
                  tone: KanditBannerTone.success,
                  title: 'Feedback sent',
                  message: formState.successMessage!,
                  onDismiss: () => ref
                      .read(feedbackControllerProvider.notifier)
                      .clearMessages(),
                ),
                const SizedBox(height: AppSpacing.md),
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
                      const Text('Topic', style: AppTextStyles.labelLarge),
                      const SizedBox(height: AppSpacing.sm),
                      KanditFilterChipGroup<FeedbackCategory>(
                        items: FeedbackCategory.values,
                        selectedValue: _selectedCategory,
                        labelBuilder: (c) => c.label,
                        scrollable: false,
                        onSelected: (c) =>
                            setState(() => _selectedCategory = c),
                      ),
                      const SizedBox(height: AppSpacing.base),
                      KanditTextField(
                        controller: _subjectController,
                        label: 'Subject',
                        hintText: 'Brief summary of your feedback',
                        enabled: !formState.isSubmitting,
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Subject is required.';
                          }
                          if (trimmed.length < 3) {
                            return 'Subject must be at least 3 characters.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.base),
                      KanditTextField(
                        controller: _messageController,
                        label: 'Details',
                        hintText: 'Tell us what happened or how we can improve...',
                        enabled: !formState.isSubmitting,
                        maxLines: 4,
                        minLines: 3,
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Message is required.';
                          }
                          if (trimmed.length < 10) {
                            return 'Please share at least 10 characters.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      KanditButton.primary(
                        label: 'Submit Feedback',
                        isLoading: formState.isSubmitting,
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const Text('Your Recent Submissions', style: AppTextStyles.h3),
              const SizedBox(height: AppSpacing.sm),
              historyAsync.when(
                loading: () => const KanditSkeletonBox(height: 76),
                error: (error, _) => KanditBanner(
                  tone: KanditBannerTone.error,
                  message: error is Failure ? error.message : error.toString(),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return Container(
                      padding: AppSpacing.cardPadding,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadii.card,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        'No feedback submitted yet.',
                        style: AppTextStyles.bodySmall,
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (final item in items)
                        Container(
                          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                          padding: AppSpacing.cardPadding,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: AppRadii.card,
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.subject,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.titleSmall,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: const BoxDecoration(
                                      color: AppColors.secondarySurface,
                                      borderRadius: AppRadii.pillRadius,
                                    ),
                                    child: Text(
                                      item.status.toUpperCase(),
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: AppColors.darkGreen,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                '${item.category.label} · ${LostFoundItem.formatRelativeDate(item.createdAt)}',
                                style: AppTextStyles.bodySmall,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                item.message,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
