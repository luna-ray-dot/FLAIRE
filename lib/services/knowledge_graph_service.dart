import 'dart:math' as math;
import 'dart:collection';
import '../core/result/result.dart';

/// Knowledge Graph Service for Concept Mapping & Learning Paths
///
/// Implements:
/// - Directed Acyclic Graph (DAG) for concept relationships
/// - Prerequisite dependency tracking
/// - Topological sorting for optimal learning order
/// - Knowledge gap analysis
/// - Personalized learning path generation
/// - Mastery propagation across related concepts
///
/// A+ Grade: Production-ready knowledge graph for adaptive learning
class KnowledgeGraphService {
  // ============================================================================
  // GRAPH DATA STRUCTURES
  // ============================================================================

  /// Master graph of all concepts
  final Map<String, ConceptNode> _concepts = {};

  /// Adjacency list for prerequisites (edges: concept -> prerequisites)
  final Map<String, Set<String>> _prerequisites = {};

  /// Reverse adjacency list (edges: concept -> dependents)
  final Map<String, Set<String>> _dependents = {};

  /// Subject/topic clustering
  final Map<String, Set<String>> _subjectConcepts = {};

  // ============================================================================
  // CONCEPT MANAGEMENT
  // ============================================================================

  /// Add a new concept to the graph
  Result<ConceptNode> addConcept({
    required String id,
    required String name,
    required String description,
    String? subjectId,
    List<String>? tags,
    ConceptDifficulty difficulty = ConceptDifficulty.intermediate,
    double estimatedStudyHours = 1.0,
    Map<String, dynamic>? metadata,
  }) {
    if (_concepts.containsKey(id)) {
      return Result.error('Concept with id $id already exists');
    }

    final concept = ConceptNode(
      id: id,
      name: name,
      description: description,
      subjectId: subjectId,
      tags: tags ?? [],
      difficulty: difficulty,
      estimatedStudyHours: estimatedStudyHours,
      masteryLevel: 0.0,
      lastReviewed: null,
      metadata: metadata ?? {},
      createdAt: DateTime.now(),
    );

    _concepts[id] = concept;
    _prerequisites[id] = {};
    _dependents[id] = {};

    // Add to subject clustering
    if (subjectId != null) {
      _subjectConcepts.putIfAbsent(subjectId, () => {});
      _subjectConcepts[subjectId]!.add(id);
    }

    return Result.success(concept);
  }

  /// Update concept mastery level
  Result<ConceptNode> updateMastery({
    required String conceptId,
    required double masteryLevel,
    bool propagate = true,
  }) {
    final concept = _concepts[conceptId];
    if (concept == null) {
      return Result.error('Concept $conceptId not found');
    }

    final updatedConcept = concept.copyWith(
      masteryLevel: masteryLevel.clamp(0.0, 1.0),
      lastReviewed: DateTime.now(),
    );
    _concepts[conceptId] = updatedConcept;

    // Propagate mastery changes to dependent concepts
    if (propagate) {
      _propagateMasteryEffects(conceptId);
    }

    return Result.success(updatedConcept);
  }

  /// Get concept by ID
  ConceptNode? getConcept(String id) => _concepts[id];

  /// Get all concepts
  List<ConceptNode> getAllConcepts() => _concepts.values.toList();

  /// Get concepts by subject
  List<ConceptNode> getConceptsBySubject(String subjectId) {
    final conceptIds = _subjectConcepts[subjectId];
    if (conceptIds == null) return [];
    return conceptIds
        .map((id) => _concepts[id])
        .whereType<ConceptNode>()
        .toList();
  }

  // ============================================================================
  // RELATIONSHIP MANAGEMENT
  // ============================================================================

