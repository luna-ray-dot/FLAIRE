/// Advanced Diagram Type Specification Service
/// Phase 2 - Enhancement #4
///
/// Provides intelligent diagram type detection, type-specific prompt generation,
/// and age-appropriate styling for 15 different diagram types.
///
/// Features:
/// - 15 comprehensive diagram types
/// - Automatic type detection from content
/// - Type-specific prompt templates
/// - Age-appropriate styling
/// - Subject-specific optimizations
/// - Accessibility considerations
class DiagramTypeService {
  static final DiagramTypeService _instance = DiagramTypeService._internal();
  factory DiagramTypeService() => _instance;
  DiagramTypeService._internal();

  /// Comprehensive diagram types supported by FLAIRE
  static const Map<String, DiagramTypeDefinition> diagramTypes = {
    'flowchart': DiagramTypeDefinition(
      name: 'Flowchart',
      description: 'Sequential process with decision points',
      keywords: [
        'process',
        'steps',
        'workflow',
        'algorithm',
        'procedure',
        'decision'
      ],
      subjects: ['Computer Science', 'Business', 'Engineering', 'Mathematics'],
      icon: '🔄',
      complexity: 'medium',
      promptTemplate:
          'Create a clear flowchart showing {content}. Include decision diamonds, process boxes, and clear flow arrows.',
    ),
    'concept_map': DiagramTypeDefinition(
      name: 'Concept Map',
      description: 'Interconnected concepts with relationships',
      keywords: ['concepts', 'relationships', 'connections', 'ideas', 'links'],
      subjects: ['All Subjects'],
      icon: '🕸️',
      complexity: 'high',
      promptTemplate:
          'Create a concept map illustrating {content}. Show main concepts as nodes and relationships as labeled connecting lines.',
    ),
    'timeline': DiagramTypeDefinition(
      name: 'Timeline',
      description: 'Chronological sequence of events',
      keywords: [
        'history',
        'chronology',
        'events',
        'dates',
        'sequence',
        'period',
        'era'
      ],
      subjects: ['History', 'Literature', 'Science', 'Social Studies'],
      icon: '📅',
      complexity: 'low',
      promptTemplate:
          'Create a timeline for {content}. Show events in chronological order with dates and brief descriptions.',
    ),
    'mind_map': DiagramTypeDefinition(
      name: 'Mind Map',
      description: 'Central idea with radiating branches',
      keywords: ['brainstorm', 'ideas', 'branches', 'central', 'radial'],
      subjects: ['All Subjects'],
      icon: '🧠',
      complexity: 'medium',
      promptTemplate:
          'Create a mind map with {content} as the central topic. Add main branches and sub-branches with related ideas.',
    ),
    'hierarchy': DiagramTypeDefinition(
      name: 'Hierarchy',
      description: 'Organizational structure or classification',
      keywords: [
        'organization',
        'structure',
        'levels',
        'classification',
        'taxonomy',
        'org chart'
      ],
      subjects: ['Biology', 'Business', 'Social Studies', 'Computer Science'],
      icon: '🏢',
      complexity: 'medium',
      promptTemplate:
          'Create a hierarchical diagram showing {content}. Display clear parent-child relationships and organizational levels.',
    ),
    'venn_diagram': DiagramTypeDefinition(
      name: 'Venn Diagram',
      description: 'Overlapping sets showing relationships',
      keywords: [
        'comparison',
        'overlap',
        'sets',
        'common',
        'difference',
        'similarity'
      ],
      subjects: ['Mathematics', 'Science', 'Language Arts', 'Social Studies'],
      icon: '⭕',
      complexity: 'low',
      promptTemplate:
          'Create a Venn diagram comparing {content}. Show overlapping areas for commonalities and distinct areas for differences.',
    ),
    'cycle': DiagramTypeDefinition(
      name: 'Cycle Diagram',
      description: 'Circular process that repeats',
      keywords: [
        'cycle',
        'circular',
        'repeating',
        'loop',
        'continuous',
        'recurring'
      ],
      subjects: ['Science', 'Geography', 'Biology', 'Environmental Science'],
      icon: '♻️',
      complexity: 'medium',
      promptTemplate:
          'Create a cycle diagram illustrating {content}. Show the continuous loop with clear stages and transitions.',
    ),
    'matrix': DiagramTypeDefinition(
      name: 'Matrix',
      description: 'Grid comparing multiple attributes',
      keywords: [
        'grid',
        'table',
        'comparison',
        'matrix',
        'attributes',
        'features'
      ],
      subjects: ['Business', 'Mathematics', 'Science', 'Technology'],
      icon: '📊',
      complexity: 'medium',
      promptTemplate:
          'Create a matrix diagram for {content}. Use a grid layout to compare attributes across multiple dimensions.',
    ),
    'cause_effect': DiagramTypeDefinition(
      name: 'Cause & Effect',
      description: 'Causal relationships (fishbone/Ishikawa)',
      keywords: [
        'cause',
        'effect',
        'fishbone',
        'ishikawa',
        'root cause',
        'problem',
        'factors'
      ],
      subjects: ['Science', 'Social Studies', 'Business', 'Engineering'],
      icon: '🐟',
      complexity: 'high',
      promptTemplate:
          'Create a cause-and-effect diagram for {content}. Show main causes branching into sub-causes leading to the effect.',
    ),
    'tree': DiagramTypeDefinition(
      name: 'Tree Diagram',
      description: 'Branching structure from root to leaves',
      keywords: [
        'tree',
        'branches',
        'root',
        'leaves',
        'family tree',
        'decision tree'
      ],
      subjects: ['Computer Science', 'Mathematics', 'Biology', 'Linguistics'],
      icon: '🌳',
      complexity: 'medium',
      promptTemplate:
          'Create a tree diagram showing {content}. Display branching from root through intermediate nodes to leaf nodes.',
    ),
    'pyramid': DiagramTypeDefinition(
      name: 'Pyramid',
      description: 'Hierarchical levels with proportions',
      keywords: [
        'pyramid',
        'levels',
        'hierarchy',
        'foundation',
        'peak',
        'tiers'
      ],
      subjects: ['Biology', 'Social Studies', 'Business', 'Health'],
      icon: '🔺',
      complexity: 'low',
      promptTemplate:
          'Create a pyramid diagram for {content}. Show hierarchical levels with larger base and narrowing towards the top.',
    ),
    'network': DiagramTypeDefinition(
      name: 'Network Diagram',
      description: 'Interconnected nodes and relationships',
      keywords: [
        'network',
        'nodes',
        'connections',
        'graph',
        'relationships',
        'links'
      ],
      subjects: ['Computer Science', 'Social Studies', 'Biology', 'Technology'],
      icon: '🔗',
      complexity: 'high',
      promptTemplate:
          'Create a network diagram showing {content}. Display nodes as entities and edges as relationships or connections.',
    ),
    'funnel': DiagramTypeDefinition(
      name: 'Funnel',
      description: 'Progressive filtering or conversion process',
      keywords: [
        'funnel',
        'filter',
        'conversion',
        'stages',
        'narrowing',
        'pipeline'
      ],
      subjects: ['Business', 'Marketing', 'Science', 'Mathematics'],
      icon: '📉',
      complexity: 'low',
      promptTemplate:
          'Create a funnel diagram for {content}. Show progressive narrowing with metrics at each stage.',
    ),
    'onion': DiagramTypeDefinition(
      name: 'Onion Diagram',
      description: 'Concentric layers from core outward',
      keywords: ['layers', 'concentric', 'core', 'outer', 'onion', 'nested'],
      subjects: ['Business', 'Computer Science', 'Geography', 'Social Studies'],
      icon: '🧅',
      complexity: 'medium',
      promptTemplate:
          'Create an onion diagram showing {content}. Display concentric layers from core concept to outer applications.',
    ),
    'swimlane': DiagramTypeDefinition(
      name: 'Swimlane',
      description: 'Process across multiple actors/departments',
      keywords: [
        'swimlane',
        'actors',
        'departments',
        'responsibilities',
        'cross-functional',
        'handoff'
      ],
      subjects: [
        'Business',
        'Engineering',
        'Project Management',
        'Computer Science'
      ],
      icon: '🏊',
      complexity: 'high',
      promptTemplate:
          'Create a swimlane diagram for {content}. Show process steps organized by responsible parties in horizontal lanes.',
    ),
  };

