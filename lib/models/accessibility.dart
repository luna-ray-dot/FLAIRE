import 'package:cloud_firestore/cloud_firestore.dart';

/// Accessibility settings model
class AccessibilitySettings {

  AccessibilitySettings({
    required this.screenReaderEnabled,
    required this.highContrastEnabled,
    required this.dyslexiaSupportEnabled,
    required this.motorImpairmentSupport,
    required this.voiceControlEnabled,
    required this.textToSpeechEnabled,
    required this.largeTextEnabled,
    required this.textScaleFactor,
    required this.colorBlindSupport,
    required this.colorBlindType,
    required this.reducedMotionEnabled,
    required this.keyboardNavigationEnabled,
    required this.focusIndicatorsEnabled,
    required this.soundFeedbackEnabled,
    required this.hapticFeedbackEnabled,
    this.customColorScheme,
    required this.fontSize,
    required this.lineHeight,
    required this.letterSpacing,
    required this.wordSpacing,
    required this.contrastRatio,
    required this.speechRate,
    required this.speechVolume,
    required this.speechPitch,
    required this.voiceCommands,
    required this.customShortcuts,
    required this.lastUpdated,
  });

  factory AccessibilitySettings.defaultSettings() {
    return AccessibilitySettings(
      screenReaderEnabled: false,
      highContrastEnabled: false,
      dyslexiaSupportEnabled: false,
      motorImpairmentSupport: false,
      voiceControlEnabled: false,
      textToSpeechEnabled: false,
      largeTextEnabled: false,
      textScaleFactor: 1.0,
      colorBlindSupport: false,
      colorBlindType: 'none',
      reducedMotionEnabled: false,
      keyboardNavigationEnabled: false,
      focusIndicatorsEnabled: true,
      soundFeedbackEnabled: true,
      hapticFeedbackEnabled: true,
      customColorScheme: null,
      fontSize: 16.0,
      lineHeight: 1.5,
      letterSpacing: 0.0,
      wordSpacing: 0.0,
      contrastRatio: 4.5,
      speechRate: 0.5,
      speechVolume: 1.0,
      speechPitch: 1.0,
      voiceCommands: [],
      customShortcuts: {},
      lastUpdated: DateTime.now(),
    );
  }