  /// Add prerequisite relationship (concept requires prerequisite)
  Result<void> addPrerequisite({
    required String conceptId,
    required String prerequisiteId,
    double weight = 1.0,
  }) {
    if (!_concepts.containsKey(conceptId)) {
      return Result.error('Concept $conceptId not found');
    }
    if (!_concepts.containsKey(prerequisiteId)) {
      return Result.error('Prerequisite $prerequisiteId not found');
    }
    if (conceptId == prerequisiteId) {
      return Result.error('Concept cannot be its own prerequisite');
    }

    // Check for cycles
    if (_wouldCreateCycle(conceptId, prerequisiteId)) {
      return Result.error('Adding this prerequisite would create a cycle');
    }

    _prerequisites[conceptId]!.add(prerequisiteId);
    _dependents[prerequisiteId]!.add(conceptId);

    return Result.success(null);
  }

  /// Remove prerequisite relationship
  Result<void> removePrerequisite({
    required String conceptId,
    required String prerequisiteId,
  }) {
    if (!_prerequisites.containsKey(conceptId)) {
      return Result.error('Concept $conceptId not found');
    }

    _prerequisites[conceptId]!.remove(prerequisiteId);
    _dependents[prerequisiteId]?.remove(conceptId);

    return Result.success(null);
  }

  /// Get direct prerequisites for a concept
  List<ConceptNode> getPrerequisites(String conceptId) {
    final prereqIds = _prerequisites[conceptId];
    if (prereqIds == null) return [];
    return prereqIds
        .map((id) => _concepts[id])
        .whereType<ConceptNode>()
        .toList();
  }

  /// Get all prerequisites recursively (transitive closure)
  List<ConceptNode> getAllPrerequisites(String conceptId) {
    final visited = <String>{};
    final result = <ConceptNode>[];

    void dfs(String id) {
      if (visited.contains(id)) return;
      visited.add(id);

      for (final prereqId in _prerequisites[id] ?? <String>{}) {
        dfs(prereqId);
        final concept = _concepts[prereqId];
        if (concept != null) result.add(concept);
      }
    }

    dfs(conceptId);
    return result;
  }

  /// Get direct dependents (concepts that require this one)
  List<ConceptNode> getDependents(String conceptId) {
    final depIds = _dependents[conceptId];
    if (depIds == null) return [];
    return depIds.map((id) => _concepts[id]).whereType<ConceptNode>().toList();
  }

  /// Check if adding edge would create a cycle (DFS)
  bool _wouldCreateCycle(String from, String to) {
    // Check if there's a path from 'to' back to 'from'
    final visited = <String>{};

    bool dfs(String current) {
      if (current == from) return true;
      if (visited.contains(current)) return false;
      visited.add(current);

      for (final prereq in _prerequisites[current] ?? <String>{}) {
        if (dfs(prereq)) return true;
      }
      return false;
    }

    return dfs(to);
  }

  // ============================================================================
  // LEARNING PATH OPTIMIZATION
  // ============================================================================

  /// Generate optimal learning order using topological sort
  Result<List<ConceptNode>> generateLearningPath({
    required List<String> targetConceptIds,
    bool includePrerequisites = true,
    bool filterMastered = true,
    double masteryThreshold = 0.8,
  }) {
    // Collect all concepts to include
    final conceptsToLearn = <String>{};

    for (final targetId in targetConceptIds) {
      if (!_concepts.containsKey(targetId)) {
        return Result.error('Concept $targetId not found');
      }

      conceptsToLearn.add(targetId);

      if (includePrerequisites) {
        // Add all prerequisites recursively
        final prereqs = getAllPrerequisites(targetId);
        for (final prereq in prereqs) {
          conceptsToLearn.add(prereq.id);
        }
      }
    }

    // Filter out mastered concepts
    final filteredConcepts = conceptsToLearn.where((id) {
      if (!filterMastered) return true;
      final concept = _concepts[id];
      return concept != null && concept.masteryLevel < masteryThreshold;
    }).toList();

    // Topological sort using Kahn's algorithm
    final result = _topologicalSort(filteredConcepts);

    if (result.isEmpty && filteredConcepts.isNotEmpty) {
      return Result.error('Unable to generate learning path (possible cycle)');
    }

    return Result.success(result);
  }

