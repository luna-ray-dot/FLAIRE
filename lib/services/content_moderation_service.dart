import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/logger.dart';

/// Content Moderation Service
///
/// This service provides content filtering and moderation capabilities for:
/// - User-generated text content (messages, posts, comments)
/// - AI-generated responses
/// - Profile information
/// - Study group content
///
/// Uses a combination of:
/// 1. Local pattern matching for obvious violations
/// 2. Firebase Cloud Functions for AI-powered moderation
/// 3. User reporting system
class ContentModerationService {
  factory ContentModerationService() => _instance;
  ContentModerationService._internal();
  static final ContentModerationService _instance =
      ContentModerationService._internal();

  final FirebaseFunctions _functions = FirebaseFunctions.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ============================================================================
  // CONTENT CATEGORIES
  // ============================================================================

  static const String categoryHate = 'hate';
  static const String categoryViolence = 'violence';
  static const String categoryHarassment = 'harassment';
  static const String categorySexual = 'sexual';
  static const String categorySelfHarm = 'self_harm';
  static const String categorySpam = 'spam';
  static const String categoryPii = 'pii';
  static const String categoryProfanity = 'profanity';

  // ============================================================================
  // SEVERITY LEVELS
  // ============================================================================

  static const String severityLow = 'low';
  static const String severityMedium = 'medium';
  static const String severityHigh = 'high';
  static const String severityCritical = 'critical';

  // ============================================================================
  // LOCAL PATTERN MATCHING (First line of defense)
  // ============================================================================

  /// Common profanity patterns (basic list - expand as needed)
  static final List<RegExp> _profanityPatterns = [
    RegExp(r'\b(fuck|shit|damn|ass|bitch|crap|dick|cock|pussy|cunt)\b',
        caseSensitive: false),
    RegExp(r'\b(f+[u\*@]+c+k+|s+h+[i\*@]+t+|b+[i\*@]+t+c+h+)\b',
        caseSensitive: false),
  ];

  /// Hate speech patterns
  static final List<RegExp> _hatePatterns = [
    RegExp(r'\b(nazi|klan|white\s*power|kill\s*all)\b', caseSensitive: false),
    RegExp(r'\b(n[i1]gg[ae3]r?|f[a@]gg?[o0]t)\b', caseSensitive: false),
  ];

  /// Self-harm patterns
  static final List<RegExp> _selfHarmPatterns = [
    RegExp(r'\b(kill\s*myself|suicide|cut\s*myself|want\s*to\s*die)\b',
        caseSensitive: false),
    RegExp(r'\b(end\s*(my|it)\s*all|no\s*point\s*living)\b',
        caseSensitive: false),
  ];

  /// PII patterns (personal information)
  static final List<RegExp> _piiPatterns = [
    // Credit card numbers
    RegExp(r'\b\d{4}[\s-]?\d{4}[\s-]?\d{4}[\s-]?\d{4}\b'),
    // Social Security Numbers
    RegExp(r'\b\d{3}[\s-]?\d{2}[\s-]?\d{4}\b'),
    // Phone numbers (various formats)
    RegExp(r'\b(\+\d{1,3}[\s-]?)?\(?\d{3}\)?[\s-]?\d{3}[\s-]?\d{4}\b'),
    // Email addresses
    RegExp(r'\b[\w.+-]+@[\w-]+\.[\w.-]+\b'),
    // IP addresses
    RegExp(r'\b\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}\b'),
  ];

  /// Spam patterns
  static final List<RegExp> _spamPatterns = [
    RegExp(r'\b(buy\s*now|click\s*here|free\s*money|limited\s*offer)\b',
        caseSensitive: false),
    RegExp(r'\b(earn\s*\$?\d+|make\s*money\s*fast|act\s*now)\b',
        caseSensitive: false),
    RegExp(r'(https?:\/\/[^\s]+){3,}'), // Multiple URLs
    RegExp(r'(.)\1{10,}'), // Repeated characters
  ];

