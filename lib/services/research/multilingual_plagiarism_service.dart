import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/logger.dart';
import 'dart:math';

/// Multi-language plagiarism detection service
class MultilingualPlagiarismService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Supported languages with their stop words
  static final Map<String, Set<String>> _stopWords = {
    'en': {
      'the',
      'be',
      'to',
      'of',
      'and',
      'a',
      'in',
      'that',
      'have',
      'i',
      'it',
      'for',
      'not',
      'on',
      'with',
      'he',
      'as',
      'you',
      'do',
      'at',
      'this',
      'but',
      'his',
      'by',
      'from',
      'they',
      'we',
      'say',
      'her',
      'she'
    },
    'es': {
      'el',
      'la',
      'de',
      'que',
      'y',
      'a',
      'en',
      'un',
      'ser',
      'se',
      'no',
      'haber',
      'por',
      'con',
      'su',
      'para',
      'como',
      'estar',
      'tener',
      'le',
      'lo',
      'todo',
      'pero',
      'más',
      'hacer',
      'o',
      'poder',
      'decir',
      'este',
      'ir'
    },
    'fr': {
      'le',
      'de',
      'un',
      'être',
      'et',
      'à',
      'il',
      'avoir',
      'ne',
      'je',
      'son',
      'que',
      'se',
      'qui',
      'ce',
      'dans',
      'en',
      'du',
      'elle',
      'au',
      'pour',
      'pas',
      'vous',
      'par',
      'sur',
      'faire',
      'plus',
      'dire',
      'me'
    },
    'de': {
      'der',
      'die',
      'und',
      'in',
      'den',
      'von',
      'zu',
      'das',
      'mit',
      'sich',
      'des',
      'auf',
      'für',
      'ist',
      'im',
      'dem',
      'nicht',
      'ein',
      'eine',
      'als',
      'auch',
      'es',
      'an',
      'werden',
      'aus',
      'er',
      'hat',
      'dass',
      'sie',
      'nach'
    },
    'zh': {
      '的',
      '一',
      '是',
      '在',
      '不',
      '了',
      '有',
      '和',
      '人',
      '这',
      '中',
      '大',
      '为',
      '上',
      '个',
      '国',
      '我',
      '以',
      '要',
      '他',
      '时',
      '来',
      '用',
      '们',
      '生',
      '到',
      '作',
      '地',
      '于',
      '出'
    },
    'ar': {
      'في',
      'من',
      'أن',
      'على',
      'هذا',
      'إلى',
      'أو',
      'ذلك',
      'كان',
      'قد',
      'مع',
      'عن',
      'هو',
      'بعد',
      'كما',
      'أنه',
      'حتى',
      'عند',
      'غير',
      'بين',
      'كل',
      'لم',
      'قبل',
      'هي',
      'أما',
      'إذا',
      'كانت',
      'لكن',
      'دون',
      'حيث'
    },
    'pt': {
      'o',
      'a',
      'de',
      'que',
      'e',
      'do',
      'da',
      'em',
      'um',
      'para',
      'é',
      'com',
      'não',
      'uma',
      'os',
      'no',
      'se',
      'na',
      'por',
      'mais',
      'as',
      'dos',
      'como',
      'mas',
      'foi',
      'ao',
      'ele',
      'das',
      'tem',
      'à'
    },
    'ru': {
      'в',
      'и',
      'не',
      'на',
      'я',
      'быть',
      'он',
      'с',
      'как',
      'а',
      'то',
      'весь',
      'она',
      'так',
      'его',
      'но',
      'да',
      'ты',
      'к',
      'у',
      'же',
      'вы',
      'за',
      'бы',
      'по',
      'только',
      'ее',
      'мне',
      'было',
      'вот'
    }
  };

  /// Detect language of text using character frequency analysis
  String detectLanguage(String text) {
    if (text.trim().isEmpty) return 'en';

    final scores = <String, double>{};

    for (final entry in _stopWords.entries) {
      final language = entry.key;
      final stopWords = entry.value;

      // Tokenize based on language
      final tokens = _tokenizeForLanguage(text.toLowerCase(), language);

      // Calculate stop word frequency
      int stopWordCount = 0;
      for (final token in tokens) {
        if (stopWords.contains(token)) {
          stopWordCount++;
        }
      }

      scores[language] = tokens.isEmpty ? 0.0 : stopWordCount / tokens.length;
    }

    // Return language with highest score
    String detectedLang = 'en';
    double maxScore = 0.0;

    scores.forEach((lang, score) {
      if (score > maxScore) {
        maxScore = score;
        detectedLang = lang;
      }
    });

    Logger.info(
        'Detected language: $detectedLang (confidence: ${(maxScore * 100).toStringAsFixed(1)}%)');
    return detectedLang;
  }

  /// Tokenize text based on language
  List<String> _tokenizeForLanguage(String text, String language) {
    // For CJK languages (Chinese, Japanese, Korean), use character-based tokenization
    if (language == 'zh' || language == 'ja' || language == 'ko') {
      return text.split('').where((c) => c.trim().isNotEmpty).toList();
    }

    // For Arabic, handle RTL and special characters
    if (language == 'ar') {
      return text
          .replaceAll(RegExp(r'[^\u0600-\u06FF\s]'), ' ')
          .split(RegExp(r'\s+'))
          .where((token) => token.isNotEmpty)
          .toList();
    }

    // For most languages, use word-based tokenization
    return text
        .replaceAll(RegExp(r'[^\w\s]', unicode: true), ' ')
        .split(RegExp(r'\s+'))
        .where((token) => token.isNotEmpty)
        .toList();
  }

  /// Multi-language plagiarism check
  Future<PlagiarismReport> checkPlagiarismMultilingual({
    required String text,
    required String userId,
    String? sourceLanguage,
    double threshold = 0.3,
  }) async {
    try {
      // Auto-detect language if not provided
      final language = sourceLanguage ?? detectLanguage(text);

      Logger.info('Checking plagiarism for text in language: $language');

      // Get existing texts for comparison
      final snapshot = await _firestore
          .collection('plagiarism_checks')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(100)
          .get();

      final matches = <TextMatch>[];
      double maxSimilarity = 0.0;

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final existingText = data['originalText'] as String? ?? '';
        final existingLanguage = data['language'] as String? ?? 'en';

        if (existingText.isEmpty || existingLanguage != language) continue;

        // Calculate similarity using language-specific algorithm
        final similarity = _calculateMultilingualSimilarity(
          text,
          existingText,
          language,
        );

        if (similarity > threshold) {
          // Find specific matching segments
          final segments = _findMatchingSegments(
            text,
            existingText,
            language,
            threshold,
          );

          matches.add(TextMatch(
            sourceId: doc.id,
            sourceName: 'Previous Document ${doc.id.substring(0, 8)}',
            matchPercentage: similarity * 100,
            matchedSegments: segments,
          ));

          maxSimilarity = max(maxSimilarity, similarity);
        }
      }

      // Determine risk level
      String riskLevel;
      if (maxSimilarity >= 0.8) {
        riskLevel = 'High';
      } else if (maxSimilarity >= 0.5) {
        riskLevel = 'Medium';
      } else if (maxSimilarity >= 0.3) {
        riskLevel = 'Low';
      } else {
        riskLevel = 'None';
      }

      final report = PlagiarismReport(
        id: 'plg_ml_${DateTime.now().millisecondsSinceEpoch}',
        originalText: text,
        overallSimilarity: maxSimilarity * 100,
        matches: matches,
        riskLevel: riskLevel,
        checkedAt: DateTime.now(),
      );

      // Save report to Firestore
      await _firestore.collection('plagiarism_checks').add({
        'userId': userId,
        'originalText': text,
        'language': language,
        'overallSimilarity': report.overallSimilarity,
        'matchCount': matches.length,
        'riskLevel': riskLevel,
        'createdAt': FieldValue.serverTimestamp(),
      });

      Logger.info(
          'Multilingual plagiarism check completed: ${matches.length} matches found');
      return report;
    } catch (e) {
      Logger.error('Error in multilingual plagiarism check: $e');
      rethrow;
    }
  }

  /// Calculate similarity between texts in specific language
  double _calculateMultilingualSimilarity(
    String text1,
    String text2,
    String language,
  ) {
    // Tokenize both texts
    final tokens1 = _tokenizeForLanguage(text1.toLowerCase(), language);
    final tokens2 = _tokenizeForLanguage(text2.toLowerCase(), language);

    // Remove stop words
    final stopWords = _stopWords[language] ?? _stopWords['en']!;
    final filtered1 = tokens1.where((t) => !stopWords.contains(t)).toList();
    final filtered2 = tokens2.where((t) => !stopWords.contains(t)).toList();

    if (filtered1.isEmpty || filtered2.isEmpty) return 0.0;

    // Use multiple algorithms and average
    final jaroWinkler = _jaroWinklerSimilarity(
      filtered1.join(' '),
      filtered2.join(' '),
    );

    final cosine = _cosineSimilarity(filtered1, filtered2);
    final nGram = _nGramSimilarity(filtered1, filtered2, 3);

    // Weighted average (cosine and n-gram are more reliable for longer texts)
    return (jaroWinkler * 0.2 + cosine * 0.4 + nGram * 0.4);
  }

  /// Find matching text segments
  List<String> _findMatchingSegments(
    String text1,
    String text2,
    String language,
    double threshold,
  ) {
    final segments = <String>[];
    final tokens1 = _tokenizeForLanguage(text1.toLowerCase(), language);
    final tokens2 = _tokenizeForLanguage(text2.toLowerCase(), language);

    // Use sliding window to find matching segments
    final windowSize = min(10, min(tokens1.length, tokens2.length));

    for (int i = 0; i <= tokens1.length - windowSize; i++) {
      final window1 = tokens1.sublist(i, i + windowSize);

      for (int j = 0; j <= tokens2.length - windowSize; j++) {
        final window2 = tokens2.sublist(j, j + windowSize);

        final similarity = _listSimilarity(window1, window2);

        if (similarity >= threshold) {
          final segment = window1.join(' ');
          if (!segments.contains(segment)) {
            segments.add(segment);
          }
        }
      }
    }

    return segments.take(5).toList(); // Limit to top 5 matches
  }

  /// Calculate similarity between two token lists
  double _listSimilarity(List<String> list1, List<String> list2) {
    if (list1.isEmpty || list2.isEmpty) return 0.0;

    int matches = 0;
    final set2 = Set.from(list2);

    for (final token in list1) {
      if (set2.contains(token)) {
        matches++;
      }
    }

    return matches / max(list1.length, list2.length);
  }

  /// Jaro-Winkler similarity algorithm
  double _jaroWinklerSimilarity(String s1, String s2) {
    if (s1 == s2) return 1.0;
    if (s1.isEmpty || s2.isEmpty) return 0.0;

    final maxDist = (max(s1.length, s2.length) / 2).floor() - 1;
    if (maxDist < 1) return s1 == s2 ? 1.0 : 0.0;

    final s1Matches = List<bool>.filled(s1.length, false);
    final s2Matches = List<bool>.filled(s2.length, false);
    int matches = 0;
    int transpositions = 0;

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

    // Jaro-Winkler bonus
    int prefixLength = 0;
    for (int i = 0; i < min(s1.length, s2.length); i++) {
      if (s1[i] == s2[i]) {
        prefixLength++;
      } else {
        break;
      }
    }
    prefixLength = min(4, prefixLength);

    return jaro + (prefixLength * 0.1 * (1 - jaro));
  }

  /// Cosine similarity with TF-IDF weighting
  double _cosineSimilarity(List<String> tokens1, List<String> tokens2) {
    if (tokens1.isEmpty || tokens2.isEmpty) return 0.0;

    final freq1 = <String, int>{};
    final freq2 = <String, int>{};

    for (final token in tokens1) {
      freq1[token] = (freq1[token] ?? 0) + 1;
    }
    for (final token in tokens2) {
      freq2[token] = (freq2[token] ?? 0) + 1;
    }

    final allTokens = {...freq1.keys, ...freq2.keys};
    double dotProduct = 0.0;
    double magnitude1 = 0.0;
    double magnitude2 = 0.0;

    for (final token in allTokens) {
      final v1 = freq1[token] ?? 0;
      final v2 = freq2[token] ?? 0;

      dotProduct += v1 * v2;
      magnitude1 += v1 * v1;
      magnitude2 += v2 * v2;
    }

    if (magnitude1 == 0 || magnitude2 == 0) return 0.0;
    return dotProduct / (sqrt(magnitude1) * sqrt(magnitude2));
  }

  /// N-gram similarity
  double _nGramSimilarity(List<String> tokens1, List<String> tokens2, int n) {
    final ngrams1 = _generateNGrams(tokens1, n);
    final ngrams2 = _generateNGrams(tokens2, n);

    if (ngrams1.isEmpty || ngrams2.isEmpty) return 0.0;

    final set1 = Set<String>.from(ngrams1);
    final set2 = Set<String>.from(ngrams2);

    final intersection = set1.intersection(set2).length;
    final union = set1.union(set2).length;

    return union > 0 ? intersection / union : 0.0;
  }

  /// Generate n-grams from token list
  List<String> _generateNGrams(List<String> tokens, int n) {
    if (tokens.length < n) return [];

    final ngrams = <String>[];
    for (int i = 0; i <= tokens.length - n; i++) {
      ngrams.add(tokens.sublist(i, i + n).join(' '));
    }
    return ngrams;
  }

  /// Get language statistics
  Map<String, String> getLanguageInfo(String languageCode) {
    final languageNames = {
      'en': 'English',
      'es': 'Spanish',
      'fr': 'French',
      'de': 'German',
      'zh': 'Chinese',
      'ar': 'Arabic',
      'pt': 'Portuguese',
      'ru': 'Russian',
    };

    return {
      'code': languageCode,
      'name': languageNames[languageCode] ?? 'Unknown',
      'stopWords': (_stopWords[languageCode]?.length ?? 0).toString(),
      'supported': _stopWords.containsKey(languageCode).toString(),
    };
  }

  /// Get all supported languages
  List<String> getSupportedLanguages() {
    return _stopWords.keys.toList();
  }
}

/// Multilingual plagiarism report model
class PlagiarismReport {
  final String id;
  final String originalText;
  final double overallSimilarity;
  final List<TextMatch> matches;
  final String riskLevel;
  final DateTime checkedAt;

  PlagiarismReport({
    required this.id,
    required this.originalText,
    required this.overallSimilarity,
    required this.matches,
    required this.riskLevel,
    required this.checkedAt,
  });
}

/// Text match model
class TextMatch {
  final String sourceId;
  final String sourceName;
  final double matchPercentage;
  final List<String> matchedSegments;

  TextMatch({
    required this.sourceId,
    required this.sourceName,
    required this.matchPercentage,
    required this.matchedSegments,
  });
}