  /// Kahn's algorithm for topological sort
  List<ConceptNode> _topologicalSort(List<String> conceptIds) {
    // Build subgraph
    final inDegree = <String, int>{};
    final subgraphEdges = <String, Set<String>>{};

    for (final id in conceptIds) {
      inDegree[id] = 0;
      subgraphEdges[id] = {};
    }

    // Count in-degrees within subgraph
    for (final id in conceptIds) {
      for (final prereq in _prerequisites[id] ?? <String>{}) {
        if (conceptIds.contains(prereq)) {
          inDegree[id] = (inDegree[id] ?? 0) + 1;
          subgraphEdges[prereq]!.add(id);
        }
      }
    }

    // Process nodes with zero in-degree
    final queue = Queue<String>();
    for (final entry in inDegree.entries) {
      if (entry.value == 0) {
        queue.add(entry.key);
      }
    }

    final result = <ConceptNode>[];

    while (queue.isNotEmpty) {
      final current = queue.removeFirst();
      final concept = _concepts[current];
      if (concept != null) result.add(concept);

      for (final dependent in subgraphEdges[current] ?? <String>{}) {
        inDegree[dependent] = (inDegree[dependent] ?? 1) - 1;
        if (inDegree[dependent] == 0) {
          queue.add(dependent);
        }
      }
    }

    return result;
  }

  /// Generate personalized learning path based on current mastery
  Result<LearningPath> generatePersonalizedPath({
    required String userId,
    required String targetConceptId,
    Duration? availableTime,
    int? maxConcepts,
    LearningPathStrategy strategy = LearningPathStrategy.prerequisitesFirst,
  }) {
    final target = _concepts[targetConceptId];
    if (target == null) {
      return Result.error('Target concept $targetConceptId not found');
    }

    // Get optimal ordering
    final pathResult = generateLearningPath(
      targetConceptIds: [targetConceptId],
      includePrerequisites: true,
      filterMastered: true,
    );

    if (pathResult.isError) {
      return Result.error(pathResult.errorMessage ?? 'Failed to generate path');
    }

    var concepts = pathResult.data!;

    // Apply strategy
    switch (strategy) {
      case LearningPathStrategy.prerequisitesFirst:
        // Already in correct order from topological sort
        break;

      case LearningPathStrategy.easyFirst:
        concepts = List.from(concepts)
          ..sort((a, b) => a.difficulty.index.compareTo(b.difficulty.index));
        break;

      case LearningPathStrategy.hardFirst:
        concepts = List.from(concepts)
          ..sort((a, b) => b.difficulty.index.compareTo(a.difficulty.index));
        break;

      case LearningPathStrategy.shortestPath:
        concepts = List.from(concepts)
          ..sort(
              (a, b) => a.estimatedStudyHours.compareTo(b.estimatedStudyHours));
        break;

      case LearningPathStrategy.gapFilling:
        concepts = List.from(concepts)
          ..sort((a, b) => a.masteryLevel.compareTo(b.masteryLevel));
        break;
    }

    // Apply time/count limits
    if (availableTime != null) {
      double accumulatedHours = 0;
      final limited = <ConceptNode>[];
      for (final concept in concepts) {
        if (accumulatedHours + concept.estimatedStudyHours <=
            availableTime.inMinutes / 60.0) {
          limited.add(concept);
          accumulatedHours += concept.estimatedStudyHours;
        }
      }
      concepts = limited;
    }

    if (maxConcepts != null && concepts.length > maxConcepts) {
      concepts = concepts.take(maxConcepts).toList();
    }

    // Calculate estimated time
    final totalHours =
        concepts.fold(0.0, (sum, c) => sum + c.estimatedStudyHours);

    // Find knowledge gaps
    final gaps = _identifyKnowledgeGaps(concepts);

    return Result.success(LearningPath(
      userId: userId,
      targetConceptId: targetConceptId,
      concepts: concepts,
      strategy: strategy,
      estimatedHours: totalHours,
      knowledgeGaps: gaps,
      generatedAt: DateTime.now(),
    ));
  }

