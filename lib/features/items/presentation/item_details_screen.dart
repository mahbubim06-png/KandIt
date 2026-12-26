import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:kandit/core/constants/app_routes.dart';
import 'package:kandit/core/error/failure.dart';
import 'package:kandit/core/shared/widgets/kandit_app_bar.dart';
import 'package:kandit/core/shared/widgets/kandit_banner.dart';
import 'package:kandit/core/shared/widgets/kandit_button.dart';
import 'package:kandit/core/shared/widgets/kandit_empty_state.dart';
import 'package:kandit/core/shared/widgets/kandit_error_state.dart';
import 'package:kandit/core/shared/widgets/kandit_loading_view.dart';
import 'package:kandit/core/shared/widgets/kandit_text_field.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_radii.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';
import 'package:kandit/core/utils/validators.dart';
import 'package:kandit/features/auth/presentation/providers/auth_providers.dart';
import 'package:kandit/features/items/domain/entities/item_claim.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';
import 'package:kandit/features/items/domain/repositories/items_repository.dart';
import 'package:kandit/features/items/domain/services/geo_distance.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';
import 'package:kandit/features/items/presentation/providers/location_providers.dart';
import 'package:kandit/features/items/presentation/widgets/item_location_map_widget.dart';

/// Item details view matching Figma frame `1:18` with real Firestore claim,
/// owner verification, resolution, and AI assistant integration.
class ItemDetailsScreen extends ConsumerStatefulWidget {
  const ItemDetailsScreen({
    super.key,
    required this.itemId,
  });

  final String itemId;

  @override
  ConsumerState<ItemDetailsScreen> createState() => _ItemDetailsScreenState();
}

class _ItemDetailsScreenState extends ConsumerState<ItemDetailsScreen> {
  bool _busy = false;

