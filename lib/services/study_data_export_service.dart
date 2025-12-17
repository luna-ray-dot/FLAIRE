import '../models/battle_statistics.dart';
import '../models/flashcard.dart';
import '../utils/logger.dart';

/// Service for exporting study data to CSV format
///
/// Supports exporting:
/// - Battle statistics and history
/// - Flashcard study data
/// - Performance trends
/// - Subject-wise analytics
class StudyDataExportService {
  /// Export battle statistics to CSV
  Future<String> exportBattleStatistics({
    required BattleStatistics stats,
    required List<BattleHistoryItem> history,
    required List<SubjectStatistics> subjectStats,
    required List<PerformanceTrend> trends,
  }) async {
    try {
      final buffer = StringBuffer();

      // Header
      buffer.writeln('FLAIRE Battle Statistics Export');
      buffer.writeln('Export Date: ${_formatDateTime(DateTime.now())}');
      buffer.writeln('');

      // === OVERALL STATISTICS ===
      buffer.writeln('=== Overall Statistics ===');
      buffer.writeln('Metric,Value');
      buffer.writeln('Total Battles,${stats.totalBattles}');
      buffer.writeln('Wins,${stats.wins}');
      buffer.writeln('Losses,${stats.losses}');
      buffer.writeln('Draws,${stats.draws}');
      buffer.writeln('Win Rate,${(stats.winRate * 100).toStringAsFixed(1)}%');
      buffer.writeln(
          'Average Accuracy,${(stats.averageAccuracy * 100).toStringAsFixed(1)}%');
      buffer.writeln('Total XP Earned,${stats.totalXPEarned}');
      buffer.writeln('Average Score,${stats.averageScore.toStringAsFixed(1)}');
      buffer.writeln('Current Streak,${stats.currentStreak}');
      buffer.writeln('Longest Streak,${stats.longestStreak}');
      buffer.writeln('Perfect Games,${stats.perfectGames}');
      buffer.writeln('Comeback Wins,${stats.comebackWins}');
      buffer.writeln('');

      // === SUBJECT STATISTICS ===
      buffer.writeln('=== Statistics by Subject ===');
      buffer.writeln(
          'Subject,Battles,Wins,Losses,Draws,Win Rate,Avg Accuracy,Avg Score');
      for (final subject in subjectStats) {
        buffer.writeln(
          '${subject.subject},'
          '${subject.totalBattles},'
          '${subject.wins},'
          '${subject.losses},'
          '${subject.draws},'
          '${(subject.winRate * 100).toStringAsFixed(1)}%,'
          '${(subject.averageAccuracy * 100).toStringAsFixed(1)}%,'
          '${subject.averageScore.toStringAsFixed(1)}',
        );
      }
      buffer.writeln('');

      // === PERFORMANCE TRENDS ===
      buffer.writeln('=== Performance Trends (Last 30 Days) ===');
      buffer.writeln('Date,Battles,Win Rate,Accuracy,Avg Score');
      for (final trend in trends) {
        buffer.writeln(
          '${_formatDate(trend.date)},'
          '${trend.battlesPlayed},'
          '${(trend.winRate * 100).toStringAsFixed(1)}%,'
          '${(trend.accuracy * 100).toStringAsFixed(1)}%,'
          '${trend.averageScore.toStringAsFixed(1)}',
        );
      }
      buffer.writeln('');

      // === BATTLE HISTORY ===
      buffer.writeln('=== Battle History (Recent 20) ===');
      buffer.writeln(
          'Date,Opponent,Subject,Difficulty,Result,Score,Accuracy,XP Earned');
      for (final battle in history) {
        buffer.writeln(
          '${_formatDateTime(battle.completedAt)},'
          '${battle.opponentName},'
          '${battle.subject},'
          '${battle.difficulty},'
          '${battle.result.name},'
          '${battle.myScore}-${battle.opponentScore},'
          '${(battle.accuracy * 100).toStringAsFixed(1)}%,'
          '${battle.xpEarned}',
        );
      }
      buffer.writeln('');

      return buffer.toString();
    } catch (e) {
      Logger.error('Error exporting battle statistics to CSV: $e');
      rethrow;
    }
  }