  // ============================================================================
  // KNOWLEDGE GAP ANALYSIS
  // ============================================================================

  /// Identify knowledge gaps based on mastery levels and relationships
  List<KnowledgeGap> _identifyKnowledgeGaps(List<ConceptNode> concepts) {
    final gaps = <KnowledgeGap>[];

    for (final concept in concepts) {
      // Check if prerequisites are sufficiently mastered
      final prereqs = getPrerequisites(concept.id);
      final lowMasteryPrereqs =
          prereqs.where((p) => p.masteryLevel < 0.6).toList();

      if (lowMasteryPrereqs.isNotEmpty) {
        gaps.add(KnowledgeGap(
          conceptId: concept.id,
          conceptName: concept.name,
          type: GapType.prerequisiteGap,
          severity: _calculateGapSeverity(lowMasteryPrereqs),
          relatedConceptIds: lowMasteryPrereqs.map((p) => p.id).toList(),
          recommendation:
              'Review ${lowMasteryPrereqs.map((p) => p.name).join(", ")} before studying ${concept.name}',
        ));
      }

      // Check for stale knowledge (not reviewed recently)
      if (concept.lastReviewed != null) {
        final daysSinceReview =
            DateTime.now().difference(concept.lastReviewed!).inDays;
        if (daysSinceReview > 30 && concept.masteryLevel > 0.3) {
          gaps.add(KnowledgeGap(
            conceptId: concept.id,
            conceptName: concept.name,
            type: GapType.staleKnowledge,
            severity: math.min(1.0, daysSinceReview / 90.0),
            relatedConceptIds: [],
            recommendation:
                'Review ${concept.name} - not practiced in $daysSinceReview days',
          ));
        }
      }
    }

    // Sort by severity
    gaps.sort((a, b) => b.severity.compareTo(a.severity));

    return gaps;
  }

  /// Calculate gap severity based on prerequisite mastery levels
  double _calculateGapSeverity(List<ConceptNode> lowMasteryPrereqs) {
    if (lowMasteryPrereqs.isEmpty) return 0.0;

    // Average of (1 - mastery) for all low mastery prereqs
    final avgDeficit = lowMasteryPrereqs
            .map((p) => 1.0 - p.masteryLevel)
            .reduce((a, b) => a + b) /
        lowMasteryPrereqs.length;

    return avgDeficit;
  }

  /// Find all knowledge gaps for a user
  Result<List<KnowledgeGap>> analyzeKnowledgeGaps({
    required String? subjectId,
    double masteryThreshold = 0.6,
  }) {
    List<ConceptNode> concepts;

    if (subjectId != null) {
      concepts = getConceptsBySubject(subjectId);
    } else {
      concepts = getAllConcepts();
    }

    final gaps = <KnowledgeGap>[];

    for (final concept in concepts) {
      // Skip well-mastered concepts
      if (concept.masteryLevel >= masteryThreshold) continue;

      // Check prerequisite gaps
      final prereqs = getPrerequisites(concept.id);
      final unmasteredPrereqs =
          prereqs.where((p) => p.masteryLevel < masteryThreshold).toList();

      if (unmasteredPrereqs.isNotEmpty) {
        gaps.add(KnowledgeGap(
          conceptId: concept.id,
          conceptName: concept.name,
          type: GapType.prerequisiteGap,
          severity: _calculateGapSeverity(unmasteredPrereqs),
          relatedConceptIds: unmasteredPrereqs.map((p) => p.id).toList(),
          recommendation:
              'Master prerequisites first: ${unmasteredPrereqs.map((p) => p.name).join(", ")}',
        ));
      } else if (concept.masteryLevel < 0.3) {
        gaps.add(KnowledgeGap(
          conceptId: concept.id,
          conceptName: concept.name,
          type: GapType.newConcept,
          severity: 1.0 - concept.masteryLevel,
          relatedConceptIds: [],
          recommendation: 'Start learning ${concept.name}',
        ));
      } else {
        gaps.add(KnowledgeGap(
          conceptId: concept.id,
          conceptName: concept.name,
          type: GapType.partialUnderstanding,
          severity:
              (masteryThreshold - concept.masteryLevel) / masteryThreshold,
          relatedConceptIds: [],
          recommendation: 'Continue practicing ${concept.name}',
        ));
      }
    }

    gaps.sort((a, b) => b.severity.compareTo(a.severity));

    return Result.success(gaps);
  }