  /// Detect the most appropriate diagram type based on content
  ///
  /// Uses keyword matching and subject analysis to determine the best
  /// diagram type for the given content.
  ///
  /// Returns the diagram type ID (e.g., 'flowchart', 'timeline')
  String detectDiagramType(String content, {String? subject}) {
    final contentLower = content.toLowerCase();

    // Score each diagram type based on keyword matches
    final scores = <String, int>{};

    for (final entry in diagramTypes.entries) {
      final typeId = entry.key;
      final definition = entry.value;
      int score = 0;

      // Check keyword matches
      for (final keyword in definition.keywords) {
        if (contentLower.contains(keyword.toLowerCase())) {
          score += 10;
        }
      }

      // Boost score if subject matches
      if (subject != null) {
        if (definition.subjects.contains('All Subjects') ||
            definition.subjects.any((s) =>
                s.toLowerCase().contains(subject.toLowerCase()) ||
                subject.toLowerCase().contains(s.toLowerCase()))) {
          score += 5;
        }
      }

      // Additional heuristics
      if (typeId == 'timeline' && _containsDateIndicators(contentLower)) {
        score += 15;
      }

      if (typeId == 'flowchart' && _containsProcessIndicators(contentLower)) {
        score += 15;
      }

      if (typeId == 'venn_diagram' &&
          _containsComparisonIndicators(contentLower)) {
        score += 15;
      }

      if (typeId == 'cycle' && _containsCyclicIndicators(contentLower)) {
        score += 15;
      }

      scores[typeId] = score;
    }

    // Return the type with highest score, default to concept_map if tied
    final maxScore = scores.values.reduce((a, b) => a > b ? a : b);
    if (maxScore == 0) return 'concept_map'; // Default

    return scores.entries.where((e) => e.value == maxScore).first.key;
  }

