import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kandit/core/error/failure.dart';
import 'package:kandit/core/services/image_analysis_service.dart';
import 'package:kandit/features/auth/presentation/providers/auth_providers.dart';
import 'package:kandit/features/home/domain/entities/home_item_summary.dart';
import 'package:kandit/features/items/domain/entities/lost_found_item.dart';
import 'package:kandit/features/items/domain/repositories/items_repository.dart';
import 'package:kandit/features/items/presentation/providers/items_providers.dart';

/// Tracks whether the Report tab is creating a lost or found report.
class ReportModeNotifier extends Notifier<HomeItemType> {
  @override
  HomeItemType build() => HomeItemType.lost;

  void setMode(HomeItemType mode) {
    state = mode;
  }

  void toggle() {
    state = state == HomeItemType.lost ? HomeItemType.found : HomeItemType.lost;
  }
}

final reportModeProvider = NotifierProvider<ReportModeNotifier, HomeItemType>(
  ReportModeNotifier.new,
);

/// UI state for publishing a real Lost/Found report with optional photo & AI
/// photo tagging.
class ReportFormState {
  const ReportFormState({
    this.isSubmitting = false,
    this.isAnalyzingPhoto = false,
    this.photoBytes,
    this.photoFileName,
    this.analysis,
    this.errorMessage,
  });

  final bool isSubmitting;
  final bool isAnalyzingPhoto;
  final Uint8List? photoBytes;
  final String? photoFileName;
  final ImageAnalysisResult? analysis;
  final String? errorMessage;

  ReportFormState copyWith({
    bool? isSubmitting,
    bool? isAnalyzingPhoto,
    Uint8List? photoBytes,
    String? photoFileName,
    ImageAnalysisResult? analysis,
    bool clearPhoto = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ReportFormState(
      isSubmitting: isSubmitting ?? this.isSubmitting,
      isAnalyzingPhoto: isAnalyzingPhoto ?? this.isAnalyzingPhoto,
      photoBytes: clearPhoto ? null : (photoBytes ?? this.photoBytes),
      photoFileName:
          clearPhoto ? null : (photoFileName ?? this.photoFileName),
      analysis: clearPhoto ? null : (analysis ?? this.analysis),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class ReportController extends Notifier<ReportFormState> {
  @override
  ReportFormState build() => const ReportFormState();

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  void clearPhoto() {
    state = state.copyWith(clearPhoto: true);
  }

  Future<ImageAnalysisResult?> attachAndAnalyzePhoto({
    required Uint8List bytes,
    required String fileName,
  }) async {
    state = state.copyWith(
      isAnalyzingPhoto: true,
      photoBytes: bytes,
      photoFileName: fileName,
      clearError: true,
    );
    try {
      final result = await ref.read(imageAnalysisServiceProvider).analyzeImage(
            bytes: bytes,
            fileName: fileName,
          );
      if (ref.mounted) {
        state = state.copyWith(
          isAnalyzingPhoto: false,
          analysis: result,
        );
      }
      return result;
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(isAnalyzingPhoto: false);
      }
      return null;
    }
  }

  Future<LostFoundItem?> submitReport({
    required ItemReportType type,
    required String title,
    required ItemCategory category,
    required DateTime eventDate,
    required String location,
    required String description,
    String? currentLocation,
    double? latitude,
    double? longitude,
    String? locationSource,
  }) async {
    final user = ref.read(authStateChangesProvider).asData?.value ??
        ref.read(authRepositoryProvider).currentUser;
    if (user == null) {
      state = state.copyWith(
        errorMessage: 'Please sign in before submitting a report.',
      );
      return null;
    }

    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final created = await ref.read(itemsRepositoryProvider).createItemReport(
            CreateItemReportParams(
              title: title,
              type: type,
              category: category,
              location: location,
              description: description,
              currentLocation: currentLocation,
              latitude: latitude,
              longitude: longitude,
              locationSource: locationSource,
              eventDate: eventDate,
              reporterId: user.uid,
              reporterName: user.displayName,
              reporterEmail: user.email,
              imageBytes: state.photoBytes,
              imageFileName: state.photoFileName,
              imageLabels: state.analysis?.labels ?? const [],
            ),
          );
      if (ref.mounted) {
        state = const ReportFormState();
      }
      return created;
    } catch (error) {
      final message = error is Failure
          ? error.message
          : 'Could not publish report. Please try again.';
      if (ref.mounted) {
        state = state.copyWith(isSubmitting: false, errorMessage: message);
      }
      return null;
    }
  }
}

final reportControllerProvider =
    NotifierProvider<ReportController, ReportFormState>(ReportController.new);