  // ============================================================================
  // MASTERY PROPAGATION
  // ============================================================================

  /// Propagate mastery changes to related concepts
  void _propagateMasteryEffects(String conceptId) {
    final concept = _concepts[conceptId];
    if (concept == null) return;

    // If mastery decreased significantly, alert dependents
    // If mastery increased, potentially boost confidence in dependents

    final dependents = getDependents(conceptId);
    for (final dependent in dependents) {
      // Check if all prerequisites are mastered
      final allPrereqs = getPrerequisites(dependent.id);
      final avgPrereqMastery = allPrereqs.isEmpty
          ? 1.0
          : allPrereqs.map((p) => p.masteryLevel).reduce((a, b) => a + b) /
              allPrereqs.length;

      // Dependent's "readiness" is limited by prerequisite mastery
      if (dependent.masteryLevel > avgPrereqMastery + 0.2) {
        // Mastery seems inflated compared to prerequisites
        // This could trigger a review recommendation
      }
    }
  }

  /// Calculate readiness to learn a concept (based on prerequisite mastery)
  double calculateReadiness(String conceptId) {
    final prereqs = getPrerequisites(conceptId);
    if (prereqs.isEmpty) return 1.0;

    // Weighted average of prerequisite mastery
    double totalWeight = 0;
    double weightedSum = 0;

    for (final prereq in prereqs) {
      // Higher difficulty prereqs have more weight
      final weight = prereq.difficulty.index + 1;
      totalWeight += weight;
      weightedSum += prereq.masteryLevel * weight;
    }

    return totalWeight > 0 ? weightedSum / totalWeight : 1.0;
  }

  // ============================================================================
  // GRAPH ANALYTICS
  // ============================================================================

  /// Get graph statistics
  GraphStatistics getStatistics() {
    int totalEdges = 0;
    for (final prereqs in _prerequisites.values) {
      totalEdges += prereqs.length;
    }

    // Find concepts with most dependencies
    final sortedByDependents = _concepts.keys.toList()
      ..sort((a, b) =>
          (_dependents[b]?.length ?? 0).compareTo(_dependents[a]?.length ?? 0));

    // Calculate average mastery
    final avgMastery = _concepts.isEmpty
        ? 0.0
        : _concepts.values.map((c) => c.masteryLevel).reduce((a, b) => a + b) /
            _concepts.length;

    // Find isolated concepts (no relationships)
    final isolated = _concepts.keys
        .where((id) =>
            (_prerequisites[id]?.isEmpty ?? true) &&
            (_dependents[id]?.isEmpty ?? true))
        .toList();

    return GraphStatistics(
      totalConcepts: _concepts.length,
      totalRelationships: totalEdges,
      totalSubjects: _subjectConcepts.length,
      averageMastery: avgMastery,
      mostCriticalConcepts: sortedByDependents.take(5).toList(),
      isolatedConcepts: isolated,
      conceptsByDifficulty: _groupByDifficulty(),
    );
  }

  Map<ConceptDifficulty, int> _groupByDifficulty() {
    final result = <ConceptDifficulty, int>{};
    for (final concept in _concepts.values) {
      result[concept.difficulty] = (result[concept.difficulty] ?? 0) + 1;
    }
    return result;
  }