  /// Generate a type-specific prompt for diagram generation
  ///
  /// Takes the detected diagram type and content, applies user preferences,
  /// and generates an optimized prompt for the AI image generation API.
  ///
  /// [labelMode] controls labeling:
  /// - 'labeled': Full labels on all parts (for learning/reference)
  /// - 'unlabeled': No labels - for identification quizzes
  /// - 'partial': Some parts labeled, some blank for fill-in exercises
  /// - 'numbered': Parts numbered only (1, 2, 3...) for matching exercises
  String generatePrompt({
    required String content,
    required String diagramType,
    String style = 'colorful',
    String complexity = 'moderate',
    String colorScheme = 'standard',
    String annotationDensity = 'standard',
    String labelMode = 'labeled', // NEW: labeled, unlabeled, partial, numbered
    String? subject,
    int? ageGroup,
  }) {
    final definition =
        diagramTypes[diagramType] ?? diagramTypes['concept_map']!;

    // Start with base template
    String prompt = definition.promptTemplate.replaceAll('{content}', content);

    // Add style modifiers
    prompt += _getStyleModifier(style);

    // Add complexity modifiers
    prompt += _getComplexityModifier(complexity);

    // Add color scheme modifiers
    prompt += _getColorSchemeModifier(colorScheme);

    // Add annotation density modifiers (only if labeled mode)
    if (labelMode == 'labeled') {
      prompt += _getAnnotationModifier(annotationDensity);
    }

    // Add age-appropriate modifiers
    if (ageGroup != null) {
      prompt += _getAgeModifier(ageGroup);
    }

    // Add subject-specific optimizations
    if (subject != null) {
      prompt += _getSubjectModifier(subject, diagramType);
    }

    // Add label mode requirements
    prompt += _getLabelModeModifier(labelMode);

    return prompt;
  }

  /// Get label mode modifier for diagram prompts
  ///
  /// Controls whether diagram parts are labeled for learning vs quiz mode
  String _getLabelModeModifier(String labelMode) {
    switch (labelMode) {
      case 'unlabeled':
        return ' IMPORTANT: Do NOT include any text labels, annotations, or names on the diagram. '
            'Show only the visual elements (shapes, arrows, connections, structures) without any text. '
            'This diagram is for identification quizzes where students must name the parts themselves. '
            'Use clear visual distinction between parts but no text whatsoever.';

      case 'partial':
        return ' Include labels on approximately 50% of the diagram parts. '
            'Leave some key elements unlabeled for fill-in-the-blank exercises. '
            'Use blank lines or empty boxes with arrows pointing to unlabeled parts. '
            'Label the easier/introductory parts, leave more complex parts unlabeled.';

      case 'numbered':
        return ' Instead of text labels, use only numbers (1, 2, 3, etc.) to mark different parts. '
            'Add small numbered circles or tags pointing to each important element. '
            'Do not include any text names - only numeric identifiers. '
            'This is for matching exercises where students match numbers to a separate answer key.';

      case 'labeled':
      default:
        return ' Use clear labels, readable fonts, and professional design. '
            'Ensure high contrast and accessibility. '
            'Label all important parts with descriptive text annotations.';
    }
  }

