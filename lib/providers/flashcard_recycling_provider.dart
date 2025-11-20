import 'package:flutter/material.dart';
import '../services/integration_service.dart';
import '../services/flashcard_recycling_service.dart';

/// Provider for flashcard recycling statistics and lineage tracking
///
/// Manages recycling data and exposes it to UI:
/// - Reuse statistics (how many flashcards saved)
/// - Flashcard lineage (original + variations)
/// - Time saved metrics
class FlashcardRecyclingProvider extends ChangeNotifier {
  FlashcardRecyclingProvider({required IntegrationService integrationService})
      : _integrationService = integrationService;

  final IntegrationService _integrationService;

  // Recycling statistics
  RecyclingStatistics? _stats;
  bool _isLoadingStats = false;
  String? _statsError;

  // Current flashcard lineage
  FlashcardLineage? _currentLineage;
  bool _isLoadingLineage = false;
  String? _lineageError;

  // ============================================================================
  // GETTERS
  // ============================================================================

  RecyclingStatistics? get stats => _stats;
  bool get isLoadingStats => _isLoadingStats;
  String? get statsError => _statsError;

  FlashcardLineage? get currentLineage => _currentLineage;
  bool get isLoadingLineage => _isLoadingLineage;
  String? get lineageError => _lineageError;

  // Convenience getters for UI
  int get totalReused => _stats?.reusedFlashcards ?? 0;
  int get totalSaved => _stats?.totalReuses ?? 0;
  double get reuseRate => _stats?.reuseRate ?? 0.0;
  int get minutesSaved => _stats?.estimatedTimeSavedMinutes ?? 0;

  bool get hasStats => _stats != null;
  bool get hasLineage => _currentLineage != null;

  // ============================================================================
  // STATISTICS METHODS
  // ============================================================================

  /// Load recycling statistics for a user
  Future<void> loadStatistics({required String userId}) async {
    _isLoadingStats = true;
    _statsError = null;
    notifyListeners();

    try {
      print('📊 Loading recycling stats for user: $userId');

      final stats = await _integrationService.recyclingService
          .getRecyclingStatistics(userId: userId);

      _stats = stats;
      print(
          '✅ Loaded stats: ${stats.reusedFlashcards} flashcards reused, ${stats.estimatedTimeSavedMinutes} minutes saved');
    } catch (e, stackTrace) {
      print('❌ Error loading stats: $e\n$stackTrace');
      _statsError = e.toString();
    } finally {
      _isLoadingStats = false;
      notifyListeners();
    }
  }

  /// Refresh statistics
  Future<void> refreshStatistics({required String userId}) async {
    await loadStatistics(userId: userId);
  }

  /// Clear statistics (e.g., when user logs out)
  void clearStatistics() {
    _stats = null;
    _statsError = null;
    notifyListeners();
  }

  // ============================================================================
  // LINEAGE METHODS
  // ============================================================================

  /// Load lineage for a specific flashcard
  Future<void> loadLineage({required String flashcardId}) async {
    _isLoadingLineage = true;
    _lineageError = null;
    notifyListeners();

    try {
      print('🔍 Loading lineage for flashcard: $flashcardId');

      final lineage = await _integrationService.recyclingService
          .getFlashcardLineage(flashcardId: flashcardId);

      _currentLineage = lineage;
      print('✅ Loaded lineage: ${lineage.variations.length} variations');
    } catch (e, stackTrace) {
      print('❌ Error loading lineage: $e\n$stackTrace');
      _lineageError = e.toString();
    } finally {
      _isLoadingLineage = false;
      notifyListeners();
    }
  }

  /// Clear current lineage
  void clearLineage() {
    _currentLineage = null;
    _lineageError = null;
    notifyListeners();
  }

  // ============================================================================
  // UI HELPER METHODS
  // ============================================================================

  /// Get formatted time saved string
  String getFormattedTimeSaved() {
    if (_stats == null) return '0 minutes';

    final minutes = _stats!.estimatedTimeSavedMinutes;
    if (minutes < 60) {
      return '$minutes minutes';
    }

    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;

    if (remainingMinutes == 0) {
      return '$hours ${hours == 1 ? 'hour' : 'hours'}';
    }

    return '$hours ${hours == 1 ? 'hour' : 'hours'} $remainingMinutes minutes';
  }

  /// Get reuse rate as percentage string
  String getFormattedReuseRate() {
    if (_stats == null) return '0%';
    return '${(_stats!.reuseRate * 100).toStringAsFixed(1)}%';
  }

  /// Check if a flashcard is reused
  bool isFlashcardReused(Map<String, dynamic> flashcard) {
    return flashcard['timesReused'] != null &&
        (flashcard['timesReused'] as int) > 0;
  }

  /// Check if a flashcard is a variation
  bool isFlashcardVariation(Map<String, dynamic> flashcard) {
    return flashcard['isVariation'] == true;
  }

  /// Get variation number for display
  int getVariationNumber(Map<String, dynamic> flashcard) {
    return flashcard['variationNumber'] as int? ?? 0;
  }

  /// Get original flashcard ID for a variation
  String? getOriginalFlashcardId(Map<String, dynamic> flashcard) {
    return flashcard['originalFlashcardId'] as String?;
  }

  /// Get reuse count for a flashcard
  int getReuseCount(Map<String, dynamic> flashcard) {
    return flashcard['timesReused'] as int? ?? 0;
  }
}