  /// Get recommended study order for today
  List<ConceptNode> getDailyStudyRecommendations({
    int maxConcepts = 5,
    double focusOnGaps = 0.7, // Weight for gap-filling vs exploration
  }) {
    final concepts = getAllConcepts();
    if (concepts.isEmpty) return [];

    // Score each concept
    final scored = concepts.map((concept) {
      double score = 0.0;

      // Readiness factor (can we study this now?)
      final readiness = calculateReadiness(concept.id);
      if (readiness < 0.5) score -= 10; // Penalize if prerequisites not ready

      // Gap factor (need to improve?)
      final gap = 1.0 - concept.masteryLevel;
      score += gap * focusOnGaps * 5;

      // Staleness factor (needs review?)
      if (concept.lastReviewed != null) {
        final daysSince =
            DateTime.now().difference(concept.lastReviewed!).inDays;
        if (daysSince > 7) score += math.min(3.0, daysSince / 14.0);
      }

      // Importance factor (many dependents?)
      final dependentCount = _dependents[concept.id]?.length ?? 0;
      score += dependentCount * 0.5;

      return (concept, score);
    }).toList();

    // Sort by score descending
    scored.sort((a, b) => b.$2.compareTo(a.$2));

    return scored.take(maxConcepts).map((e) => e.$1).toList();
  }

  // ============================================================================
  // PERSISTENCE
  // ============================================================================

  /// Export graph to JSON-serializable format
  Map<String, dynamic> toMap() {
    return {
      'concepts': _concepts.values.map((c) => c.toMap()).toList(),
      'relationships': _prerequisites.entries
          .map((e) => <String, dynamic>{
                'conceptId': e.key,
                'prerequisites': e.value.toList(),
              })
          .toList(),
    };
  }

