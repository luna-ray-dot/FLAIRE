import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/logger.dart';
import 'dart:math';

/// Code plagiarism detection service for programming assignments
class CodePlagiarismService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Supported programming languages
  static const supportedLanguages = [
    'dart',
    'java',
    'python',
    'javascript',
    'typescript',
    'cpp',
    'c',
    'csharp',
    'go',
    'rust',
    'php',
    'ruby',
    'swift',
    'kotlin',
  ];

  /// Language-specific comment patterns
  static final Map<String, List<RegExp>> _commentPatterns = {
    'dart': [
      RegExp(r'//.*$', multiLine: true), // Single-line
      RegExp(r'/\*[\s\S]*?\*/', multiLine: true), // Multi-line
    ],
    'java': [
      RegExp(r'//.*$', multiLine: true),
      RegExp(r'/\*[\s\S]*?\*/', multiLine: true),
    ],
    'python': [
      RegExp(r'#.*$', multiLine: true),
      RegExp(r'"""[\s\S]*?"""', multiLine: true),
      RegExp(r"'''[\s\S]*?'''", multiLine: true),
    ],
    'javascript': [
      RegExp(r'//.*$', multiLine: true),
      RegExp(r'/\*[\s\S]*?\*/', multiLine: true),
    ],
    'c': [
      RegExp(r'//.*$', multiLine: true),
      RegExp(r'/\*[\s\S]*?\*/', multiLine: true),
    ],
  };

  /// Common keywords to ignore (language-agnostic)
  static const _commonKeywords = {
    'if',
    'else',
    'for',
    'while',
    'do',
    'switch',
    'case',
    'break',
    'continue',
    'return',
    'function',
    'class',
    'public',
    'private',
    'protected',
    'static',
    'final',
    'const',
    'var',
    'let',
    'new',
    'this',
    'super',
    'void',
    'int',
    'double',
    'string',
    'bool',
    'true',
    'false',
    'null',
    'undefined',
    'import',
    'export',
    'from',
  };

  /// Check code plagiarism
  Future<CodePlagiarismReport> checkCodePlagiarism({
    required String code,
    required String language,
    required String userId,
    double threshold = 0.4,
  }) async {
    try {
      if (!supportedLanguages.contains(language.toLowerCase())) {
        throw ArgumentError(
            'Unsupported language: $language. Supported: $supportedLanguages');
      }

      Logger.info('Checking code plagiarism for language: $language');

      // Normalize code
      final normalizedCode = _normalizeCode(code, language);

      // Get existing code submissions
      final snapshot = await _firestore
          .collection('code_plagiarism_checks')
          .where('userId', isEqualTo: userId)
          .where('language', isEqualTo: language)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();

      final matches = <CodeMatch>[];
      double maxSimilarity = 0.0;

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final existingCode = data['originalCode'] as String? ?? '';

        if (existingCode.isEmpty) continue;

        final normalizedExisting = _normalizeCode(existingCode, language);

        // Calculate structural similarity
        final similarity = _calculateCodeSimilarity(
          normalizedCode,
          normalizedExisting,
          language,
        );

        if (similarity > threshold) {
          final segments = _findMatchingCodeSegments(
            normalizedCode,
            normalizedExisting,
          );

          matches.add(CodeMatch(
            sourceId: doc.id,
            sourceName: 'Previous Submission ${doc.id.substring(0, 8)}',
            similarityScore: similarity * 100,
            matchedSegments: segments,
            structuralSimilarity: similarity * 100,
          ));

          maxSimilarity = max(maxSimilarity, similarity);
        }
      }

      // Determine severity
      String severity;
      if (maxSimilarity >= 0.9) {
        severity = 'Critical';
      } else if (maxSimilarity >= 0.7) {
        severity = 'High';
      } else if (maxSimilarity >= 0.5) {
        severity = 'Medium';
      } else if (maxSimilarity >= 0.4) {
        severity = 'Low';
      } else {
        severity = 'None';
      }

      final report = CodePlagiarismReport(
        id: 'code_plg_${DateTime.now().millisecondsSinceEpoch}',
        originalCode: code,
        language: language,
        overallSimilarity: maxSimilarity * 100,
        matches: matches,
        severity: severity,
        checkedAt: DateTime.now(),
      );

      // Save to Firestore
      await _firestore.collection('code_plagiarism_checks').add({
        'userId': userId,
        'originalCode': code,
        'normalizedCode': normalizedCode,
        'language': language,
        'overallSimilarity': report.overallSimilarity,
        'matchCount': matches.length,
        'severity': severity,
        'createdAt': FieldValue.serverTimestamp(),
      });

      Logger.info(
          'Code plagiarism check completed: ${matches.length} matches, severity: $severity');
      return report;
    } catch (e) {
      Logger.error('Error in code plagiarism check: $e');
      rethrow;
    }
  }

  /// Normalize code by removing comments, whitespace, and standardizing naming
  String _normalizeCode(String code, String language) {
    String normalized = code;

    // Remove comments
    final patterns =
        _commentPatterns[language.toLowerCase()] ?? _commentPatterns['java']!;

    for (final pattern in patterns) {
      normalized = normalized.replaceAll(pattern, '');
    }

    // Remove excess whitespace
    normalized = normalized.replaceAll(RegExp(r'\s+'), ' ').trim();

    // Remove string literals (replace with placeholder)
    normalized = normalized.replaceAll(RegExp(r'"[^"]*"'), '""');
    normalized = normalized.replaceAll(RegExp(r"'[^']*'"), "''");

    // Normalize variable names to generic placeholders
    normalized = _normalizeIdentifiers(normalized);

    return normalized;
  }

  /// Normalize variable/function names to detect structural plagiarism
  String _normalizeIdentifiers(String code) {
    // Extract identifiers (variable/function names)
    final identifierPattern = RegExp(r'\b[a-zA-Z_][a-zA-Z0-9_]*\b');
    final identifiers = identifierPattern.allMatches(code);

    final replacements = <String, String>{};
    int counter = 1;

    String normalized = code;

    for (final match in identifiers) {
      final identifier = match.group(0)!;

      // Skip keywords
      if (_commonKeywords.contains(identifier.toLowerCase())) {
        continue;
      }

      // Create generic replacement if not seen before
      if (!replacements.containsKey(identifier)) {
        replacements[identifier] = 'var$counter';
        counter++;
      }
    }

    // Apply replacements (longest first to avoid partial matches)
    final sortedKeys = replacements.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));

    for (final key in sortedKeys) {
      normalized = normalized.replaceAll(
        RegExp(r'\b' + RegExp.escape(key) + r'\b'),
        replacements[key]!,
      );
    }

    return normalized;
  }

  /// Calculate code similarity using multiple techniques
  double _calculateCodeSimilarity(
    String code1,
    String code2,
    String language,
  ) {
    // 1. Token-based similarity
    final tokens1 = _tokenizeCode(code1);
    final tokens2 = _tokenizeCode(code2);
    final tokenSimilarity = _tokenSimilarity(tokens1, tokens2);

    // 2. Structure-based similarity (AST-like)
    final structure1 = _extractStructure(code1);
    final structure2 = _extractStructure(code2);
    final structureSimilarity = _structureSimilarity(structure1, structure2);

    // 3. Sequence alignment
    final sequenceSimilarity = _sequenceAlignment(tokens1, tokens2);

    // Weighted average
    return (tokenSimilarity * 0.3 +
        structureSimilarity * 0.4 +
        sequenceSimilarity * 0.3);
  }

  /// Tokenize code into meaningful tokens
  List<String> _tokenizeCode(String code) {
    // Split on non-alphanumeric characters but keep structure
    return code
        .split(RegExp(r'[^a-zA-Z0-9_]+'))
        .where((token) => token.isNotEmpty && !_commonKeywords.contains(token))
        .toList();
  }

  /// Extract code structure (simplified AST)
  List<String> _extractStructure(String code) {
    final structure = <String>[];

    // Detect control flow
    if (code.contains(RegExp(r'\bif\s*\('))) structure.add('IF');
    if (code.contains(RegExp(r'\bfor\s*\('))) structure.add('FOR');
    if (code.contains(RegExp(r'\bwhile\s*\('))) structure.add('WHILE');
    if (code.contains(RegExp(r'\bswitch\s*\('))) structure.add('SWITCH');

    // Detect function definitions
    final funcPattern = RegExp(r'\b(?:function|def|func|fn)\s+[a-zA-Z_]');
    structure.addAll(List.filled(
      funcPattern.allMatches(code).length,
      'FUNCTION_DEF',
    ));

    // Detect class definitions
    final classPattern = RegExp(r'\bclass\s+[a-zA-Z_]');
    structure.addAll(List.filled(
      classPattern.allMatches(code).length,
      'CLASS_DEF',
    ));

    // Detect loops
    final loopCount = RegExp(r'\b(for|while)\s*\(').allMatches(code).length;
    structure.addAll(List.filled(loopCount, 'LOOP'));

    // Detect conditionals
    final ifCount = RegExp(r'\bif\s*\(').allMatches(code).length;
    structure.addAll(List.filled(ifCount, 'CONDITIONAL'));

    return structure;
  }

  /// Calculate token similarity
  double _tokenSimilarity(List<String> tokens1, List<String> tokens2) {
    if (tokens1.isEmpty || tokens2.isEmpty) return 0.0;

    final set1 = Set<String>.from(tokens1);
    final set2 = Set<String>.from(tokens2);

    final intersection = set1.intersection(set2).length;
    final union = set1.union(set2).length;

    return union > 0 ? intersection / union : 0.0;
  }

  /// Calculate structural similarity
  double _structureSimilarity(List<String> struct1, List<String> struct2) {
    if (struct1.isEmpty || struct2.isEmpty) return 0.0;

    final freq1 = <String, int>{};
    final freq2 = <String, int>{};

    for (final s in struct1) {
      freq1[s] = (freq1[s] ?? 0) + 1;
    }
    for (final s in struct2) {
      freq2[s] = (freq2[s] ?? 0) + 1;
    }

    final allStructures = {...freq1.keys, ...freq2.keys};
    double similarity = 0.0;

    for (final structure in allStructures) {
      final count1 = freq1[structure] ?? 0;
      final count2 = freq2[structure] ?? 0;
      similarity += min(count1, count2) / max(count1, count2);
    }

    return similarity / allStructures.length;
  }

  /// Sequence alignment similarity (simplified Needleman-Wunsch)
  double _sequenceAlignment(List<String> seq1, List<String> seq2) {
    if (seq1.isEmpty || seq2.isEmpty) return 0.0;

    final m = seq1.length;
    final n = seq2.length;

    // Create DP table
    final dp = List.generate(m + 1, (_) => List.filled(n + 1, 0.0));

    // Fill DP table
    for (int i = 1; i <= m; i++) {
      for (int j = 1; j <= n; j++) {
        final match = seq1[i - 1] == seq2[j - 1] ? 1.0 : 0.0;
        dp[i][j] = max(
          max(dp[i - 1][j], dp[i][j - 1]),
          dp[i - 1][j - 1] + match,
        );
      }
    }

    return dp[m][n] / max(m, n);
  }

  /// Find matching code segments
  List<String> _findMatchingCodeSegments(String code1, String code2) {
    final segments = <String>[];
    final lines1 = code1.split('\n').where((l) => l.trim().isNotEmpty).toList();
    final lines2 = code2.split('\n').where((l) => l.trim().isNotEmpty).toList();

    final windowSize = min(5, min(lines1.length, lines2.length));

    for (int i = 0; i <= lines1.length - windowSize; i++) {
      final window1 = lines1.sublist(i, i + windowSize);

      for (int j = 0; j <= lines2.length - windowSize; j++) {
        final window2 = lines2.sublist(j, j + windowSize);

        // Check if windows are similar
        int matchCount = 0;
        for (int k = 0; k < windowSize; k++) {
          if (window1[k].trim() == window2[k].trim()) {
            matchCount++;
          }
        }

        if (matchCount >= windowSize * 0.6) {
          final segment = window1.join('\n');
          if (!segments.contains(segment)) {
            segments.add(segment);
          }
        }
      }
    }

    return segments.take(5).toList();
  }

  /// Analyze code complexity
  Map<String, dynamic> analyzeCodeComplexity(String code, String language) {
    final normalized = _normalizeCode(code, language);
    final tokens = _tokenizeCode(normalized);
    final structure = _extractStructure(normalized);

    final lines = code.split('\n').where((l) => l.trim().isNotEmpty).length;
    final complexity = structure.length * 2 + tokens.length;

    return {
      'lines': lines,
      'tokens': tokens.length,
      'controlStructures': structure.length,
      'complexity': complexity,
      'complexityLevel': complexity < 50
          ? 'Low'
          : complexity < 200
              ? 'Medium'
              : 'High',
    };
  }
}

/// Code plagiarism report model
class CodePlagiarismReport {
  final String id;
  final String originalCode;
  final String language;
  final double overallSimilarity;
  final List<CodeMatch> matches;
  final String severity;
  final DateTime checkedAt;

  CodePlagiarismReport({
    required this.id,
    required this.originalCode,
    required this.language,
    required this.overallSimilarity,
    required this.matches,
    required this.severity,
    required this.checkedAt,
  });
}

/// Code match model
class CodeMatch {
  final String sourceId;
  final String sourceName;
  final double similarityScore;
  final List<String> matchedSegments;
  final double structuralSimilarity;

  CodeMatch({
    required this.sourceId,
    required this.sourceName,
    required this.similarityScore,
    required this.matchedSegments,
    required this.structuralSimilarity,
  });
}
