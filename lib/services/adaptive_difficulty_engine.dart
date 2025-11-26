import 'dart:async';
import 'package:flutter/foundation.dart';
import 'learning_profile_service.dart';

/// Adaptive difficulty engine for automatic complexity adjustment
///
/// Uses learning profiles to determine optimal diagram complexity
/// Generates multi-variant diagrams (beginner, intermediate, advanced)
/// Automatically selects appropriate variant for each user
///
/// Philosophy: Zero user input, fully automatic, background only
class AdaptiveDifficultyEngine {
  final LearningProfileService _profileService;

  // Cache for complexity recommendations
  final Map<String, DiagramComplexity> _complexityCache = {};

  AdaptiveDifficultyEngine({
    required LearningProfileService profileService,
  }) : _profileService = profileService;

  /// Get optimal complexity for user
  ///
  /// Analyzes learning profile and returns appropriate complexity level
  /// Caches result for performance (cleared on profile updates)
  Future<DiagramComplexity> getOptimalComplexity({
    required String userId,
    required String subject,
    required String topic,
  }) async {
    try {
      // Check cache first
      final cacheKey = '$userId|$subject|$topic';
      if (_complexityCache.containsKey(cacheKey)) {
        return _complexityCache[cacheKey]!;
      }

      // Get learning profile
      final profile = await _profileService.getProfile(userId);

      // Get subject-specific proficiency
      final proficiency = profile.subjectProficiency[subject] ?? 0.5;

      // Check if topic is struggled
      final isStruggled = profile.struggledTopics.contains(topic);

      // Calculate optimal complexity
      final complexity = _calculateComplexity(
        proficiency: proficiency,
        isStruggled: isStruggled,
        overallLevel: profile.comprehensionLevel,
      );

      // Cache the result
      _complexityCache[cacheKey] = complexity;

      debugPrint(
          '✅ Optimal complexity: ${complexity.level} (proficiency: ${(proficiency * 100).toInt()}%)');

      return complexity;
    } catch (e) {
      debugPrint('❌ Error getting optimal complexity: $e');

      // Return intermediate as fallback
      return DiagramComplexity.intermediate;
    }
  }

  /// Calculate complexity based on proficiency and struggle indicators
  DiagramComplexity _calculateComplexity({
    required double proficiency,
    required bool isStruggled,
    required double overallLevel,
  }) {
    // If topic is struggled, drop down one level
    if (isStruggled) {
      if (proficiency < 0.5) {
        return DiagramComplexity.beginner;
      } else if (proficiency < 0.8) {
        return DiagramComplexity.intermediate;
      } else {
        return DiagramComplexity
            .intermediate; // Even advanced users get intermediate for struggled topics
      }
    }

    // Normal progression based on proficiency
    if (proficiency < 0.3) {
      return DiagramComplexity.beginner;
    } else if (proficiency < 0.7) {
      return DiagramComplexity.intermediate;
    } else {
      return DiagramComplexity.advanced;
    }
  }

  /// Generate complexity variants for a diagram
  ///
  /// Creates three versions (beginner, intermediate, advanced)
  /// Each variant has appropriate:
  /// - Detail level
  /// - Annotation density
  /// - Color complexity
  /// - Label verbosity
  List<ComplexityVariant> generateVariants({
    required String basePrompt,
    required String subject,
    required String topic,
  }) {
    return [
      // Beginner variant - Simple, clear, heavily annotated
      ComplexityVariant(
        complexity: DiagramComplexity.beginner,
        prompt: _buildBeginnerPrompt(basePrompt, subject, topic),
        style: 'simple',
        annotationDensity: 'high',
        colorScheme: 'colorful',
        labelVerbosity: 'detailed',
      ),

      // Intermediate variant - Balanced detail
      ComplexityVariant(
        complexity: DiagramComplexity.intermediate,
        prompt: _buildIntermediatePrompt(basePrompt, subject, topic),
        style: 'moderate',
        annotationDensity: 'standard',
        colorScheme: 'standard',
        labelVerbosity: 'standard',
      ),

      // Advanced variant - Detailed, professional
      ComplexityVariant(
        complexity: DiagramComplexity.advanced,
        prompt: _buildAdvancedPrompt(basePrompt, subject, topic),
        style: 'detailed',
        annotationDensity: 'minimal',
        colorScheme: 'professional',
        labelVerbosity: 'concise',
      ),
    ];
  }

  /// Build beginner-level prompt
  String _buildBeginnerPrompt(String base, String subject, String topic) {
    return '$base. '
        'Make this diagram VERY SIMPLE and clear for beginners. '
        'Use large, clear labels. '
        'Include helpful annotations. '
        'Use bright, distinct colors. '
        'Focus on the most important concepts only. '
        'Educational, easy to understand.';
  }

  /// Build intermediate-level prompt
  String _buildIntermediatePrompt(String base, String subject, String topic) {
    return '$base. '
        'Create a balanced diagram for intermediate learners. '
        'Include key details without overwhelming. '
        'Use clear labels and moderate annotations. '
        'Standard color scheme. '
        'Cover main concepts and relationships.';
  }

  /// Build advanced-level prompt
  String _buildAdvancedPrompt(String base, String subject, String topic) {
    return '$base. '
        'Create a detailed, comprehensive diagram for advanced learners. '
        'Include fine details and complex relationships. '
        'Use concise, professional labels. '
        'Minimal annotations (assume knowledge). '
        'Professional color scheme. '
        'Show nuanced connections and advanced concepts.';
  }