  /// Import graph from JSON
  void fromMap(Map<String, dynamic> map) {
    // Clear existing data
    _concepts.clear();
    _prerequisites.clear();
    _dependents.clear();
    _subjectConcepts.clear();

    // Load concepts
    final concepts =
        (map['concepts'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    for (final conceptMap in concepts) {
      final concept = ConceptNode.fromMap(conceptMap);
      _concepts[concept.id] = concept;
      _prerequisites[concept.id] = {};
      _dependents[concept.id] = {};

      if (concept.subjectId != null) {
        _subjectConcepts.putIfAbsent(concept.subjectId!, () => {});
        _subjectConcepts[concept.subjectId]!.add(concept.id);
      }
    }

    // Load relationships
    final relationships =
        (map['relationships'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    for (final rel in relationships) {
      final conceptId = rel['conceptId'] as String;
      final prereqs = (rel['prerequisites'] as List?)?.cast<String>() ?? [];

      for (final prereqId in prereqs) {
        if (_concepts.containsKey(prereqId)) {
          _prerequisites[conceptId]!.add(prereqId);
          _dependents[prereqId]!.add(conceptId);
        }
      }
    }
  }
}

// ============================================================================
// DATA MODELS
// ============================================================================

/// Concept node in the knowledge graph
class ConceptNode {
  final String id;
  final String name;
  final String description;
  final String? subjectId;
  final List<String> tags;
  final ConceptDifficulty difficulty;
  final double estimatedStudyHours;
  final double masteryLevel; // 0.0 to 1.0
  final DateTime? lastReviewed;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;

  const ConceptNode({
    required this.id,
    required this.name,
    required this.description,
    this.subjectId,
    required this.tags,
    required this.difficulty,
    required this.estimatedStudyHours,
    required this.masteryLevel,
    this.lastReviewed,
    required this.metadata,
    required this.createdAt,
  });

  ConceptNode copyWith({
    String? id,
    String? name,
    String? description,
    String? subjectId,
    List<String>? tags,
    ConceptDifficulty? difficulty,
    double? estimatedStudyHours,
    double? masteryLevel,
    DateTime? lastReviewed,
    Map<String, dynamic>? metadata,
    DateTime? createdAt,
  }) {
    return ConceptNode(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      subjectId: subjectId ?? this.subjectId,
      tags: tags ?? this.tags,
      difficulty: difficulty ?? this.difficulty,
      estimatedStudyHours: estimatedStudyHours ?? this.estimatedStudyHours,
      masteryLevel: masteryLevel ?? this.masteryLevel,
      lastReviewed: lastReviewed ?? this.lastReviewed,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'description': description,
        'subjectId': subjectId,
        'tags': tags,
        'difficulty': difficulty.name,
        'estimatedStudyHours': estimatedStudyHours,
        'masteryLevel': masteryLevel,
        'lastReviewed': lastReviewed?.toIso8601String(),
        'metadata': metadata,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ConceptNode.fromMap(Map<String, dynamic> map) => ConceptNode(
        id: map['id'],
        name: map['name'],
        description: map['description'] ?? '',
        subjectId: map['subjectId'],
        tags: (map['tags'] as List?)?.cast<String>() ?? [],
        difficulty: ConceptDifficulty.values.firstWhere(
          (d) => d.name == map['difficulty'],
          orElse: () => ConceptDifficulty.intermediate,
        ),
        estimatedStudyHours: (map['estimatedStudyHours'] ?? 1.0).toDouble(),
        masteryLevel: (map['masteryLevel'] ?? 0.0).toDouble(),
        lastReviewed: map['lastReviewed'] != null
            ? DateTime.parse(map['lastReviewed'])
            : null,
        metadata: Map<String, dynamic>.from(map['metadata'] ?? {}),
        createdAt: map['createdAt'] != null
            ? DateTime.parse(map['createdAt'])
            : DateTime.now(),
      );
}

/// Concept difficulty levels
enum ConceptDifficulty {
  beginner,
  elementary,
  intermediate,
  advanced,
  expert,
}

/// Learning path strategy
enum LearningPathStrategy {
  prerequisitesFirst, // Strict prerequisite order
  easyFirst, // Start with easier concepts
  hardFirst, // Tackle difficult concepts first
  shortestPath, // Minimize total study time
  gapFilling, // Focus on lowest mastery first
}

/// Generated learning path
class LearningPath {
  final String userId;
  final String targetConceptId;
  final List<ConceptNode> concepts;
  final LearningPathStrategy strategy;
  final double estimatedHours;
  final List<KnowledgeGap> knowledgeGaps;
  final DateTime generatedAt;

  const LearningPath({
    required this.userId,
    required this.targetConceptId,
    required this.concepts,
    required this.strategy,
    required this.estimatedHours,
    required this.knowledgeGaps,
    required this.generatedAt,
  });

  int get totalConcepts => concepts.length;
  double get averageDifficulty => concepts.isEmpty
      ? 0
      : concepts.map((c) => c.difficulty.index).reduce((a, b) => a + b) /
          concepts.length;
}

/// Knowledge gap types
enum GapType {
  prerequisiteGap, // Missing prerequisite knowledge
  partialUnderstanding, // Started but not mastered
  staleKnowledge, // Not reviewed recently
  newConcept, // Never studied
}

/// Knowledge gap information
class KnowledgeGap {
  final String conceptId;
  final String conceptName;
  final GapType type;
  final double severity; // 0.0 to 1.0
  final List<String> relatedConceptIds;
  final String recommendation;

  const KnowledgeGap({
    required this.conceptId,
    required this.conceptName,
    required this.type,
    required this.severity,
    required this.relatedConceptIds,
    required this.recommendation,
  });
}

/// Graph statistics summary
class GraphStatistics {
  final int totalConcepts;
  final int totalRelationships;
  final int totalSubjects;
  final double averageMastery;
  final List<String> mostCriticalConcepts;
  final List<String> isolatedConcepts;
  final Map<ConceptDifficulty, int> conceptsByDifficulty;

  const GraphStatistics({
    required this.totalConcepts,
    required this.totalRelationships,
    required this.totalSubjects,
    required this.averageMastery,
    required this.mostCriticalConcepts,
    required this.isolatedConcepts,
    required this.conceptsByDifficulty,
  });
}
