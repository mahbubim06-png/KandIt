import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:kandit/core/constants/app_routes.dart';
import 'package:kandit/core/shared/widgets/kandit_app_bar.dart';
import 'package:kandit/core/shared/widgets/kandit_button.dart';
import 'package:kandit/core/shared/widgets/kandit_text_field.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_radii.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';
import 'package:kandit/features/auth/presentation/providers/auth_providers.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';
import 'package:kandit/features/items/domain/services/item_match_calculator.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';
import 'package:kandit/features/search/presentation/providers/search_providers.dart';

class _AssistantMessage {
  const _AssistantMessage({
    required this.text,
    required this.isUser,
    this.matchedItem,
    this.searchQuery,
  });

  final String text;
  final bool isUser;
  final LostFoundItem? matchedItem;
  final String? searchQuery;
}

/// KandIt AI Assistant screen matching Figma frame `1:20` powered by live
/// Firestore reports.
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key, this.initialPrompt});

  final String? initialPrompt;

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final TextEditingController _inputController = TextEditingController();
  final List<_AssistantMessage> _messages = [];
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _initialized) return;
      _initialized = true;
      final user = ref.read(authStateChangesProvider).asData?.value ??
          ref.read(authRepositoryProvider).currentUser;
      final firstName = (user?.displayName.trim().isNotEmpty ?? false)
          ? user!.displayName.trim().split(RegExp(r'\s+')).first
          : 'there';
      setState(() {
        _messages.add(
          _AssistantMessage(
            text: 'Hi $firstName! What did you lose or find?',
            isUser: false,
          ),
        );
      });
      final initial = widget.initialPrompt?.trim();
      if (initial != null && initial.isNotEmpty) {
        _sendText(initial);
      }
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _send() {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    _inputController.clear();
    _sendText(text);
  }

  void _sendText(String text) {
    final items = ref.read(recentItemsProvider).asData?.value ?? const [];
    final tokens = ItemMatchCalculator.extractTokens(text);

    LostFoundItem? bestItem;
    var bestScore = 0;

    for (final item in items) {
      final haystack = {
        ...ItemMatchCalculator.extractTokens(item.title),
        ...ItemMatchCalculator.extractTokens(item.location),
        ...ItemMatchCalculator.extractTokens(item.category.label),
        ...ItemMatchCalculator.extractTokens(item.description),
        for (final label in item.imageLabels)
          ...ItemMatchCalculator.extractTokens(label),
      };
      final overlap = tokens.intersection(haystack).length;
      if (overlap > bestScore) {
        bestScore = overlap;
        bestItem = item;
      }
    }

    setState(() {
      _messages.add(_AssistantMessage(text: text, isUser: true));
      if (bestItem != null) {
        _messages.add(
          _AssistantMessage(
            text: 'I found a likely match in recent reports. Take a look:',
            isUser: false,
            matchedItem: bestItem,
            searchQuery: tokens.isNotEmpty ? tokens.first : text,
          ),
        );
      } else {
        _messages.add(
          _AssistantMessage(
            text: items.isEmpty
                ? 'No reports are posted yet. You can file a report now and KandIt will alert you automatically when a match appears.'
                : 'I did not find a direct match in the latest reports yet. Try searching with broader keywords or submit a report so we notify you automatically.',
            isUser: false,
            searchQuery: tokens.isNotEmpty ? tokens.first : text,
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Keep live recent items active for matching queries.
    ref.watch(recentItemsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const KanditAppBar(
        title: 'AI Assistant',
        showBackButton: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.separated(
                padding: AppSpacing.screenPadding,
                itemCount: _messages.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  return Column(
                    crossAxisAlignment: msg.isUser
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      Container(
                        constraints: const BoxConstraints(maxWidth: 290),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: msg.isUser
                              ? AppColors.darkGreen
                              : AppColors.secondarySurface,
                          borderRadius: AppRadii.card,
                        ),
                        child: Text(
                          msg.text,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: msg.isUser
                                ? AppColors.surface
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (msg.matchedItem != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        _MatchedItemPreviewCard(
                          item: msg.matchedItem!,
                          onTap: () => context.push(
                            AppRoutes.itemDetailsPath(msg.matchedItem!.id),
                          ),
                        ),
                      ],
                      if (!msg.isUser && msg.searchQuery != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        KanditButton(
                          label: 'Search matching items',
                          variant: KanditButtonVariant.secondary,
                          size: KanditButtonSize.compact,
                          onPressed: () {
                            ref
                                .read(searchFilterProvider.notifier)
                                .setQuery(msg.searchQuery!);
                            context.go(AppRoutes.search);
                          },
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
                AppSpacing.screenHorizontal,
                AppSpacing.base,
              ),
              decoration: const BoxDecoration(
                color: AppColors.background,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: KanditTextField(
                      controller: _inputController,
                      hintText: 'Ask about lost or found items...',
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Material(
                    color: AppColors.primaryButton,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: _send,
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 52,
                        height: 52,
                        child: Center(
                          child: SvgPicture.asset(
                            'assets/icons/arrow_right.svg',
                            width: 22,
                            height: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MatchedItemPreviewCard extends StatelessWidget {
  const _MatchedItemPreviewCard({
    required this.item,
    required this.onTap,
  });

  final LostFoundItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.card,
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.card,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: AppRadii.mdRadius,
                ),
                child: SvgPicture.asset(
                  item.category.iconAsset,
                  width: 24,
                  height: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.homeSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
