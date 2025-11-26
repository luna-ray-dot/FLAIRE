import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

/// Diagram Quality Service
/// Phase 2 - Enhancement #6
///
/// Automatically validates diagram quality in the background.
/// No UI screens - works silently to ensure high-quality diagrams.
///
/// Features:
/// - Automatic quality scoring after generation
/// - Heuristic-based validation (prompt relevance, visual quality indicators)
/// - Background quality monitoring
/// - Quality trends tracking
/// - Low-quality diagram flagging
class DiagramQualityService {
  static final DiagramQualityService _instance =
      DiagramQualityService._internal();
  factory DiagramQualityService() => _instance;
  DiagramQualityService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Quality score thresholds
  static const double _minAcceptableScore = 0.6;
  static const double _goodQualityScore = 0.75;
  static const double _excellentQualityScore = 0.9;

  // Quality metrics cache (in-memory for performance)
  final Map<String, QualityScore> _qualityCache = {};

  /// Initialize the service
  Future<void> initialize() async {
    Logger.info('DiagramQualityService: Initializing');
    await _loadRecentQualityData();
  }

  /// Validate diagram quality automatically after generation
  /// Returns quality score (0.0 - 1.0) and validation details
  /// This runs in background - no UI required
  Future<QualityScore> validateDiagramQuality({
    required String prompt,
    required String base64Data,
    required String subject,
    required String topic,
    String? diagramType,
    Map<String, dynamic>? metadata,
  }) async {
    Logger.info('Validating quality for: $topic');

    final startTime = DateTime.now();

    // Multi-factor quality scoring
    double score = 0.0;
    final factors = <String, double>{};

    // Factor 1: Data size validation (larger = potentially more detailed)
    final sizeScore = _scoreBySizeHeuristic(base64Data);
    factors['size'] = sizeScore;
    score += sizeScore * 0.15; // 15% weight

    // Factor 2: Prompt complexity match
    final complexityScore = _scorePromptComplexity(prompt, diagramType);
    factors['complexity'] = complexityScore;
    score += complexityScore * 0.20; // 20% weight

    // Factor 3: Subject-topic relevance
    final relevanceScore = _scoreRelevance(prompt, subject, topic);
    factors['relevance'] = relevanceScore;
    score += relevanceScore * 0.25; // 25% weight

    // Factor 4: Historical quality (if available)
    final historicalScore = await _getHistoricalQuality(subject, topic);
    factors['historical'] = historicalScore;
    score += historicalScore * 0.15; // 15% weight

    // Factor 5: User feedback influence (if available)
    final feedbackScore = await _getFeedbackQuality(prompt);
    factors['feedback'] = feedbackScore;
    score += feedbackScore * 0.25; // 25% weight

    final validationTime = DateTime.now().difference(startTime).inMilliseconds;

    final qualityScore = QualityScore(
      score: score,
      level: _getQualityLevel(score),
      factors: factors,
      prompt: prompt,
      subject: subject,
      topic: topic,
      diagramType: diagramType,
      timestamp: DateTime.now(),
      validationTimeMs: validationTime,
    );

    // Cache the score
    _qualityCache[_getCacheKey(prompt, subject, topic)] = qualityScore;

    // Save to Firestore in background (fire and forget)
    _saveQualityScore(qualityScore);

    // Log low-quality diagrams for monitoring
    if (score < _minAcceptableScore) {
      Logger.warning(
          'Low quality diagram detected: $topic (score: ${score.toStringAsFixed(2)})');
    }

    Logger.info(
        'Quality validation complete: ${score.toStringAsFixed(2)} (${qualityScore.level.name})');

    return qualityScore;
  }

  /// Get quality score for a diagram (from cache or Firestore)
  Future<QualityScore?> getQualityScore({
    required String prompt,
    required String subject,
    required String topic,
  }) async {
    final cacheKey = _getCacheKey(prompt, subject, topic);

    // Check cache first
    if (_qualityCache.containsKey(cacheKey)) {
      return _qualityCache[cacheKey];
    }

    // Query Firestore
    try {
      final snapshot = await _firestore
          .collection('diagram_quality')
          .where('prompt', isEqualTo: prompt)
          .where('subject', isEqualTo: subject)
          .where('topic', isEqualTo: topic)
          .orderBy('timestamp', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        final data = snapshot.docs.first.data();
        final score = QualityScore.fromMap(data);
        _qualityCache[cacheKey] = score;
        return score;
      }
    } catch (e) {
      Logger.error('Failed to get quality score: $e');
    }

    return null;
  }