  Future<void> _openClaimSheet(LostFoundItem item) async {
    final user = ref.read(authStateChangesProvider).asData?.value ??
        ref.read(authRepositoryProvider).currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to submit a claim.')),
      );
      return;
    }

    final result = await showModalBottomSheet<({String note, String contact})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.bottomSheet),
      builder: (_) => _ClaimBottomSheet(
        isFound: item.type == ItemReportType.found,
        initialContact: user.phoneNumber?.trim().isNotEmpty == true
            ? user.phoneNumber!
            : user.email,
      ),
    );

    if (result == null || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(itemsRepositoryProvider).submitClaim(
            SubmitClaimParams(
              item: item,
              claimantId: user.uid,
              claimantName: user.displayName,
              claimantEmail: user.email,
              verificationNote: result.note,
              contactInfo: result.contact,
            ),
          );
      if (!mounted) return;
      ref.invalidate(itemByIdProvider(widget.itemId));
      ref.invalidate(itemClaimsProvider(widget.itemId));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Submitted! The reporter has been notified.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      final message = error is Failure
          ? error.message
          : 'Could not submit your response. Please try again.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _respondToClaim(
    LostFoundItem item,
    ItemClaim claim,
    bool accept,
  ) async {
    setState(() => _busy = true);
    try {
      await ref.read(itemsRepositoryProvider).respondToClaim(
            claimId: claim.id,
            itemId: item.id,
            claimantId: claim.claimantId,
            itemTitle: item.title,
            accept: accept,
          );
      if (!mounted) return;
      ref.invalidate(itemByIdProvider(widget.itemId));
      ref.invalidate(itemClaimsProvider(widget.itemId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            accept
                ? 'Claim accepted and item marked resolved!'
                : 'Claim declined and item reopened.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is Failure ? error.message : 'Failed to update claim.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleResolved(LostFoundItem item) async {
    final nextStatus = item.status == ItemStatus.resolved
        ? ItemStatus.active
        : ItemStatus.resolved;
    setState(() => _busy = true);
    try {
      await ref.read(itemsRepositoryProvider).updateItemStatus(
            itemId: item.id,
            status: nextStatus,
          );
      if (!mounted) return;
      ref.invalidate(itemByIdProvider(widget.itemId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextStatus == ItemStatus.resolved
                ? 'Report marked as resolved.'
                : 'Report reopened.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is Failure ? error.message : 'Could not update status.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmDelete(LostFoundItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete report?'),
        content: Text(
          'This will permanently remove "${item.title}" from KandIt.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(itemsRepositoryProvider).deleteItem(itemId: item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report deleted.')),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.home);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is Failure ? error.message : 'Could not delete report.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final itemAsync = ref.watch(itemByIdProvider(widget.itemId));
    final currentUser = ref.watch(authStateChangesProvider).asData?.value ??
        ref.read(authRepositoryProvider).currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const KanditAppBar(title: 'Item details', showBackButton: true),
      body: itemAsync.when(
        loading: () => const KanditLoadingView(message: 'Loading item...'),
        error: (error, _) => KanditErrorState(
          failure: error is Failure ? error : null,
          message: error is Failure ? null : error.toString(),
          onRetry: () => ref.invalidate(itemByIdProvider(widget.itemId)),
        ),
        data: (item) {
          if (item == null) {
            return const KanditEmptyState(
              title: 'Item not found',
              message: 'This report may have been resolved or deleted.',
            );
          }

          final isOwner = item.isOwnedBy(currentUser?.uid);
          final isFound = item.type == ItemReportType.found;
          final userLocation = ref.watch(currentLocationProvider).point;
          final distanceLabel = (item.hasCoordinates && userLocation != null)
              ? GeoDistance.formatAway(
                  GeoDistance.calculateKm(
                    userLocation.latitude,
                    userLocation.longitude,
                    item.latitude!,
                    item.longitude!,
                  ),
                )
              : null;

          return SafeArea(
            child: KanditLoadingOverlay(
              isLoading: _busy,
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: AppSpacing.screenPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: SizedBox(
                              height: 280,
                              child: _DetailPhoto(item: item),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            children: [
                              _TagChip(
                                label: item.typeLabel,
                                bgColor: isFound
                                    ? AppColors.navActive
                                    : AppColors.peachTint,
                                fgColor: isFound
                                    ? AppColors.darkGreen
                                    : AppColors.accentBrown,
                              ),
                              _TagChip(
                                label: item.category.label,
                                bgColor: AppColors.cream,
                                fgColor: AppColors.accentBrown,
                              ),
                              if (item.status != ItemStatus.active)
                                _TagChip(
                                  label: item.status == ItemStatus.resolved
                                      ? 'Resolved'
                                      : 'Claim pending',
                                  bgColor: AppColors.secondarySurface,
                                  fgColor: AppColors.darkGreen,
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(item.title, style: AppTextStyles.display),
                          const SizedBox(height: AppSpacing.md),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.secondarySurface,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  padding: const EdgeInsets.all(11),
                                  decoration: const BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: AppRadii.mdRadius,
                                  ),
                                  child: SvgPicture.asset(
                                    'assets/icons/pin.svg',
                                    width: 22,
                                    height: 22,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.location,
                                        style: AppTextStyles.labelLarge,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        distanceLabel != null
                                            ? '${item.reportedMetaLabel} · $distanceLabel'
                                            : item.reportedMetaLabel,
                                        style: AppTextStyles.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (item.hasCoordinates) ...[
                            const SizedBox(height: AppSpacing.md),
                            ItemLocationMapCard(
                              item: item,
                              distanceLabel: distanceLabel,
                              onOpenFullMap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => ItemFullMapScreen(
                                      item: item,
                                      userLatitude: userLocation?.latitude,
                                      userLongitude: userLocation?.longitude,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            item.description.isNotEmpty
                                ? item.description
                                : 'No extra description provided.',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textMuted,
                              height: 21 / 14,
                            ),
                          ),
                          if (isOwner) ...[
                            const SizedBox(height: AppSpacing.lg),
                            _OwnerClaimsSection(
                              item: item,
                              onRespond: (claim, accept) =>
                                  _respondToClaim(item, claim, accept),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  _BottomActionsBar(
                    item: item,
                    isOwner: isOwner,
                    onClaimTap: () => _openClaimSheet(item),
                    onAskAssistantTap: () => context.push(
                      AppRoutes.assistant,
                      extra:
                          'Help me with "${item.title}" (${item.typeLabel} at ${item.location})',
                    ),
                    onToggleResolvedTap: () => _toggleResolved(item),
                    onDeleteTap: () => _confirmDelete(item),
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

class _ClaimBottomSheet extends StatefulWidget {
  const _ClaimBottomSheet({
    required this.isFound,
    required this.initialContact,
  });

  final bool isFound;
  final String initialContact;

  @override
  State<_ClaimBottomSheet> createState() => _ClaimBottomSheetState();
}

class _ClaimBottomSheetState extends State<_ClaimBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _noteController = TextEditingController();
  late final TextEditingController _contactController =
      TextEditingController(text: widget.initialContact);

  @override
  void dispose() {
    _noteController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isFound = widget.isFound;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
        AppSpacing.screenHorizontal,
        MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isFound ? 'Verify ownership' : 'Report sighting / found item',
              style: AppTextStyles.h2,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              isFound
                  ? 'Describe a unique mark, inside item, or detail so the finder can confirm it belongs to you.'
                  : 'Tell the owner where you spotted or secured this item and how they can reach you.',
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: AppSpacing.base),
            KanditTextField(
              controller: _noteController,
              label: 'Verification details',
              hintText: isFound
                  ? 'e.g. Purple keychain and student ID inside front pocket'
                  : 'e.g. Secured at the Library desk, tag #14',
              maxLines: 3,
              minLines: 2,
              validator: KanditValidators.claimVerificationNote,
            ),
            const SizedBox(height: AppSpacing.md),
            KanditTextField(
              controller: _contactController,
              label: 'Contact (email or phone)',
              hintText: 'How should they reach you?',
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Please provide contact info.'
                  : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            KanditButton.primary(
              label: isFound ? 'Submit claim' : 'Notify owner',
              onPressed: () {
                if (_formKey.currentState?.validate() ?? false) {
                  Navigator.of(context).pop((
                    note: _noteController.text,
                    contact: _contactController.text,
                  ));
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerClaimsSection extends ConsumerWidget {
  const _OwnerClaimsSection({
    required this.item,
    required this.onRespond,
  });

  final LostFoundItem item;
  final void Function(ItemClaim claim, bool accept) onRespond;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final claimsAsync = ref.watch(itemClaimsProvider(item.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Claims & responses', style: AppTextStyles.h3),
        const SizedBox(height: AppSpacing.sm),
        claimsAsync.when(
          loading: () => const KanditSkeletonBox(height: 84),
          error: (error, _) => KanditBanner(
            tone: KanditBannerTone.error,
            message: error is Failure ? error.message : error.toString(),
          ),
          data: (claims) {
            if (claims.isEmpty) {
              return Container(
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadii.card,
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'No claims or sightings submitted yet.',
                  style: AppTextStyles.bodySmall,
                ),
              );
            }
            return Column(
              children: [
                for (final claim in claims) ...[
                  Container(
                    padding: AppSpacing.cardPadding,
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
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
                                claim.claimantName,
                                style: AppTextStyles.titleSmall,
                              ),
                            ),
                            _TagChip(
                              label: claim.status.name.toUpperCase(),
                              bgColor: claim.status == ClaimStatus.accepted
                                  ? AppColors.secondarySurface
                                  : claim.status == ClaimStatus.declined
                                      ? AppColors.errorTint
                                      : AppColors.cream,
                              fgColor: claim.status == ClaimStatus.declined
                                  ? AppColors.error
                                  : AppColors.darkGreen,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          claim.verificationNote,
                          style: AppTextStyles.bodyMedium,
                        ),
                        if (claim.contactInfo != null &&
                            claim.contactInfo!.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Contact: ${claim.contactInfo}',
                            style: AppTextStyles.bodySmall,
                          ),
                        ],
                        if (claim.status == ClaimStatus.pending) ...[
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: [
                              Expanded(
                                child: KanditButton.outlined(
                                  label: 'Decline',
                                  size: KanditButtonSize.compact,
                                  onPressed: () => onRespond(claim, false),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: KanditButton.primary(
                                  label: 'Accept',
                                  size: KanditButtonSize.compact,
                                  onPressed: () => onRespond(claim, true),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _BottomActionsBar extends StatelessWidget {
  const _BottomActionsBar({
    required this.item,
    required this.isOwner,
    required this.onClaimTap,
    required this.onAskAssistantTap,
    required this.onToggleResolvedTap,
    required this.onDeleteTap,
  });

  final LostFoundItem item;
  final bool isOwner;
  final VoidCallback onClaimTap;
  final VoidCallback onAskAssistantTap;
  final VoidCallback onToggleResolvedTap;
  final VoidCallback onDeleteTap;

  @override
  Widget build(BuildContext context) {
    final isFound = item.type == ItemReportType.found;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        10,
        AppSpacing.screenHorizontal,
        12,
      ),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: isOwner
          ? Row(
              children: [
                Expanded(
                  child: KanditButton.danger(
                    label: 'Delete',
                    onPressed: onDeleteTap,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 2,
                  child: KanditButton.primary(
                    label: item.status == ItemStatus.resolved
                        ? 'Reopen report'
                        : 'Mark resolved',
                    onPressed: onToggleResolvedTap,
                  ),
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (item.status != ItemStatus.resolved) ...[
                  KanditButton.primary(
                    label: isFound
                        ? 'This is mine – claim it'
                        : 'I found this item',
                    leadingIcon: const Icon(Icons.arrow_forward_rounded),
                    onPressed: onClaimTap,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                KanditButton(
                  label: 'Ask the AI assistant',
                  variant: KanditButtonVariant.secondary,
                  leadingIcon: SvgPicture.asset(
                    'assets/icons/chat_dark.svg',
                    width: 22,
                    height: 22,
                  ),
                  onPressed: onAskAssistantTap,
                ),
              ],
            ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  final String label;
  final Color bgColor;
  final Color fgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: fgColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _DetailPhoto extends StatelessWidget {
  const _DetailPhoto({required this.item});

  final LostFoundItem item;

  @override
  Widget build(BuildContext context) {
    final url = item.imageUrl?.trim();
    if (url != null && url.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        placeholder: (_, _) => const KanditSkeletonBox(height: 280),
        errorWidget: (_, _, _) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.cream,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(item.category.iconAsset, width: 48, height: 48),
            const SizedBox(height: AppSpacing.sm),
            Text(
              item.category.label,
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.accentBrown,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