  /// Export flashcard study data to CSV
  Future<String> exportFlashcardData({
    required List<Flashcard> flashcards,
    String? filterTopic,
  }) async {
    try {
      final buffer = StringBuffer();

      // Header
      buffer.writeln('FLAIRE Flashcard Study Data Export');
      buffer.writeln('Export Date: ${_formatDateTime(DateTime.now())}');
      if (filterTopic != null) {
        buffer.writeln('Filter: Topic = $filterTopic');
      }
      buffer.writeln('');

      // Summary
      final totalCards = flashcards.length;
      final dueCards = flashcards.where((f) => f.isDueForReview).length;
      final masteredCards = flashcards
          .where((f) => f.repetition >= 3 && f.easeFactor >= 2.5)
          .length;
      final avgEaseFactor = flashcards.isEmpty
          ? 0.0
          : flashcards.map((f) => f.easeFactor).reduce((a, b) => a + b) /
              flashcards.length;

      buffer.writeln('=== Summary ===');
      buffer.writeln('Metric,Value');
      buffer.writeln('Total Cards,$totalCards');
      buffer.writeln('Due for Review,$dueCards');
      buffer.writeln('Mastered,$masteredCards');
      buffer.writeln('In Learning,${totalCards - masteredCards}');
      buffer.writeln('Average Ease Factor,${avgEaseFactor.toStringAsFixed(2)}');
      buffer.writeln('');

      // Detailed card data
      buffer.writeln('=== Flashcard Details ===');
      buffer.writeln(
        'ID,Topic,Subject,Difficulty,Created Date,Next Review,'
        'Review Count,Correct Reviews,Accuracy,Ease Factor,Interval (days),'
        'Repetition,Consecutive Correct,Last Reviewed,Status',
      );

      for (final card in flashcards) {
        final accuracy = card.totalReviews > 0
            ? (card.correctReviews / card.totalReviews * 100).toStringAsFixed(1)
            : '0.0';
        final status = card.repetition >= 3 && card.easeFactor >= 2.5
            ? 'Mastered'
            : card.isDueForReview
                ? 'Due'
                : 'Learning';
        final lastReviewed = card.lastReviewedAt != null
            ? _formatDateTime(card.lastReviewedAt!)
            : 'Never';

        buffer.writeln(
          '${card.id},'
          '${_escapeCsv(card.topic)},'
          '${card.subjectId},'
          '${card.difficulty},'
          '${_formatDate(card.createdAt)},'
          '${_formatDate(card.nextReviewDate)},'
          '${card.reviewCount},'
          '${card.correctReviews},'
          '$accuracy%,'
          '${card.easeFactor.toStringAsFixed(2)},'
          '${card.interval},'
          '${card.repetition},'
          '${card.consecutiveCorrect},'
          '$lastReviewed,'
          '$status',
        );
      }
      buffer.writeln('');

      // Topic breakdown
      final Map<String, List<Flashcard>> topicGroups = {};
      for (final card in flashcards) {
        final topic = card.topic.isEmpty ? 'Uncategorized' : card.topic;
        topicGroups.putIfAbsent(topic, () => []).add(card);
      }

      buffer.writeln('=== Statistics by Topic ===');
      buffer.writeln(
          'Topic,Total Cards,Due,Mastered,Avg Ease Factor,Avg Accuracy');
      for (final entry in topicGroups.entries) {
        final cards = entry.value;
        final due = cards.where((f) => f.isDueForReview).length;
        final mastered =
            cards.where((f) => f.repetition >= 3 && f.easeFactor >= 2.5).length;
        final avgEase = cards.map((f) => f.easeFactor).reduce((a, b) => a + b) /
            cards.length;
        final avgAcc = cards.map((f) {
              return f.totalReviews > 0
                  ? f.correctReviews / f.totalReviews
                  : 0.0;
            }).reduce((a, b) => a + b) /
            cards.length;

        buffer.writeln(
          '${_escapeCsv(entry.key)},'
          '${cards.length},'
          '$due,'
          '$mastered,'
          '${avgEase.toStringAsFixed(2)},'
          '${(avgAcc * 100).toStringAsFixed(1)}%',
        );
      }

      return buffer.toString();
    } catch (e) {
      Logger.error('Error exporting flashcard data to CSV: $e');
      rethrow;
    }
  }