  /// Get quality statistics for a subject (background analytics)
  Future<QualityStatistics> getSubjectQualityStats(String subject) async {
    try {
      final snapshot = await _firestore
          .collection('diagram_quality')
          .where('subject', isEqualTo: subject)
          .orderBy('timestamp', descending: true)
          .limit(100)
          .get();

      final scores = snapshot.docs
          .map((doc) => (doc.data()['score'] as num).toDouble())
          .toList();

      if (scores.isEmpty) {
        return QualityStatistics.empty();
      }

      final avgScore = scores.reduce((a, b) => a + b) / scores.length;
      final lowQualityCount =
          scores.where((s) => s < _minAcceptableScore).length;
      final goodQualityCount =
          scores.where((s) => s >= _goodQualityScore).length;

      return QualityStatistics(
        totalDiagrams: scores.length,
        averageScore: avgScore,
        lowQualityCount: lowQualityCount,
        goodQualityCount: goodQualityCount,
        excellentQualityCount:
            scores.where((s) => s >= _excellentQualityScore).length,
      );
    } catch (e) {
      Logger.error('Failed to get quality stats: $e');
      return QualityStatistics.empty();
    }
  }

  /// Get quality trend over time (for background monitoring)
  Future<List<QualityTrendPoint>> getQualityTrend({
    String? subject,
    int daysBack = 7,
  }) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: daysBack));

      var query = _firestore
          .collection('diagram_quality')
          .where('timestamp', isGreaterThan: Timestamp.fromDate(cutoffDate))
          .orderBy('timestamp');

      if (subject != null) {
        query = query.where('subject', isEqualTo: subject);
      }

      final snapshot = await query.get();

      final trendData = <DateTime, List<double>>{};

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final timestamp = (data['timestamp'] as Timestamp).toDate();
        final score = (data['score'] as num).toDouble();

        final dateKey =
            DateTime(timestamp.year, timestamp.month, timestamp.day);
        trendData.putIfAbsent(dateKey, () => []).add(score);
      }

      return trendData.entries.map((entry) {
        final avgScore =
            entry.value.reduce((a, b) => a + b) / entry.value.length;
        return QualityTrendPoint(
          date: entry.key,
          averageScore: avgScore,
          count: entry.value.length,
        );
      }).toList()
        ..sort((a, b) => a.date.compareTo(b.date));
    } catch (e) {
      Logger.error('Failed to get quality trend: $e');
      return [];
    }
  }

  /// Check if a diagram needs regeneration (background quality check)
  Future<bool> needsRegeneration({
    required String prompt,
    required String subject,
    required String topic,
  }) async {
    final score = await getQualityScore(
      prompt: prompt,
      subject: subject,
      topic: topic,
    );

    if (score == null) return false;

    // Suggest regeneration if:
    // 1. Quality is below minimum threshold
    // 2. User feedback is consistently negative
    return score.score < _minAcceptableScore ||
        (score.factors['feedback'] ?? 1.0) < 0.3;
  }

  // ========== Private Helper Methods ==========

  double _scoreBySizeHeuristic(String base64Data) {
    // Rough heuristic: larger images = more detailed
    // Base64 length as proxy for image complexity
    final length = base64Data.length;

    if (length < 5000) return 0.3; // Very small
    if (length < 20000) return 0.5; // Small
    if (length < 50000) return 0.7; // Medium
    if (length < 100000) return 0.9; // Large
    return 1.0; // Very large
  }

  double _scorePromptComplexity(String prompt, String? diagramType) {
    // Score based on prompt detail and diagram type appropriateness
    final words = prompt.split(' ').length;

    double score = 0.5; // Base score

    // More detailed prompts = better
    if (words > 10) score += 0.2;
    if (words > 20) score += 0.1;
    if (words > 30) score += 0.1;

    // Diagram type specified = more focused
    if (diagramType != null && diagramType.isNotEmpty) {
      score += 0.1;
    }

    return score.clamp(0.0, 1.0);
  }

  double _scoreRelevance(String prompt, String subject, String topic) {
    // Check if prompt mentions subject/topic keywords
    final promptLower = prompt.toLowerCase();
    final subjectLower = subject.toLowerCase();
    final topicLower = topic.toLowerCase();

    double score = 0.5; // Base relevance

    // Subject mentioned
    if (promptLower.contains(subjectLower)) {
      score += 0.2;
    }

    // Topic mentioned
    if (promptLower.contains(topicLower)) {
      score += 0.2;
    }

    // Topic words in prompt
    final topicWords = topicLower.split(' ');
    final matchedWords = topicWords
        .where((word) => word.length > 3 && promptLower.contains(word))
        .length;

    score += (matchedWords / topicWords.length) * 0.1;

    return score.clamp(0.0, 1.0);
  }

  Future<double> _getHistoricalQuality(String subject, String topic) async {
    try {
      final stats = await getSubjectQualityStats(subject);
      return stats.averageScore;
    } catch (e) {
      return 0.7; // Default neutral score
    }
  }

  Future<double> _getFeedbackQuality(String prompt) async {
    try {
      final snapshot = await _firestore
          .collection('diagram_feedback')
          .where('prompt', isEqualTo: prompt)
          .get();

      if (snapshot.docs.isEmpty) {
        return 0.7; // Neutral if no feedback
      }

      final positiveCount = snapshot.docs
          .where((doc) => doc.data()['rating'] == 'positive')
          .length;
      final totalCount = snapshot.docs.length;

      return positiveCount / totalCount;
    } catch (e) {
      return 0.7; // Default neutral score
    }
  }

  QualityLevel _getQualityLevel(double score) {
    if (score >= _excellentQualityScore) return QualityLevel.excellent;
    if (score >= _goodQualityScore) return QualityLevel.good;
    if (score >= _minAcceptableScore) return QualityLevel.acceptable;
    return QualityLevel.poor;
  }

  String _getCacheKey(String prompt, String subject, String topic) {
    return '$subject:$topic:${prompt.hashCode}';
  }

  Future<void> _saveQualityScore(QualityScore score) async {
    try {
      await _firestore.collection('diagram_quality').add(score.toMap());
      Logger.info('Quality score saved to Firestore');
    } catch (e) {
      Logger.error('Failed to save quality score: $e');
    }
  }

  Future<void> _loadRecentQualityData() async {
    try {
      final snapshot = await _firestore
          .collection('diagram_quality')
          .orderBy('timestamp', descending: true)
          .limit(50)
          .get();

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final score = QualityScore.fromMap(data);
        final cacheKey = _getCacheKey(
          score.prompt,
          score.subject,
          score.topic,
        );
        _qualityCache[cacheKey] = score;
      }

      Logger.info('Loaded ${_qualityCache.length} recent quality scores');
    } catch (e) {
      Logger.error('Failed to load quality data: $e');
    }
  }

  /// Dispose resources
  void dispose() {
    _qualityCache.clear();
  }
}