  factory AccessibilitySettings.fromMap(Map<String, dynamic> map) {
    return AccessibilitySettings(
      screenReaderEnabled: map['screenReaderEnabled'] ?? false,
      highContrastEnabled: map['highContrastEnabled'] ?? false,
      dyslexiaSupportEnabled: map['dyslexiaSupportEnabled'] ?? false,
      motorImpairmentSupport: map['motorImpairmentSupport'] ?? false,
      voiceControlEnabled: map['voiceControlEnabled'] ?? false,
      textToSpeechEnabled: map['textToSpeechEnabled'] ?? false,
      largeTextEnabled: map['largeTextEnabled'] ?? false,
      textScaleFactor: (map['textScaleFactor'] ?? 1.0).toDouble(),
      colorBlindSupport: map['colorBlindSupport'] ?? false,
      colorBlindType: map['colorBlindType'] ?? 'none',
      reducedMotionEnabled: map['reducedMotionEnabled'] ?? false,
      keyboardNavigationEnabled: map['keyboardNavigationEnabled'] ?? false,
      focusIndicatorsEnabled: map['focusIndicatorsEnabled'] ?? true,
      soundFeedbackEnabled: map['soundFeedbackEnabled'] ?? true,
      hapticFeedbackEnabled: map['hapticFeedbackEnabled'] ?? true,
      customColorScheme: map['customColorScheme'],
      fontSize: (map['fontSize'] ?? 16.0).toDouble(),
      lineHeight: (map['lineHeight'] ?? 1.5).toDouble(),
      letterSpacing: (map['letterSpacing'] ?? 0.0).toDouble(),
      wordSpacing: (map['wordSpacing'] ?? 0.0).toDouble(),
      contrastRatio: (map['contrastRatio'] ?? 4.5).toDouble(),
      speechRate: (map['speechRate'] ?? 0.5).toDouble(),
      speechVolume: (map['speechVolume'] ?? 1.0).toDouble(),
      speechPitch: (map['speechPitch'] ?? 1.0).toDouble(),
      voiceCommands: List<String>.from(map['voiceCommands'] ?? []),
      customShortcuts: Map<String, String>.from(map['customShortcuts'] ?? {}),
      lastUpdated: map['lastUpdated'] != null 
          ? (map['lastUpdated'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final bool screenReaderEnabled;
  final bool highContrastEnabled;
  final bool dyslexiaSupportEnabled;
  final bool motorImpairmentSupport;
  final bool voiceControlEnabled;
  final bool textToSpeechEnabled;
  final bool largeTextEnabled;
  final double textScaleFactor;
  final bool colorBlindSupport;
  final String colorBlindType; // 'none', 'protanopia', 'deuteranopia', 'tritanopia'
  final bool reducedMotionEnabled;
  final bool keyboardNavigationEnabled;
  final bool focusIndicatorsEnabled;
  final bool soundFeedbackEnabled;
  final bool hapticFeedbackEnabled;
  final String? customColorScheme;
  final double fontSize;
  final double lineHeight;
  final double letterSpacing;
  final double wordSpacing;
  final double contrastRatio;
  final double speechRate;
  final double speechVolume;
  final double speechPitch;
  final List<String> voiceCommands;
  final Map<String, String> customShortcuts;
  final DateTime lastUpdated;

  Map<String, dynamic> toMap() {
    return {
      'screenReaderEnabled': screenReaderEnabled,
      'highContrastEnabled': highContrastEnabled,
      'dyslexiaSupportEnabled': dyslexiaSupportEnabled,
      'motorImpairmentSupport': motorImpairmentSupport,
      'voiceControlEnabled': voiceControlEnabled,
      'textToSpeechEnabled': textToSpeechEnabled,
      'largeTextEnabled': largeTextEnabled,
      'textScaleFactor': textScaleFactor,
      'colorBlindSupport': colorBlindSupport,
      'colorBlindType': colorBlindType,
      'reducedMotionEnabled': reducedMotionEnabled,
      'keyboardNavigationEnabled': keyboardNavigationEnabled,
      'focusIndicatorsEnabled': focusIndicatorsEnabled,
      'soundFeedbackEnabled': soundFeedbackEnabled,
      'hapticFeedbackEnabled': hapticFeedbackEnabled,
      'customColorScheme': customColorScheme,
      'fontSize': fontSize,
      'lineHeight': lineHeight,
      'letterSpacing': letterSpacing,
      'wordSpacing': wordSpacing,
      'contrastRatio': contrastRatio,
      'speechRate': speechRate,
      'speechVolume': speechVolume,
      'speechPitch': speechPitch,
      'voiceCommands': voiceCommands,
      'customShortcuts': customShortcuts,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }
}

/// Accessibility recommendation model
class AccessibilityRecommendation {

  AccessibilityRecommendation({
    required this.id,
    required this.title,
    required this.description,
    required this.priority,
    required this.category,
    required this.benefits,
    this.iconUrl,
    this.isImplemented = false,
  });

  factory AccessibilityRecommendation.fromMap(Map<String, dynamic> map) {
    return AccessibilityRecommendation(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      priority: map['priority'] ?? 'medium',
      category: map['category'] ?? 'general',
      benefits: List<String>.from(map['benefits'] ?? []),
      iconUrl: map['iconUrl'],
      isImplemented: map['isImplemented'] ?? false,
    );
  }
  final String id;
  final String title;
  final String description;
  final String priority; // 'high', 'medium', 'low'
  final String category; // 'visual', 'motor', 'cognitive', 'hearing'
  final List<String> benefits;
  final String? iconUrl;
  final bool isImplemented;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'priority': priority,
      'category': category,
      'benefits': benefits,
      'iconUrl': iconUrl,
      'isImplemented': isImplemented,
    };
  }
}

/// Accessibility test result model
class AccessibilityTestResult {

  AccessibilityTestResult({
    required this.results,
    required this.issues,
    required this.overallScore,
    required this.testedAt,
  });

  factory AccessibilityTestResult.fromMap(Map<String, dynamic> map) {
    return AccessibilityTestResult(
      results: Map<String, bool>.from(map['results'] ?? {}),
      issues: List<String>.from(map['issues'] ?? []),
      overallScore: (map['overallScore'] ?? 0.0).toDouble(),
      testedAt: map['testedAt'] != null 
          ? (map['testedAt'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final Map<String, bool> results;
  final List<String> issues;
  final double overallScore;
  final DateTime testedAt;

  Map<String, dynamic> toMap() {
    return {
      'results': results,
      'issues': issues,
      'overallScore': overallScore,
      'testedAt': Timestamp.fromDate(testedAt),
    };
  }
}

/// Accessibility profile model
class AccessibilityProfile {

  AccessibilityProfile({
    required this.userId,
    required this.settings,
    required this.recommendations,
    this.lastTestResult,
    required this.preferredFeatures,
    required this.usageStats,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AccessibilityProfile.fromMap(Map<String, dynamic> map) {
    return AccessibilityProfile(
      userId: map['userId'] ?? '',
      settings: AccessibilitySettings.fromMap(map['settings'] ?? {}),
      recommendations: (map['recommendations'] as List<dynamic>)
          .map((r) => AccessibilityRecommendation.fromMap(r))
          .toList(),
      lastTestResult: map['lastTestResult'] != null 
          ? AccessibilityTestResult.fromMap(map['lastTestResult'])
          : null,
      preferredFeatures: List<String>.from(map['preferredFeatures'] ?? []),
      usageStats: map['usageStats'] ?? {},
      createdAt: map['createdAt'] != null 
          ? (map['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null 
          ? (map['updatedAt'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final String userId;
  final AccessibilitySettings settings;
  final List<AccessibilityRecommendation> recommendations;
  final AccessibilityTestResult? lastTestResult;
  final List<String> preferredFeatures;
  final Map<String, dynamic> usageStats;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'settings': settings.toMap(),
      'recommendations': recommendations.map((r) => r.toMap()).toList(),
      'lastTestResult': lastTestResult?.toMap(),
      'preferredFeatures': preferredFeatures,
      'usageStats': usageStats,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

/// Accessibility usage statistics model
class AccessibilityUsageStats {

  AccessibilityUsageStats({
    required this.userId,
    required this.featureUsage,
    required this.featureEffectiveness,
    required this.mostUsedFeatures,
    required this.leastUsedFeatures,
    required this.lastUsed,
    required this.overallSatisfaction,
    required this.feedback,
    required this.lastUpdated,
  });

  factory AccessibilityUsageStats.fromMap(Map<String, dynamic> map) {
    return AccessibilityUsageStats(
      userId: map['userId'] ?? '',
      featureUsage: Map<String, int>.from(map['featureUsage'] ?? {}),
      featureEffectiveness: Map<String, double>.from(map['featureEffectiveness'] ?? {}),
      mostUsedFeatures: List<String>.from(map['mostUsedFeatures'] ?? []),
      leastUsedFeatures: List<String>.from(map['leastUsedFeatures'] ?? []),
      lastUsed: (map['lastUsed'] as Map<String, dynamic>).map(
        (key, value) => MapEntry(key, (value as Timestamp).toDate()),
      ),
      overallSatisfaction: (map['overallSatisfaction'] ?? 0.0).toDouble(),
      feedback: List<String>.from(map['feedback'] ?? []),
      lastUpdated: map['lastUpdated'] != null 
          ? (map['lastUpdated'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final String userId;
  final Map<String, int> featureUsage; // feature -> usage count
  final Map<String, double> featureEffectiveness; // feature -> effectiveness score
  final List<String> mostUsedFeatures;
  final List<String> leastUsedFeatures;
  final Map<String, DateTime> lastUsed; // feature -> last used timestamp
  final double overallSatisfaction;
  final List<String> feedback;
  final DateTime lastUpdated;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'featureUsage': featureUsage,
      'featureEffectiveness': featureEffectiveness,
      'mostUsedFeatures': mostUsedFeatures,
      'leastUsedFeatures': leastUsedFeatures,
      'lastUsed': lastUsed.map(
        (key, value) => MapEntry(key, Timestamp.fromDate(value)),
      ),
      'overallSatisfaction': overallSatisfaction,
      'feedback': feedback,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }
}

/// Accessibility feedback model
class AccessibilityFeedback {

  AccessibilityFeedback({
    required this.id,
    required this.userId,
    required this.feature,
    required this.feedback,
    required this.rating,
    required this.category,
    required this.isResolved,
    this.response,
    required this.submittedAt,
    this.resolvedAt,
  });

  factory AccessibilityFeedback.fromMap(Map<String, dynamic> map) {
    return AccessibilityFeedback(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      feature: map['feature'] ?? '',
      feedback: map['feedback'] ?? '',
      rating: map['rating'] ?? 0,
      category: map['category'] ?? 'suggestion',
      isResolved: map['isResolved'] ?? false,
      response: map['response'],
      submittedAt: map['submittedAt'] != null 
          ? (map['submittedAt'] as Timestamp).toDate() 
          : DateTime.now(),
      resolvedAt: map['resolvedAt'] != null 
          ? (map['resolvedAt'] as Timestamp).toDate() 
          : null,
    );
  }
  final String id;
  final String userId;
  final String feature;
  final String feedback;
  final int rating; // 1-5
  final String category; // 'bug', 'suggestion', 'compliment', 'complaint'
  final bool isResolved;
  final String? response;
  final DateTime submittedAt;
  final DateTime? resolvedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'feature': feature,
      'feedback': feedback,
      'rating': rating,
      'category': category,
      'isResolved': isResolved,
      'response': response,
      'submittedAt': Timestamp.fromDate(submittedAt),
      'resolvedAt': resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
    };
  }
}

/// Accessibility compliance model
class AccessibilityCompliance {

  AccessibilityCompliance({
    required this.id,
    required this.standard,
    required this.version,
    required this.level,
    required this.complianceChecks,
    required this.complianceScore,
    required this.violations,
    required this.recommendations,
    required this.lastChecked,
    required this.nextCheck,
  });

  factory AccessibilityCompliance.fromMap(Map<String, dynamic> map) {
    return AccessibilityCompliance(
      id: map['id'] ?? '',
      standard: map['standard'] ?? '',
      version: map['version'] ?? '',
      level: map['level'] ?? 'AA',
      complianceChecks: Map<String, bool>.from(map['complianceChecks'] ?? {}),
      complianceScore: (map['complianceScore'] ?? 0.0).toDouble(),
      violations: List<String>.from(map['violations'] ?? []),
      recommendations: List<String>.from(map['recommendations'] ?? []),
      lastChecked: map['lastChecked'] != null 
          ? (map['lastChecked'] as Timestamp).toDate() 
          : DateTime.now(),
      nextCheck: map['nextCheck'] != null 
          ? (map['nextCheck'] as Timestamp).toDate() 
          : DateTime.now().add(const Duration(days: 30)),
    );
  }
  final String id;
  final String standard; // 'WCAG', 'ADA', 'Section508', 'EN301549'
  final String version;
  final String level; // 'A', 'AA', 'AAA'
  final Map<String, bool> complianceChecks;
  final double complianceScore;
  final List<String> violations;
  final List<String> recommendations;
  final DateTime lastChecked;
  final DateTime nextCheck;

  Map<String, dynamic> toMap() {
    return {
      'standard': standard,
      'version': version,
      'level': level,
      'complianceChecks': complianceChecks,
      'complianceScore': complianceScore,
      'violations': violations,
      'recommendations': recommendations,
      'lastChecked': Timestamp.fromDate(lastChecked),
      'nextCheck': Timestamp.fromDate(nextCheck),
    };
  }
}