  /// Get all diagram types as a list
  List<DiagramTypeInfo> getAllDiagramTypes() {
    return diagramTypes.entries.map((entry) {
      return DiagramTypeInfo(
        id: entry.key,
        name: entry.value.name,
        description: entry.value.description,
        icon: entry.value.icon,
        complexity: entry.value.complexity,
        subjects: entry.value.subjects,
      );
    }).toList();
  }

  /// Get diagram types suitable for a specific subject
  List<DiagramTypeInfo> getDiagramTypesForSubject(String subject) {
    return diagramTypes.entries
        .where((entry) =>
            entry.value.subjects.contains('All Subjects') ||
            entry.value.subjects.any((s) =>
                s.toLowerCase().contains(subject.toLowerCase()) ||
                subject.toLowerCase().contains(s.toLowerCase())))
        .map((entry) => DiagramTypeInfo(
              id: entry.key,
              name: entry.value.name,
              description: entry.value.description,
              icon: entry.value.icon,
              complexity: entry.value.complexity,
              subjects: entry.value.subjects,
            ))
        .toList();
  }

  /// Get recommended diagram type with confidence score
  DiagramRecommendation getRecommendation(String content, {String? subject}) {
    final detectedType = detectDiagramType(content, subject: subject);
    final definition = diagramTypes[detectedType]!;

    // Calculate confidence based on keyword matches
    final contentLower = content.toLowerCase();
    int matches = 0;
    for (final keyword in definition.keywords) {
      if (contentLower.contains(keyword.toLowerCase())) {
        matches++;
      }
    }

    final confidence =
        (matches / definition.keywords.length * 100).clamp(0, 100);

    return DiagramRecommendation(
      typeId: detectedType,
      typeName: definition.name,
      confidence: confidence.toDouble(),
      reason: _generateRecommendationReason(detectedType, matches, subject),
      alternatives: _getAlternativeDiagramTypes(detectedType, content, subject),
    );
  }

  // ========== Private Helper Methods ==========

  bool _containsDateIndicators(String content) {
    final datePatterns = [
      r'\d{4}', // Year
      r'\d{1,2}th century',
      'january', 'february', 'march', 'april', 'may', 'june',
      'july', 'august', 'september', 'october', 'november', 'december',
      'before', 'after', 'during', 'between',
    ];
    return datePatterns.any(
        (pattern) => RegExp(pattern, caseSensitive: false).hasMatch(content));
  }

  bool _containsProcessIndicators(String content) {
    final processWords = [
      'first',
      'second',
      'third',
      'next',
      'then',
      'finally',
      'step 1',
      'step 2',
      'step 3',
      'start',
      'begin',
      'end',
      'complete',
      'if',
      'else',
      'while',
      'until',
    ];
    return processWords.any((word) => content.contains(word));
  }

  bool _containsComparisonIndicators(String content) {
    final comparisonWords = [
      'compare',
      'contrast',
      'similarity',
      'difference',
      'both',
      'whereas',
      'however',
      'unlike',
      'same',
      'different',
      'common',
    ];
    return comparisonWords.any((word) => content.contains(word));
  }

  bool _containsCyclicIndicators(String content) {
    final cyclicWords = [
      'cycle',
      'repeats',
      'circular',
      'continuous',
      'loop',
      'recurring',
      'rotates',
      'returns to',
    ];
    return cyclicWords.any((word) => content.contains(word));
  }

  String _getStyleModifier(String style) {
    switch (style) {
      case 'minimal':
        return ' Use a minimal, clean design with simple shapes and limited colors.';
      case 'detailed':
        return ' Include detailed elements, rich textures, and comprehensive visual information.';
      case 'academic':
        return ' Use an academic, textbook-style design with formal presentation and clear educational focus.';
      case 'colorful':
      default:
        return ' Use vibrant, engaging colors that enhance learning and visual appeal.';
    }
  }

  String _getComplexityModifier(String complexity) {
    switch (complexity) {
      case 'simple':
        return ' Keep it simple with 3-5 main elements and minimal detail.';
      case 'advanced':
        return ' Include comprehensive detail with 10+ elements and intricate relationships.';
      case 'moderate':
      default:
        return ' Balance detail with clarity, showing 5-8 main elements.';
    }
  }