  /// Export combined study progress report
  Future<String> exportStudyProgressReport({
    required BattleStatistics? battleStats,
    required List<Flashcard> flashcards,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final buffer = StringBuffer();

      // Header
      buffer.writeln('FLAIRE Study Progress Report');
      buffer.writeln(
          'Period: ${_formatDate(startDate)} to ${_formatDate(endDate)}');
      buffer.writeln('Generated: ${_formatDateTime(DateTime.now())}');
      buffer.writeln('');

      // === BATTLE PERFORMANCE ===
      if (battleStats != null) {
        buffer.writeln('=== Battle Performance ===');
        buffer.writeln('Metric,Value');
        buffer.writeln('Total Battles,${battleStats.totalBattles}');
        buffer.writeln(
            'Win Rate,${(battleStats.winRate * 100).toStringAsFixed(1)}%');
        buffer.writeln(
            'Average Accuracy,${(battleStats.averageAccuracy * 100).toStringAsFixed(1)}%');
        buffer.writeln('Total XP Earned,${battleStats.totalXPEarned}');
        buffer.writeln(
            'Performance Rating,${battleStats.performanceRating.toStringAsFixed(1)}');
        buffer.writeln('Performance Tier,${battleStats.performanceTier}');
        buffer.writeln('Current Streak,${battleStats.currentStreak}');
        buffer.writeln('');
      }

      // === FLASHCARD PROGRESS ===
      buffer.writeln('=== Flashcard Progress ===');
      final totalCards = flashcards.length;
      final dueCards = flashcards.where((f) => f.isDueForReview).length;
      final masteredCards = flashcards
          .where((f) => f.repetition >= 3 && f.easeFactor >= 2.5)
          .length;
      final totalReviews = flashcards.isEmpty
          ? 0
          : flashcards.map((f) => f.reviewCount).reduce((a, b) => a + b);
      final totalCorrect = flashcards.isEmpty
          ? 0
          : flashcards.map((f) => f.correctReviews).reduce((a, b) => a + b);

      buffer.writeln('Metric,Value');
      buffer.writeln('Total Cards,$totalCards');
      buffer.writeln('Mastered Cards,$masteredCards');
      buffer.writeln(
          'Mastery Rate,${totalCards > 0 ? (masteredCards / totalCards * 100).toStringAsFixed(1) : "0.0"}%');
      buffer.writeln('Cards Due,$dueCards');
      buffer.writeln('Total Reviews,$totalReviews');
      buffer.writeln(
          'Overall Accuracy,${totalReviews > 0 ? (totalCorrect / totalReviews * 100).toStringAsFixed(1) : "0.0"}%');
      buffer.writeln('');

      // === STUDY RECOMMENDATIONS ===
      buffer.writeln('=== Study Recommendations ===');
      if (dueCards > 0) {
        buffer.writeln('• You have $dueCards cards due for review');
      }
      if (battleStats != null && battleStats.currentStreak > 0) {
        buffer.writeln(
            '• Great job! Keep your ${battleStats.currentStreak}-day streak going!');
      }
      if (masteredCards > 0 && totalCards > 0) {
        final masteryPercent =
            (masteredCards / totalCards * 100).toStringAsFixed(0);
        buffer
            .writeln('• You\'ve mastered $masteryPercent% of your flashcards');
      }
      buffer.writeln('');

      return buffer.toString();
    } catch (e) {
      Logger.error('Error exporting study progress report: $e');
      rethrow;
    }
  }

  /// Escape CSV special characters
  String _escapeCsv(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }

  /// Format date as YYYY-MM-DD
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// Format date and time
  String _formatDateTime(DateTime date) {
    return '${_formatDate(date)} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}

/// Extension to help with reduce operations
extension ListReduce on List<int> {
  int reduce(int Function(int, int) combine, int initialValue) {
    if (isEmpty) return initialValue;
    return fold(initialValue, combine);
  }
}
