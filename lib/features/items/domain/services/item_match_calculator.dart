import 'dart:math' as math;

import '../entities/lost_found_item.dart';
import 'geo_distance.dart';

/// Result of comparing two [LostFoundItem]s for smart Lost/Found matching.
class MatchCandidate {
  const MatchCandidate({
    required this.sourceItem,
    required this.counterpartItem,
    required this.confidencePercent,
  });

  final LostFoundItem sourceItem;
  final LostFoundItem counterpartItem;
  final int confidencePercent;
}

/// Pure-Dart matching engine computing similarity between lost and found items.
abstract final class ItemMatchCalculator {
  static const Set<String> _stopWords = {
    'a',
    'an',
    'and',
    'at',
    'by',
    'for',
    'from',
    'in',
    'is',
    'it',
    'near',
    'of',
    'on',
    'or',
    'the',
    'to',
    'with',
  };

  /// Extracts normalized searchable tokens from free-form text.
  static Set<String> extractTokens(String text) {
    final cleaned = text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
    return cleaned
        .split(RegExp(r'\s+'))
        .where((token) => token.length >= 2 && !_stopWords.contains(token))
        .toSet();
  }

  /// Builds a deduplicated keyword list stored alongside a Firestore item.
  static List<String> buildKeywords({
    required String title,
    required ItemCategory category,
    required String location,
    required String description,
    List<String> imageLabels = const [],
  }) {
    final tokens = <String>{
      ...extractTokens(title),
      ...extractTokens(category.label),
      ...extractTokens(location),
      ...extractTokens(description),
      for (final label in imageLabels) ...extractTokens(label),
    };
    return tokens.take(30).toList()..sort();
  }

  /// Scores similarity from `0` to `100` between [a] and [b].
  static int scorePair(LostFoundItem a, LostFoundItem b) {
    if (a.id == b.id || a.type == b.type) return 0;
    if (a.status != ItemStatus.active || b.status != ItemStatus.active) return 0;

    var score = 0.0;

    // 1. Category alignment (up to 35 points).
    if (a.category == b.category) {
      score += 35;
    } else if (a.category == ItemCategory.more ||
        b.category == ItemCategory.more) {
      score += 12;
    }

    // 2. Title & description token overlap (up to 45 points).
    final titleA = extractTokens(a.title);
    final titleB = extractTokens(b.title);
    final titleOverlap = _jaccard(titleA, titleB);
    score += titleOverlap * 30;

    final bodyA = {
      ...titleA,
      ...extractTokens(a.description),
      for (final label in a.imageLabels) ...extractTokens(label),
    };
    final bodyB = {
      ...titleB,
      ...extractTokens(b.description),
      for (final label in b.imageLabels) ...extractTokens(label),
    };
    score += _jaccard(bodyA, bodyB) * 15;

    // Substring containment boost when one title contains the other.
    final lowerA = a.title.trim().toLowerCase();
    final lowerB = b.title.trim().toLowerCase();
    if (lowerA.isNotEmpty &&
        lowerB.isNotEmpty &&
        (lowerA.contains(lowerB) || lowerB.contains(lowerA))) {
      score += 10;
    }

    // 3. Location proximity / overlap (up to 20 points).
    final locA = extractTokens(a.location);
    final locB = extractTokens(b.location);
    var locationScore = _jaccard(locA, locB) * 20;
    if (a.hasCoordinates && b.hasCoordinates) {
      final km = GeoDistance.calculateKm(
        a.latitude!,
        a.longitude!,
        b.latitude!,
        b.longitude!,
      );
      final gpsScore = switch (km) {
        <= 0.5 => 20.0,
        <= 2.0 => 15.0,
        <= 5.0 => 10.0,
        <= 15.0 => 5.0,
        _ => 0.0,
      };
      if (gpsScore > locationScore) {
        locationScore = gpsScore;
      }
    }
    score += locationScore;

    return math.min(100, math.max(0, score.round()));
  }

  /// Finds matching opposite-type reports sorted highest confidence first.
  static List<MatchCandidate> findMatchesFor(
    LostFoundItem target,
    Iterable<LostFoundItem> pool, {
    int minConfidence = 35,
  }) {
    final results = <MatchCandidate>[];
    for (final item in pool) {
      if (item.reporterId == target.reporterId) continue;
      final score = scorePair(target, item);
      if (score >= minConfidence) {
        results.add(
          MatchCandidate(
            sourceItem: target,
            counterpartItem: item,
            confidencePercent: score,
          ),
        );
      }
    }
    results.sort((a, b) => b.confidencePercent.compareTo(a.confidencePercent));
    return results;
  }

  static double _jaccard(Set<String> a, Set<String> b) {
    if (a.isEmpty || b.isEmpty) return 0;
    final intersection = a.intersection(b).length;
    if (intersection == 0) return 0;
    final union = a.union(b).length;
    return intersection / union;
  }
}