  // ============================================================================
  // MAIN MODERATION API
  // ============================================================================

  /// Moderate content and return result
  ///
  /// [content] - The text content to moderate
  /// [context] - Context about where the content is being used (chat, profile, etc.)
  /// [useAI] - Whether to use AI moderation (more accurate but slower)
  Future<ModerationResult> moderate(
    String content, {
    String context = 'general',
    bool useAI = true,
  }) async {
    // Quick local check first (fast)
    final localResult = _localModerate(content);

    // If local check found critical issues, return immediately
    if (localResult.severity == severityCritical) {
      return localResult;
    }

    // If AI moderation is enabled and user is authenticated, use it
    if (useAI && _auth.currentUser != null) {
      try {
        final aiResult = await _aiModerate(content, context);
        return aiResult;
      } catch (e) {
        Logger.warning('AI moderation failed, using local result: $e');
        return localResult;
      }
    }

    return localResult;
  }

  /// Check if content is safe (quick check)
  Future<bool> isSafe(String content) async {
    final result = await moderate(content, useAI: false);
    return result.isSafe;
  }

  /// Filter unsafe content and return cleaned version
  Future<String> filter(String content) async {
    var filtered = content;

    // Replace profanity with asterisks
    for (final pattern in _profanityPatterns) {
      filtered = filtered.replaceAllMapped(pattern, (match) {
        return '*' * match.group(0)!.length;
      });
    }

    // Redact PII
    for (final pattern in _piiPatterns) {
      filtered = filtered.replaceAllMapped(pattern, (match) {
        return '[REDACTED]';
      });
    }

    return filtered;
  }

  /// Report content for manual review
  Future<void> reportContent({
    required String contentId,
    required String contentType,
    required String reason,
    String? additionalNotes,
  }) async {
    if (_auth.currentUser == null) {
      throw ModerationException('User must be authenticated to report content');
    }

    try {
      final callable = _functions.httpsCallable('reportContent');
      await callable.call({
        'contentId': contentId,
        'contentType': contentType,
        'reason': reason,
        'additionalNotes': additionalNotes,
        'reportedBy': _auth.currentUser!.uid,
      });
    } catch (e) {
      Logger.error('Failed to report content: $e');
      throw ModerationException('Failed to submit report: $e');
    }
  }

  // ============================================================================
  // LOCAL MODERATION (Fast, pattern-based)
  // ============================================================================

  ModerationResult _localModerate(String content) {
    final issues = <ModerationIssue>[];
    String severity = severityLow;

    // Check profanity
    for (final pattern in _profanityPatterns) {
      if (pattern.hasMatch(content)) {
        issues.add(ModerationIssue(
          category: categoryProfanity,
          severity: severityLow,
          description: 'Content contains profanity',
          matchedText: pattern.stringMatch(content),
        ));
        if (_compareSeverity(severity, severityLow) < 0) {
          severity = severityLow;
        }
      }
    }

    // Check hate speech
    for (final pattern in _hatePatterns) {
      if (pattern.hasMatch(content)) {
        issues.add(ModerationIssue(
          category: categoryHate,
          severity: severityCritical,
          description: 'Content contains hate speech',
          matchedText: pattern.stringMatch(content),
        ));
        severity = severityCritical;
      }
    }

    // Check self-harm
    for (final pattern in _selfHarmPatterns) {
      if (pattern.hasMatch(content)) {
        issues.add(ModerationIssue(
          category: categorySelfHarm,
          severity: severityCritical,
          description: 'Content may indicate self-harm ideation',
          matchedText: pattern.stringMatch(content),
        ));
        severity = severityCritical;
      }
    }

    // Check PII
    for (final pattern in _piiPatterns) {
      if (pattern.hasMatch(content)) {
        issues.add(ModerationIssue(
          category: categoryPii,
          severity: severityMedium,
          description: 'Content contains personal information',
          matchedText: '[REDACTED]', // Don't expose the actual PII
        ));
        if (_compareSeverity(severity, severityMedium) < 0) {
          severity = severityMedium;
        }
      }
    }

    // Check spam
    for (final pattern in _spamPatterns) {
      if (pattern.hasMatch(content)) {
        issues.add(ModerationIssue(
          category: categorySpam,
          severity: severityLow,
          description: 'Content appears to be spam',
          matchedText: pattern.stringMatch(content),
        ));
        if (_compareSeverity(severity, severityLow) < 0) {
          severity = severityLow;
        }
      }
    }

    return ModerationResult(
      isSafe: issues.isEmpty || severity == severityLow,
      severity: severity,
      issues: issues,
      source: 'local',
    );
  }