/// Quality score result
class QualityScore {
  final double score; // 0.0 - 1.0
  final QualityLevel level;
  final Map<String, double> factors;
  final String prompt;
  final String subject;
  final String topic;
  final String? diagramType;
  final DateTime timestamp;
  final int validationTimeMs;

  const QualityScore({
    required this.score,
    required this.level,
    required this.factors,
    required this.prompt,
    required this.subject,
    required this.topic,
    this.diagramType,
    required this.timestamp,
    required this.validationTimeMs,
  });

  Map<String, dynamic> toMap() {
    return {
      'score': score,
      'level': level.name,
      'factors': factors,
      'prompt': prompt,
      'subject': subject,
      'topic': topic,
      'diagramType': diagramType,
      'timestamp': Timestamp.fromDate(timestamp),
      'validationTimeMs': validationTimeMs,
    };
  }

  factory QualityScore.fromMap(Map<String, dynamic> map) {
    return QualityScore(
      score: (map['score'] as num).toDouble(),
      level: QualityLevel.values.firstWhere(
        (e) => e.name == map['level'],
        orElse: () => QualityLevel.acceptable,
      ),
      factors: Map<String, double>.from(map['factors'] ?? {}),
      prompt: map['prompt'] ?? '',
      subject: map['subject'] ?? '',
      topic: map['topic'] ?? '',
      diagramType: map['diagramType'],
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      validationTimeMs: map['validationTimeMs'] ?? 0,
    );
  }

  bool get isPoor => level == QualityLevel.poor;
  bool get isAcceptable => level == QualityLevel.acceptable;
  bool get isGood => level == QualityLevel.good;
  bool get isExcellent => level == QualityLevel.excellent;
}

/// Quality level enum
enum QualityLevel {
  poor, // Score < 0.6
  acceptable, // Score 0.6 - 0.74
  good, // Score 0.75 - 0.89
  excellent, // Score >= 0.9
}

/// Quality statistics for analytics
class QualityStatistics {
  final int totalDiagrams;
  final double averageScore;
  final int lowQualityCount;
  final int goodQualityCount;
  final int excellentQualityCount;

  const QualityStatistics({
    required this.totalDiagrams,
    required this.averageScore,
    required this.lowQualityCount,
    required this.goodQualityCount,
    required this.excellentQualityCount,
  });

  factory QualityStatistics.empty() {
    return const QualityStatistics(
      totalDiagrams: 0,
      averageScore: 0.0,
      lowQualityCount: 0,
      goodQualityCount: 0,
      excellentQualityCount: 0,
    );
  }

  double get lowQualityPercentage =>
      totalDiagrams > 0 ? (lowQualityCount / totalDiagrams * 100) : 0;

  double get goodQualityPercentage =>
      totalDiagrams > 0 ? (goodQualityCount / totalDiagrams * 100) : 0;

  double get excellentQualityPercentage =>
      totalDiagrams > 0 ? (excellentQualityCount / totalDiagrams * 100) : 0;
}

/// Quality trend data point
class QualityTrendPoint {
  final DateTime date;
  final double averageScore;
  final int count;

  const QualityTrendPoint({
    required this.date,
    required this.averageScore,
    required this.count,
  });
}