  /// Select appropriate variant for user
  ///
  /// Returns the variant matching user's optimal complexity
  Future<ComplexityVariant> selectVariant({
    required String userId,
    required String subject,
    required String topic,
    required List<ComplexityVariant> variants,
  }) async {
    final optimalComplexity = await getOptimalComplexity(
      userId: userId,
      subject: subject,
      topic: topic,
    );

    // Find matching variant
    final variant = variants.firstWhere(
      (v) => v.complexity == optimalComplexity,
      orElse: () => variants[1], // Default to intermediate
    );

    debugPrint('✅ Selected variant: ${variant.complexity.level}');

    return variant;
  }

  /// Get complexity parameters for diagram generation
  ///
  /// Returns parameters optimized for user's level
  Future<Map<String, String>> getComplexityParameters({
    required String userId,
    required String subject,
    required String topic,
  }) async {
    final complexity = await getOptimalComplexity(
      userId: userId,
      subject: subject,
      topic: topic,
    );

    return {
      'complexity': complexity.level,
      'style': complexity.style,
      'annotationDensity': complexity.annotationDensity,
      'colorScheme': complexity.colorScheme,
      'detailLevel': complexity.detailLevel,
    };
  }

  /// Provide progressive disclosure levels
  ///
  /// Returns multiple detail levels for same diagram
  /// User can "zoom in" to see more detail as needed
  List<DetailLevel> getProgressiveDisclosureLevels({
    required DiagramComplexity baseComplexity,
  }) {
    return [
      DetailLevel(
        name: 'Overview',
        description: 'High-level concepts only',
        detailFactor: 0.3,
      ),
      DetailLevel(
        name: 'Standard',
        description: 'Key details and relationships',
        detailFactor: 0.6,
      ),
      DetailLevel(
        name: 'Detailed',
        description: 'All information and nuances',
        detailFactor: 1.0,
      ),
    ];
  }

  /// Check if user should level up
  ///
  /// Returns true if user is ready for increased complexity
  /// Triggers automatic difficulty adjustment
  Future<bool> shouldLevelUp({
    required String userId,
    required String subject,
  }) async {
    try {
      final profile = await _profileService.getProfile(userId);
      final proficiency = profile.subjectProficiency[subject] ?? 0.5;

      // Check if proficiency is at upper boundary
      final currentComplexity = await getOptimalComplexity(
        userId: userId,
        subject: subject,
        topic: 'general', // Generic check
      );

      if (currentComplexity == DiagramComplexity.beginner &&
          proficiency > 0.4) {
        return true; // Ready for intermediate
      }

      if (currentComplexity == DiagramComplexity.intermediate &&
          proficiency > 0.75) {
        return true; // Ready for advanced
      }

      return false;
    } catch (e) {
      debugPrint('❌ Error checking level up: $e');
      return false;
    }
  }

  /// Get recommended next complexity
  ///
  /// Used for gradual progression
  DiagramComplexity getNextComplexity(DiagramComplexity current) {
    switch (current) {
      case DiagramComplexity.beginner:
        return DiagramComplexity.intermediate;
      case DiagramComplexity.intermediate:
        return DiagramComplexity.advanced;
      case DiagramComplexity.advanced:
        return DiagramComplexity.advanced; // Stay at max
    }
  }

  /// Clear complexity cache (call when profile updates)
  void clearCache() {
    _complexityCache.clear();
  }

  /// Clear cache for specific user
  void clearUserCache(String userId) {
    _complexityCache.removeWhere((key, value) => key.startsWith('$userId|'));
  }
}

/// Diagram complexity levels
enum DiagramComplexity {
  beginner,
  intermediate,
  advanced;

  String get level {
    switch (this) {
      case DiagramComplexity.beginner:
        return 'beginner';
      case DiagramComplexity.intermediate:
        return 'intermediate';
      case DiagramComplexity.advanced:
        return 'advanced';
    }
  }

  String get style {
    switch (this) {
      case DiagramComplexity.beginner:
        return 'simple';
      case DiagramComplexity.intermediate:
        return 'moderate';
      case DiagramComplexity.advanced:
        return 'detailed';
    }
  }

  String get annotationDensity {
    switch (this) {
      case DiagramComplexity.beginner:
        return 'high';
      case DiagramComplexity.intermediate:
        return 'standard';
      case DiagramComplexity.advanced:
        return 'minimal';
    }
  }

  String get colorScheme {
    switch (this) {
      case DiagramComplexity.beginner:
        return 'colorful';
      case DiagramComplexity.intermediate:
        return 'standard';
      case DiagramComplexity.advanced:
        return 'professional';
    }
  }

  String get detailLevel {
    switch (this) {
      case DiagramComplexity.beginner:
        return 'basic';
      case DiagramComplexity.intermediate:
        return 'standard';
      case DiagramComplexity.advanced:
        return 'comprehensive';
    }
  }
}

/// Complexity variant for multi-variant generation
class ComplexityVariant {
  final DiagramComplexity complexity;
  final String prompt;
  final String style;
  final String annotationDensity;
  final String colorScheme;
  final String labelVerbosity;

  ComplexityVariant({
    required this.complexity,
    required this.prompt,
    required this.style,
    required this.annotationDensity,
    required this.colorScheme,
    required this.labelVerbosity,
  });

  Map<String, dynamic> toJson() => {
        'complexity': complexity.level,
        'prompt': prompt,
        'style': style,
        'annotationDensity': annotationDensity,
        'colorScheme': colorScheme,
        'labelVerbosity': labelVerbosity,
      };
}

/// Detail level for progressive disclosure
class DetailLevel {
  final String name;
  final String description;
  final double detailFactor; // 0.0 - 1.0

  DetailLevel({
    required this.name,
    required this.description,
    required this.detailFactor,
  });
}