  int _compareSeverity(String a, String b) {
    const order = [severityLow, severityMedium, severityHigh, severityCritical];
    return order.indexOf(a).compareTo(order.indexOf(b));
  }

  // ============================================================================
  // AI MODERATION (Accurate, cloud-based)
  // ============================================================================

  Future<ModerationResult> _aiModerate(String content, String context) async {
    try {
      final callable = _functions.httpsCallable('moderateContent');
      final result = await callable.call<Map<String, dynamic>>({
        'content': content,
        'context': context,
      });

      final data = result.data;
      final issues = (data['issues'] as List<dynamic>?)
              ?.map((i) => ModerationIssue.fromMap(i as Map<String, dynamic>))
              .toList() ??
          [];

      return ModerationResult(
        isSafe: data['isSafe'] as bool? ?? true,
        severity: data['severity'] as String? ?? severityLow,
        issues: issues,
        source: 'ai',
        confidence: data['confidence'] as double?,
      );
    } catch (e) {
      Logger.error('AI moderation error: $e');
      rethrow;
    }
  }

  // ============================================================================
  // CHILD SAFETY
  // ============================================================================

  /// Check if content is appropriate for minors
  Future<bool> isChildSafe(String content) async {
    final result = await moderate(content);

    // Content is child-safe if:
    // 1. No issues found
    // 2. Only low-severity profanity issues
    if (result.issues.isEmpty) return true;

    for (final issue in result.issues) {
      if (issue.category != categoryProfanity ||
          issue.severity != severityLow) {
        return false;
      }
    }

    return true;
  }

  /// Check content for educational context
  Future<ModerationResult> moderateEducationalContent(String content) async {
    // Educational content allows more scientific/medical terms
    // but still filters hate speech, self-harm, etc.
    return moderate(content, context: 'educational', useAI: true);
  }
}

// ============================================================================
// DATA CLASSES
// ============================================================================

/// Result of content moderation
class ModerationResult {
  final bool isSafe;
  final String severity;
  final List<ModerationIssue> issues;
  final String source;
  final double? confidence;

  ModerationResult({
    required this.isSafe,
    required this.severity,
    required this.issues,
    required this.source,
    this.confidence,
  });

  bool get hasCriticalIssues => issues
      .any((i) => i.severity == ContentModerationService.severityCritical);

  @override
  String toString() => 'ModerationResult(isSafe: $isSafe, severity: $severity, '
      'issues: ${issues.length}, source: $source)';
}

/// A specific moderation issue
class ModerationIssue {
  final String category;
  final String severity;
  final String description;
  final String? matchedText;

  ModerationIssue({
    required this.category,
    required this.severity,
    required this.description,
    this.matchedText,
  });

  factory ModerationIssue.fromMap(Map<String, dynamic> map) {
    return ModerationIssue(
      category: map['category'] as String? ?? '',
      severity:
          map['severity'] as String? ?? ContentModerationService.severityLow,
      description: map['description'] as String? ?? '',
      matchedText: map['matchedText'] as String?,
    );
  }

  @override
  String toString() =>
      'ModerationIssue(category: $category, severity: $severity)';
}

/// Exception for moderation errors
class ModerationException implements Exception {
  final String message;
  ModerationException(this.message);

  @override
  String toString() => 'ModerationException: $message';
}
