import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kandit/core/services/image_analysis_service.dart';
import 'package:kandit/features/home/domain/entities/home_item_summary.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';

/// Filter state for the Discover / Search tab.
class SearchFilterState {
  const SearchFilterState({
    this.query = '',
    this.selectedChip = 'All',
    this.visualLabels = const [],
    this.visualSummary,
  });

  final String query;
  final String selectedChip;
  final List<String> visualLabels;
  final String? visualSummary;

  bool get hasVisualFilter => visualLabels.isNotEmpty;

  SearchFilterState copyWith({
    String? query,
    String? selectedChip,
    List<String>? visualLabels,
    String? visualSummary,
    bool clearVisual = false,
  }) {
    return SearchFilterState(
      query: query ?? this.query,
      selectedChip: selectedChip ?? this.selectedChip,
      visualLabels: clearVisual ? const [] : (visualLabels ?? this.visualLabels),
      visualSummary:
          clearVisual ? null : (visualSummary ?? this.visualSummary),
    );
  }
}

class SearchFilterNotifier extends Notifier<SearchFilterState> {
  @override
  SearchFilterState build() => const SearchFilterState();

  void setQuery(String query) {
    state = state.copyWith(query: query);
  }

  void selectChip(String chip) {
    state = state.copyWith(selectedChip: chip);
  }

  void applyVisualAnalysis(ImageAnalysisResult analysis) {
    state = state.copyWith(
      selectedChip: analysis.suggestedCategoryLabel == 'More'
          ? 'All'
          : analysis.suggestedCategoryLabel,
      visualLabels: analysis.labels,
      visualSummary: analysis.summaryLine,
    );
  }

  void clearVisualFilter() {
    state = state.copyWith(clearVisual: true);
  }

  void reset() {
    state = const SearchFilterState();
  }
}

final searchFilterProvider =
    NotifierProvider<SearchFilterNotifier, SearchFilterState>(
  SearchFilterNotifier.new,
);

/// Real-time filtered items derived from Firestore [recentItemsProvider].
final searchResultsProvider =
    Provider.autoDispose<AsyncValue<List<HomeItemSummary>>>((ref) {
  final itemsAsync = ref.watch(recentItemsProvider);
  final filter = ref.watch(searchFilterProvider);

  return itemsAsync.whenData((items) {
    final query = filter.query.trim().toLowerCase();
    final chip = filter.selectedChip;
    final visualLabels =
        filter.visualLabels.map((e) => e.toLowerCase()).toSet();

    final filtered = items.where((item) {
      final matchesChip = switch (chip) {
        'All' => true,
        'Lost' => item.type == ItemReportType.lost,
        'Found' => item.type == ItemReportType.found,
        _ => item.category.label.toLowerCase() == chip.toLowerCase(),
      };
      if (!matchesChip) return false;

      if (query.isNotEmpty) {
        final inText = item.title.toLowerCase().contains(query) ||
            item.location.toLowerCase().contains(query) ||
            item.category.label.toLowerCase().contains(query) ||
            item.description.toLowerCase().contains(query);
        if (!inText) return false;
      }

      if (visualLabels.isNotEmpty) {
        final itemCorpus = <String>{
          ...item.imageLabels.map((e) => e.toLowerCase()),
          ...item.title.toLowerCase().split(RegExp(r'\s+')),
          ...item.description.toLowerCase().split(RegExp(r'\s+')),
          item.category.label.toLowerCase(),
        };
        final overlaps = visualLabels.any(itemCorpus.contains);
        if (!overlaps) return false;
      }

      return true;
    }).toList();

    return filtered
        .map(
          (item) => HomeItemSummary(
            id: item.id,
            title: item.title,
            location: item.location,
            type: item.type == ItemReportType.lost
                ? HomeItemType.lost
                : HomeItemType.found,
            category: item.category.label,
            timeAgoLabel: item.relativeDateLabel,
            imageUrl: item.imageUrl,
            reportedAt: item.createdAt,
            description: item.description,
            reporterName: item.reporterName,
          ),
        )
        .toList();
  });
});