  String _getColorSchemeModifier(String colorScheme) {
    switch (colorScheme) {
      case 'dark':
        return ' Use a dark background with light text and elements for reduced eye strain.';
      case 'light':
        return ' Use a light background with dark text for maximum clarity in bright conditions.';
      case 'colorblind':
        return ' Use colorblind-friendly palette with patterns and textures to differentiate elements.';
      case 'standard':
      default:
        return ' Use standard color palette with good contrast and accessibility.';
    }
  }

  String _getAnnotationModifier(String density) {
    switch (density) {
      case 'minimal':
        return ' Use minimal annotations, showing only essential labels.';
      case 'comprehensive':
        return ' Add comprehensive annotations with detailed explanations and context.';
      case 'standard':
      default:
        return ' Include standard annotations for key elements and relationships.';
    }
  }

  String _getAgeModifier(int ageGroup) {
    if (ageGroup <= 8) {
      return ' Use simple language, large text, and playful illustrations suitable for young children.';
    } else if (ageGroup <= 12) {
      return ' Use clear language and engaging visuals suitable for elementary students.';
    } else if (ageGroup <= 15) {
      return ' Use age-appropriate complexity suitable for middle school students.';
    } else if (ageGroup <= 18) {
      return ' Use advanced concepts and detailed information suitable for high school students.';
    } else {
      return ' Use sophisticated presentation suitable for adult learners.';
    }
  }

  String _getSubjectModifier(String subject, String diagramType) {
    final subjectLower = subject.toLowerCase();

    if (subjectLower.contains('science')) {
      return ' Include scientific accuracy, proper terminology, and evidence-based content.';
    } else if (subjectLower.contains('math')) {
      return ' Ensure mathematical precision, clear formulas, and logical structure.';
    } else if (subjectLower.contains('history')) {
      return ' Include historical context, accurate dates, and cultural sensitivity.';
    } else if (subjectLower.contains('language') ||
        subjectLower.contains('english')) {
      return ' Focus on clarity of expression, proper grammar, and literary elements.';
    } else if (subjectLower.contains('computer') ||
        subjectLower.contains('technology')) {
      return ' Use technical accuracy, proper notation, and industry-standard conventions.';
    } else {
      return ' Ensure subject-appropriate terminology and educational value.';
    }
  }

  String _generateRecommendationReason(
      String typeId, int matches, String? subject) {
    final definition = diagramTypes[typeId]!;
    final reasons = <String>[];

    if (matches > 0) {
      reasons.add('$matches relevant keywords detected');
    }

    if (subject != null && definition.subjects.contains(subject)) {
      reasons.add('optimal for $subject');
    }

    reasons.add('${definition.complexity} complexity level');

    return reasons.join(', ');
  }

  List<String> _getAlternativeDiagramTypes(
      String primaryType, String content, String? subject) {
    final contentLower = content.toLowerCase();
    final alternatives = <String>[];

    // Get types with partial matches
    for (final entry in diagramTypes.entries) {
      if (entry.key == primaryType) continue;

      final definition = entry.value;
      final hasKeywordMatch = definition.keywords
          .any((kw) => contentLower.contains(kw.toLowerCase()));

      final hasSubjectMatch = subject != null &&
          (definition.subjects.contains('All Subjects') ||
              definition.subjects.contains(subject));

      if (hasKeywordMatch || hasSubjectMatch) {
        alternatives.add(entry.key);
      }
    }

    // Limit to top 3 alternatives
    return alternatives.take(3).toList();
  }
}

/// Definition of a diagram type with its characteristics
class DiagramTypeDefinition {
  final String name;
  final String description;
  final List<String> keywords;
  final List<String> subjects;
  final String icon;
  final String complexity; // 'low', 'medium', 'high'
  final String promptTemplate;

  const DiagramTypeDefinition({
    required this.name,
    required this.description,
    required this.keywords,
    required this.subjects,
    required this.icon,
    required this.complexity,
    required this.promptTemplate,
  });
}

/// Information about a diagram type for UI display
class DiagramTypeInfo {
  final String id;
  final String name;
  final String description;
  final String icon;
  final String complexity;
  final List<String> subjects;

  const DiagramTypeInfo({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.complexity,
    required this.subjects,
  });
}

/// Recommendation result with confidence and alternatives
class DiagramRecommendation {
  final String typeId;
  final String typeName;
  final double confidence; // 0-100
  final String reason;
  final List<String> alternatives;

  const DiagramRecommendation({
    required this.typeId,
    required this.typeName,
    required this.confidence,
    required this.reason,
    required this.alternatives,
  });
}
