import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/logger.dart';
import '../../models/advanced_study_tools.dart';

/// Enterprise-grade plagiarism detection service
class PlagiarismService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Comprehensive plagiarism check using multiple algorithms
  Future<PlagiarismCheckResult> checkPlagiarism({
    required String text,
    required String userId,
    List<ResearchSource>? customSources,
  }) async {
    try {
      final results = <PlagiarismMatch>[];
      double overallSimilarity = 0.0;

      // 1. Check against user's research sources
      final userSources = customSources ?? await _getUserSources(userId);

      for (final source in userSources) {
        final sourceDesc = source.description ?? '';
        if (sourceDesc.isEmpty) continue;

        final similarity = _calculateTextSimilarity(text, sourceDesc);

        if (similarity > 0.15) {
          // 15% threshold
          // Find exact matching text positions
          final matchPositions = _findTextMatches(text, sourceDesc);

          for (final position in matchPositions) {
            results.add(PlagiarismMatch(
              source: source.title,
              url: source.url,
              similarity: similarity,
              startIndex: position['start'] as int,
              endIndex: position['end'] as int,
              matchedText: position['text'] as String,
            ));
          }
        }
      }

      // 2. Check against common academic sources (stored in Firestore)
      final academicMatches = await _checkAcademicSources(text);
      results.addAll(academicMatches);

      // 3. Calculate overall similarity
      if (results.isNotEmpty) {
        overallSimilarity =
            results.map((r) => r.similarity).reduce((a, b) => a > b ? a : b);
      }

      // 4. Generate suggestions
      final suggestions = _generateRecommendations(overallSimilarity, results);

      return PlagiarismCheckResult(
        id: 'plagiarism_${DateTime.now().millisecondsSinceEpoch}',
        text: text.substring(0, min(500, text.length)), // Store first 500 chars
        plagiarismPercentage: overallSimilarity * 100,
        isPlagiarized: overallSimilarity >= 0.30, // 30% threshold
        matches: results,
        suggestions: suggestions,
        checkedAt: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error checking plagiarism: $e');
      rethrow;
    }
  }

  /// Find exact text matches with positions
  List<Map<String, dynamic>> _findTextMatches(String text1, String text2) {
    final matches = <Map<String, dynamic>>[];
    final words1 = _tokenize(text1);
    final words2 = _tokenize(text2);

    // Find matching phrases of at least 5 words
    for (int len = 10; len >= 5; len--) {
      for (int i = 0; i <= words1.length - len; i++) {
        final phrase = words1.sublist(i, i + len).join(' ');

        for (int j = 0; j <= words2.length - len; j++) {
          final checkPhrase = words2.sublist(j, j + len).join(' ');

          if (phrase.toLowerCase() == checkPhrase.toLowerCase()) {
            // Calculate actual character positions
            final beforeText = words1.sublist(0, i).join(' ');
            final startIndex = beforeText.length + (beforeText.isEmpty ? 0 : 1);
            final endIndex = startIndex + phrase.length;

            matches.add({
              'start': startIndex,
              'end': endIndex,
              'text': phrase,
            });
          }
        }
      }
    }

    return matches.take(10).toList();
  }

  /// Advanced text similarity using multiple algorithms
  double _calculateTextSimilarity(String text1, String text2) {
    // Combine multiple similarity metrics for accuracy
    final jaroWinklerScore = _jaroWinklerSimilarity(text1, text2);
    final cosineSimilarity = _cosineSimilarity(text1, text2);
    final nGramSimilarity = _nGramSimilarity(text1, text2, 3);

    // Weighted average of different metrics
    return (jaroWinklerScore * 0.3) +
        (cosineSimilarity * 0.4) +
        (nGramSimilarity * 0.3);
  }

  /// Jaro-Winkler similarity for string comparison
  double _jaroWinklerSimilarity(String s1, String s2) {
    if (s1 == s2) return 1.0;
    if (s1.isEmpty || s2.isEmpty) return 0.0;

    final maxDist = (max(s1.length, s2.length) / 2).floor() - 1;
    final s1Matches = List<bool>.filled(s1.length, false);
    final s2Matches = List<bool>.filled(s2.length, false);

    int matches = 0;
    for (int i = 0; i < s1.length; i++) {
      final start = max(0, i - maxDist);
      final end = min(i + maxDist + 1, s2.length);

      for (int j = start; j < end; j++) {
        if (s2Matches[j] || s1[i] != s2[j]) continue;
        s1Matches[i] = true;
        s2Matches[j] = true;
        matches++;
        break;
      }
    }

    if (matches == 0) return 0.0;

    double transpositions = 0;
    int k = 0;
    for (int i = 0; i < s1.length; i++) {
      if (!s1Matches[i]) continue;
      while (!s2Matches[k]) {
        k++;
      }
      if (s1[i] != s2[k]) transpositions++;
      k++;
    }

    final jaro = (matches / s1.length +
            matches / s2.length +
            (matches - transpositions / 2) / matches) /
        3;

    // Winkler modification
    int prefixLength = 0;
    for (int i = 0; i < min(min(s1.length, s2.length), 4); i++) {
      if (s1[i] == s2[i]) {
        prefixLength++;
      } else {
        break;
      }
    }

    return jaro + (prefixLength * 0.1 * (1 - jaro));
  }

  /// Cosine similarity using TF-IDF vectors
  double _cosineSimilarity(String text1, String text2) {
    final words1 = _tokenize(text1);
    final words2 = _tokenize(text2);

    final allWords = {...words1, ...words2}.toList();
    final vector1 = _createTFIDFVector(words1, allWords);
    final vector2 = _createTFIDFVector(words2, allWords);

    double dotProduct = 0.0;
    double magnitude1 = 0.0;
    double magnitude2 = 0.0;

    for (int i = 0; i < vector1.length; i++) {
      dotProduct += vector1[i] * vector2[i];
      magnitude1 += vector1[i] * vector1[i];
      magnitude2 += vector2[i] * vector2[i];
    }

    magnitude1 = sqrt(magnitude1);
    magnitude2 = sqrt(magnitude2);

    if (magnitude1 == 0 || magnitude2 == 0) return 0.0;
    return dotProduct / (magnitude1 * magnitude2);
  }

  /// N-gram similarity
  double _nGramSimilarity(String text1, String text2, int n) {
    final ngrams1 = _generateNGrams(text1, n);
    final ngrams2 = _generateNGrams(text2, n);

    if (ngrams1.isEmpty || ngrams2.isEmpty) return 0.0;

    final intersection = ngrams1.intersection(ngrams2).length;
    final union = ngrams1.union(ngrams2).length;

    return intersection / union;
  }

  List<String> _tokenize(String text) {
    return text
        .toLowerCase()
        .split(RegExp(r'\W+'))
        .where((word) => word.isNotEmpty && word.length > 2)
        .toList();
  }

  List<double> _createTFIDFVector(List<String> words, List<String> vocabulary) {
    final wordFrequency = <String, int>{};
    for (final word in words) {
      wordFrequency[word] = (wordFrequency[word] ?? 0) + 1;
    }

    return vocabulary.map((word) {
      final tf = wordFrequency[word]?.toDouble() ?? 0.0;
      return tf / words.length;
    }).toList();
  }

  Set<String> _generateNGrams(String text, int n) {
    final words = _tokenize(text);
    final ngrams = <String>{};

    for (int i = 0; i <= words.length - n; i++) {
      final ngram = words.sublist(i, i + n).join(' ');
      ngrams.add(ngram);
    }

    return ngrams;
  }

  /// Find matching phrases between two texts
  List<String> _findMatchingPhrases(String text1, String text2,
      {int minLength = 5}) {
    final words1 = _tokenize(text1);
    final words2 = _tokenize(text2);
    final matches = <String>[];

    for (int len = minLength; len >= 3; len--) {
      for (int i = 0; i <= words1.length - len; i++) {
        final phrase = words1.sublist(i, i + len).join(' ');

        for (int j = 0; j <= words2.length - len; j++) {
          final checkPhrase = words2.sublist(j, j + len).join(' ');

          if (phrase.toLowerCase() == checkPhrase.toLowerCase()) {
            if (!matches.any((m) => m.contains(phrase))) {
              matches.add(phrase);
            }
          }
        }
      }
    }

    return matches.take(10).toList(); // Return top 10 matches
  }

  Future<List<ResearchSource>> _getUserSources(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('research_sources')
          .where('userId', isEqualTo: userId)
          .get();

      return snapshot.docs
          .map((doc) => ResearchSource.fromJson(doc.data()))
          .toList();
    } catch (e) {
      Logger.error('Error getting user sources: $e');
      return [];
    }
  }

  Future<List<PlagiarismMatch>> _checkAcademicSources(String text) async {
    try {
      // Check against common academic knowledge base
      final snapshot =
          await _firestore.collection('academic_sources').limit(50).get();

      final matches = <PlagiarismMatch>[];

      for (final doc in snapshot.docs) {
        final sourceText = doc.data()['content'] as String? ?? '';
        final title = doc.data()['title'] as String? ?? 'Academic Source';
        final url = doc.data()['url'] as String? ?? '';

        final similarity = _calculateTextSimilarity(text, sourceText);

        if (similarity > 0.15) {
          final phrases = _findMatchingPhrases(text, sourceText);

          // Convert phrases to match positions
          for (final phrase in phrases) {
            final startIndex = text.toLowerCase().indexOf(phrase.toLowerCase());
            if (startIndex >= 0) {
              matches.add(PlagiarismMatch(
                source: title,
                url: url,
                similarity: similarity,
                startIndex: startIndex,
                endIndex: startIndex + phrase.length,
                matchedText: phrase,
              ));
            }
          }
        }
      }

      return matches;
    } catch (e) {
      Logger.error('Error checking academic sources: $e');
      return [];
    }
  }

  List<String> _generateRecommendations(
      double similarity, List<PlagiarismMatch> matches) {
    final recommendations = <String>[];

    if (similarity >= 0.50) {
      recommendations
          .add('⚠️ High similarity detected! Significant rewriting required.');
      recommendations
          .add('Review all matched phrases and rephrase in your own words.');
      recommendations.add('Add proper citations for any referenced material.');
      recommendations.add('Consider using quotation marks for direct quotes.');
    } else if (similarity >= 0.30) {
      recommendations
          .add('⚠️ Moderate similarity detected. Some revisions recommended.');
      recommendations
          .add('Review matched sections and ensure proper paraphrasing.');
      recommendations.add('Add citations where appropriate.');
    } else if (similarity >= 0.15) {
      recommendations.add('✓ Low similarity - looks good!');
      recommendations.add('Ensure all sources are properly cited.');
    } else {
      recommendations.add('✓ No significant matches found.');
      recommendations.add('Your text appears to be original.');
    }

    if (matches.length > 5) {
      recommendations.add('Multiple sources matched - review each carefully.');
    }

    return recommendations;
  }

  /// Store plagiarism check result in Firestore
  Future<void> storePlagiarismResult(
    PlagiarismCheckResult result,
    String userId,
  ) async {
    try {
      await _firestore.collection('plagiarism_checks').doc(result.id).set({
        ...result.toJson(),
        'userId': userId,
      });
    } catch (e) {
      Logger.error('Error storing plagiarism result: $e');
    }
  }

  /// Get plagiarism check history
  Future<List<PlagiarismCheckResult>> getPlagiarismHistory(
      String userId) async {
    try {
      final snapshot = await _firestore
          .collection('plagiarism_checks')
          .where('userId', isEqualTo: userId)
          .orderBy('checkedAt', descending: true)
          .limit(20)
          .get();

      return snapshot.docs
          .map((doc) => PlagiarismCheckResult.fromJson(doc.data()))
          .toList();
    } catch (e) {
      Logger.error('Error getting plagiarism history: $e');
      return [];
    }
  }
}
