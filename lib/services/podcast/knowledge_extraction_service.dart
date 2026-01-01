import 'dart:async';
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'enhanced_chunking_service.dart';

/// Enterprise-grade Knowledge Extraction Service
///
/// Features:
/// - Named Entity Recognition (NER) with Gemini
/// - Knowledge graph construction with nodes and edges
/// - Fact extraction with source citations
/// - Relationship mapping between entities
/// - Entity disambiguation
/// - Confidence scoring
/// - Batch processing for performance
/// - Comprehensive error handling
class KnowledgeExtractionService {
  // Gemini model for entity extraction
  late final GenerativeModel _model;

  // API key
  final String _apiKey;

  // Retry configuration
  static const int _maxRetries = 3;
  static const Duration _retryDelay = Duration(seconds: 2);

  // Batch configuration
  static const int _batchSize = 5; // Process 5 chunks at once

  // Confidence thresholds
  static const double _minEntityConfidence = 0.6;
  static const double _minRelationshipConfidence = 0.5;
  static const double _minFactConfidence = 0.7;

  KnowledgeExtractionService({String? apiKey})
      : _apiKey = apiKey ?? dotenv.env['GEMINI_API_KEY']! {
    _model = GenerativeModel(
      model:
          'gemini-1.5-flash', // ✅ FIX: Use stable model instead of 'gemini-2.0-flash-exp'
      apiKey: _apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.1, // Low temperature for factual extraction
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 8192,
      ),
    );

    print('✅ KnowledgeExtractionService initialized');
  }

  /// Extract entities from document chunks
  ///
  /// Returns a list of unique entities with their types, contexts,
  /// and confidence scores.
  Future<List<Entity>> extractEntities({
    required List<DocumentChunk> chunks,
    void Function(int processed, int total)? onProgress,
  }) async {
    if (chunks.isEmpty) {
      print('⚠️  No chunks to extract entities from');
      return [];
    }

    print('\n🔍 Extracting entities from ${chunks.length} chunks');

    final startTime = DateTime.now();
    final allEntities = <Entity>[];
    var processed = 0;

    // Process in batches
    for (var i = 0; i < chunks.length; i += _batchSize) {
      final batch = chunks.skip(i).take(_batchSize).toList();

      try {
        // Extract entities from batch
        final batchEntities = await Future.wait(
          batch.map((chunk) => _extractEntitiesFromChunk(chunk)),
        );

        // Flatten and add
        for (final entities in batchEntities) {
          allEntities.addAll(entities);
        }

        processed += batch.length;
        onProgress?.call(processed, chunks.length);

        print(
            '   Processed batch ${(i / _batchSize).ceil() + 1}/${(chunks.length / _batchSize).ceil()} '
            '(${allEntities.length} entities found)');

        // Small delay to avoid rate limits
        if (i + _batchSize < chunks.length) {
          await Future.delayed(const Duration(milliseconds: 200));
        }
      } catch (e) {
        print('   ⚠️  Batch processing failed: $e');
        continue; // Skip failed batches
      }
    }

    // Deduplicate entities
    final uniqueEntities = _deduplicateEntities(allEntities);

    final duration = DateTime.now().difference(startTime);

    print(
        '   ✅ Extracted ${uniqueEntities.length} unique entities in ${duration.inSeconds}s');
    print('   Types: ${_countEntityTypes(uniqueEntities)}');

    return uniqueEntities;
  }

  /// Extract entities from a single chunk
  Future<List<Entity>> _extractEntitiesFromChunk(DocumentChunk chunk) async {
    final prompt =
        '''Extract all named entities from this text. Be thorough and precise.

ENTITY TYPES:
- PERSON: Names of people (authors, historical figures, characters)
- ORGANIZATION: Companies, institutions, agencies, groups
- LOCATION: Places, cities, countries, regions, landmarks
- CONCEPT: Key ideas, theories, technologies, methodologies
- DATE: Specific dates, time periods, eras
- NUMBER: Important statistics, metrics, measurements
- EVENT: Historical events, meetings, conferences

TEXT:
"""
${chunk.text}
"""

CONTEXT:
- Document: ${chunk.documentName}
- Section: ${chunk.metadata.sectionHeading}
- Page: ${chunk.metadata.pageNumber}

Return ONLY a JSON array. Each entity must have:
{
  "text": "exact text from document",
  "type": "PERSON|ORGANIZATION|LOCATION|CONCEPT|DATE|NUMBER|EVENT",
  "context": "brief explanation or description",
  "confidence": 0.0-1.0
}

Example:
[
  {
    "text": "Albert Einstein",
    "type": "PERSON",
    "context": "Physicist who developed the theory of relativity",
    "confidence": 0.98
  },
  {
    "text": "General Relativity",
    "type": "CONCEPT",
    "context": "Theory of gravitation published in 1915",
    "confidence": 0.95
  }
]

Return empty array [] if no entities found.''';

    for (var attempt = 0; attempt < _maxRetries; attempt++) {
      try {
        final response = await _model.generateContent([Content.text(prompt)]);

        if (response.text == null || response.text!.trim().isEmpty) {
          return [];
        }

        // Extract JSON from response (may have markdown formatting)
        final jsonText = _extractJson(response.text!);
        final data = jsonDecode(jsonText);

        if (data is! List) {
          print('   ⚠️  Invalid response format for chunk ${chunk.id}');
          return [];
        }

        // Parse entities
        final entities = <Entity>[];
        for (final item in data) {
          if (item is! Map<String, dynamic>) continue;

          try {
            final entity = Entity(
              text: item['text'] as String,
              type: _parseEntityType(item['type'] as String),
              context: item['context'] as String,
              confidence: (item['confidence'] as num).toDouble(),
              sourceChunk: chunk.id,
              sourceDocument: chunk.documentName,
              sourcePage: chunk.metadata.pageNumber,
              sourceSection: chunk.metadata.sectionHeading,
            );

            // Filter by confidence threshold
            if (entity.confidence >= _minEntityConfidence) {
              entities.add(entity);
            }
          } catch (e) {
            print('   ⚠️  Failed to parse entity: $e');
            continue;
          }
        }

        return entities;
      } catch (e) {
        if (attempt < _maxRetries - 1) {
          print(
              '   ⚠️  Retry ${attempt + 1}/$_maxRetries for chunk ${chunk.id}');
          await Future.delayed(_retryDelay * (attempt + 1));
          continue;
        }

        print('   ❌ Failed to extract entities from chunk ${chunk.id}: $e');
        return [];
      }
    }

    return [];
  }

  /// Build knowledge graph from entities
  ///
  /// Creates nodes for each entity and edges representing relationships.
  Future<KnowledgeGraph> buildKnowledgeGraph({
    required List<Entity> entities,
    required List<DocumentChunk> chunks,
    void Function(int processed, int total)? onProgress,
  }) async {
    print('\n🕸️  Building knowledge graph from ${entities.length} entities');

    final startTime = DateTime.now();
    final graph = KnowledgeGraph();

    // Step 1: Add all entities as nodes
    for (final entity in entities) {
      graph.addNode(KnowledgeNode(
        id: entity.id,
        text: entity.text,
        type: entity.type,
        context: entity.context,
        confidence: entity.confidence,
        sources: [
          EntitySource(
            document: entity.sourceDocument,
            page: entity.sourcePage,
            section: entity.sourceSection,
            chunk: entity.sourceChunk,
          ),
        ],
      ));
    }

    print('   Added ${graph.nodes.length} nodes');

    // Step 2: Extract relationships between entities
    final relationships = await _extractRelationships(
      entities: entities,
      chunks: chunks,
      onProgress: onProgress,
    );

    // Step 3: Add relationships as edges
    for (final relationship in relationships) {
      graph.addEdge(KnowledgeEdge(
        from: relationship.fromEntityId,
        to: relationship.toEntityId,
        type: relationship.type,
        description: relationship.description,
        confidence: relationship.confidence,
        source: relationship.source,
      ));
    }

    final duration = DateTime.now().difference(startTime);

    print('   ✅ Knowledge graph complete in ${duration.inSeconds}s');
    print('   Nodes: ${graph.nodes.length}');
    print('   Edges: ${graph.edges.length}');

    return graph;
  }

  /// Extract relationships between entities
  Future<List<EntityRelationship>> _extractRelationships({
    required List<Entity> entities,
    required List<DocumentChunk> chunks,
    void Function(int processed, int total)? onProgress,
  }) async {
    print('   Extracting relationships...');

    final relationships = <EntityRelationship>[];
    var processed = 0;

    // Group entities by chunk for context
    final entitiesByChunk = <String, List<Entity>>{};
    for (final entity in entities) {
      entitiesByChunk.putIfAbsent(entity.sourceChunk, () => []).add(entity);
    }

    // Extract relationships from each chunk
    for (final entry in entitiesByChunk.entries) {
      final chunkId = entry.key;
      final chunkEntities = entry.value;

      if (chunkEntities.length < 2) {
        processed++;
        onProgress?.call(processed, entitiesByChunk.length);
        continue; // Need at least 2 entities for relationships
      }

      // Find the chunk
      final chunk = chunks.firstWhere(
        (c) => c.id == chunkId,
        orElse: () => chunks.first,
      );

      try {
        final chunkRelationships = await _extractRelationshipsFromChunk(
          entities: chunkEntities,
          chunk: chunk,
        );

        relationships.addAll(chunkRelationships);

        processed++;
        onProgress?.call(processed, entitiesByChunk.length);

        // Small delay
        if (processed < entitiesByChunk.length) {
          await Future.delayed(const Duration(milliseconds: 200));
        }
      } catch (e) {
        print('   ⚠️  Failed to extract relationships from chunk $chunkId: $e');
        continue;
      }
    }

    print('   Found ${relationships.length} relationships');
    return relationships;
  }

  /// Extract relationships from a single chunk
  Future<List<EntityRelationship>> _extractRelationshipsFromChunk({
    required List<Entity> entities,
    required DocumentChunk chunk,
  }) async {
    final entityList =
        entities.map((e) => '- ${e.text} (${e.type.name})').join('\n');

    final prompt =
        '''Analyze the relationships between these entities based on the text.

ENTITIES:
$entityList

TEXT:
"""
${chunk.text}
"""

Identify relationships between entities. Relationship types:
- CREATED_BY: X created/founded/invented Y
- WORKS_AT: Person works at/for organization
- LOCATED_IN: X is located in Y
- PART_OF: X is part of/belongs to Y
- CAUSES: X causes/leads to Y
- RELATED_TO: General relationship
- OPPOSES: X opposes/contradicts Y
- SUPPORTS: X supports/agrees with Y
- OCCURS_AT: Event occurs at time/place

Return ONLY a JSON array:
[
  {
    "from": "exact entity text",
    "to": "exact entity text",
    "type": "relationship type",
    "description": "brief explanation",
    "confidence": 0.0-1.0
  }
]

Return empty array [] if no clear relationships.''';

    try {
      final response = await _model.generateContent([Content.text(prompt)]);

      if (response.text == null || response.text!.trim().isEmpty) {
        return [];
      }

      final jsonText = _extractJson(response.text!);
      final data = jsonDecode(jsonText);

      if (data is! List) return [];

      final relationships = <EntityRelationship>[];

      for (final item in data) {
        if (item is! Map<String, dynamic>) continue;

        try {
          // Find matching entities
          final fromEntity = entities.firstWhere(
            (e) => e.text == item['from'],
            orElse: () => entities.first,
          );
          final toEntity = entities.firstWhere(
            (e) => e.text == item['to'],
            orElse: () => entities.first,
          );

          final confidence = (item['confidence'] as num).toDouble();

          // Filter by confidence
          if (confidence < _minRelationshipConfidence) continue;

          relationships.add(EntityRelationship(
            fromEntityId: fromEntity.id,
            toEntityId: toEntity.id,
            type: item['type'] as String,
            description: item['description'] as String,
            confidence: confidence,
            source: EntitySource(
              document: chunk.documentName,
              page: chunk.metadata.pageNumber,
              section: chunk.metadata.sectionHeading,
              chunk: chunk.id,
            ),
          ));
        } catch (e) {
          continue;
        }
      }

      return relationships;
    } catch (e) {
      return [];
    }
  }

  /// Extract facts with citations
  ///
  /// Returns verifiable facts with source attribution.
  Future<List<Fact>> extractFacts({
    required List<DocumentChunk> chunks,
    void Function(int processed, int total)? onProgress,
  }) async {
    print('\n📝 Extracting facts from ${chunks.length} chunks');

    final startTime = DateTime.now();
    final allFacts = <Fact>[];
    var processed = 0;

    // Process in batches
    for (var i = 0; i < chunks.length; i += _batchSize) {
      final batch = chunks.skip(i).take(_batchSize).toList();

      try {
        final batchFacts = await Future.wait(
          batch.map((chunk) => _extractFactsFromChunk(chunk)),
        );

        for (final facts in batchFacts) {
          allFacts.addAll(facts);
        }

        processed += batch.length;
        onProgress?.call(processed, chunks.length);

        print(
            '   Processed batch ${(i / _batchSize).ceil() + 1}/${(chunks.length / _batchSize).ceil()} '
            '(${allFacts.length} facts found)');

        if (i + _batchSize < chunks.length) {
          await Future.delayed(const Duration(milliseconds: 200));
        }
      } catch (e) {
        print('   ⚠️  Batch failed: $e');
        continue;
      }
    }

    final duration = DateTime.now().difference(startTime);

    print('   ✅ Extracted ${allFacts.length} facts in ${duration.inSeconds}s');

    return allFacts;
  }

  /// Extract facts from a single chunk
  Future<List<Fact>> _extractFactsFromChunk(DocumentChunk chunk) async {
    final prompt =
        '''Extract verifiable facts from this text. Focus on objective, factual statements.

TEXT:
"""
${chunk.text}
"""

CONTEXT:
- Document: ${chunk.documentName}
- Section: ${chunk.metadata.sectionHeading}
- Page: ${chunk.metadata.pageNumber}

Extract facts that are:
- Verifiable (can be checked)
- Specific (not vague)
- Objective (not opinions)
- Important (meaningful)

Return ONLY a JSON array:
[
  {
    "claim": "the factual statement",
    "evidence": "supporting text from document",
    "confidence": 0.0-1.0,
    "category": "definition|statistic|relationship|historical|technical"
  }
]

Example:
[
  {
    "claim": "The speed of light in vacuum is 299,792,458 meters per second",
    "evidence": "Einstein's theory states that light travels at 299,792,458 m/s",
    "confidence": 0.99,
    "category": "statistic"
  }
]

Return empty array [] if no facts found.''';

    try {
      final response = await _model.generateContent([Content.text(prompt)]);

      if (response.text == null || response.text!.trim().isEmpty) {
        return [];
      }

      final jsonText = _extractJson(response.text!);
      final data = jsonDecode(jsonText);

      if (data is! List) return [];

      final facts = <Fact>[];

      for (final item in data) {
        if (item is! Map<String, dynamic>) continue;

        try {
          final confidence = (item['confidence'] as num).toDouble();

          // Filter by confidence
          if (confidence < _minFactConfidence) continue;

          facts.add(Fact(
            claim: item['claim'] as String,
            evidence: item['evidence'] as String,
            confidence: confidence,
            category: item['category'] as String,
            source: EntitySource(
              document: chunk.documentName,
              page: chunk.metadata.pageNumber,
              section: chunk.metadata.sectionHeading,
              chunk: chunk.id,
            ),
          ));
        } catch (e) {
          continue;
        }
      }

      return facts;
    } catch (e) {
      return [];
    }
  }

  /// Deduplicate entities (merge similar ones)
  List<Entity> _deduplicateEntities(List<Entity> entities) {
    final unique = <String, Entity>{};

    for (final entity in entities) {
      final key = '${entity.text.toLowerCase()}_${entity.type.name}';

      if (unique.containsKey(key)) {
        // Merge with existing (keep higher confidence)
        if (entity.confidence > unique[key]!.confidence) {
          unique[key] = entity;
        }
      } else {
        unique[key] = entity;
      }
    }

    return unique.values.toList()
      ..sort((a, b) => b.confidence.compareTo(a.confidence));
  }

  /// Count entity types
  Map<EntityType, int> _countEntityTypes(List<Entity> entities) {
    final counts = <EntityType, int>{};
    for (final entity in entities) {
      counts[entity.type] = (counts[entity.type] ?? 0) + 1;
    }
    return counts;
  }

  /// Parse entity type from string
  EntityType _parseEntityType(String type) {
    switch (type.toUpperCase()) {
      case 'PERSON':
        return EntityType.person;
      case 'ORGANIZATION':
        return EntityType.organization;
      case 'LOCATION':
        return EntityType.location;
      case 'CONCEPT':
        return EntityType.concept;
      case 'DATE':
        return EntityType.date;
      case 'NUMBER':
        return EntityType.number;
      case 'EVENT':
        return EntityType.event;
      default:
        return EntityType.concept;
    }
  }

  /// Extract JSON from markdown-formatted response
  String _extractJson(String text) {
    // Remove markdown code blocks
    text = text.trim();
    if (text.startsWith('```json')) {
      text = text.substring(7);
    } else if (text.startsWith('```')) {
      text = text.substring(3);
    }
    if (text.endsWith('```')) {
      text = text.substring(0, text.length - 3);
    }
    return text.trim();
  }
}

/// Entity types
enum EntityType {
  person,
  organization,
  location,
  concept,
  date,
  number,
  event,
}

/// Named entity
class Entity {
  final String id;
  final String text;
  final EntityType type;
  final String context;
  final double confidence;
  final String sourceChunk;
  final String sourceDocument;
  final int sourcePage;
  final String sourceSection;

  Entity({
    String? id,
    required this.text,
    required this.type,
    required this.context,
    required this.confidence,
    required this.sourceChunk,
    required this.sourceDocument,
    required this.sourcePage,
    required this.sourceSection,
  }) : id = id ?? _generateId(text, type);

  static String _generateId(String text, EntityType type) {
    return '${type.name}_${text.toLowerCase().replaceAll(RegExp(r'\s+'), '_')}';
  }

  @override
  String toString() {
    return 'Entity(text: $text, type: ${type.name}, confidence: ${confidence.toStringAsFixed(2)})';
  }
}

/// Entity source (for citations)
class EntitySource {
  final String document;
  final int page;
  final String section;
  final String chunk;

  const EntitySource({
    required this.document,
    required this.page,
    required this.section,
    required this.chunk,
  });

  @override
  String toString() {
    return '[Source: $document, $section, Page $page]';
  }
}

/// Entity relationship
class EntityRelationship {
  final String fromEntityId;
  final String toEntityId;
  final String type;
  final String description;
  final double confidence;
  final EntitySource source;

  const EntityRelationship({
    required this.fromEntityId,
    required this.toEntityId,
    required this.type,
    required this.description,
    required this.confidence,
    required this.source,
  });
}

/// Extracted fact with citation
class Fact {
  final String claim;
  final String evidence;
  final double confidence;
  final String category;
  final EntitySource source;

  const Fact({
    required this.claim,
    required this.evidence,
    required this.confidence,
    required this.category,
    required this.source,
  });

  @override
  String toString() {
    return 'Fact: $claim (confidence: ${confidence.toStringAsFixed(2)}) $source';
  }
}

/// Knowledge graph
class KnowledgeGraph {
  final Map<String, KnowledgeNode> _nodes = {};
  final List<KnowledgeEdge> _edges = [];

  List<KnowledgeNode> get nodes => _nodes.values.toList();
  List<KnowledgeEdge> get edges => _edges;

  void addNode(KnowledgeNode node) {
    if (_nodes.containsKey(node.id)) {
      // Merge sources
      _nodes[node.id]!.sources.addAll(node.sources);
    } else {
      _nodes[node.id] = node;
    }
  }

  void addEdge(KnowledgeEdge edge) {
    _edges.add(edge);
  }

  /// Get node by ID
  KnowledgeNode? getNode(String id) => _nodes[id];

  /// Get all edges from a node
  List<KnowledgeEdge> getEdgesFrom(String nodeId) {
    return _edges.where((e) => e.from == nodeId).toList();
  }

  /// Get all edges to a node
  List<KnowledgeEdge> getEdgesTo(String nodeId) {
    return _edges.where((e) => e.to == nodeId).toList();
  }

  /// Get connected nodes
  List<KnowledgeNode> getConnectedNodes(String nodeId) {
    final connectedIds = <String>{};

    for (final edge in _edges) {
      if (edge.from == nodeId) connectedIds.add(edge.to);
      if (edge.to == nodeId) connectedIds.add(edge.from);
    }

    return connectedIds
        .map((id) => _nodes[id])
        .whereType<KnowledgeNode>()
        .toList();
  }

  @override
  String toString() {
    return 'KnowledgeGraph(nodes: ${_nodes.length}, edges: ${_edges.length})';
  }
}

/// Knowledge graph node
class KnowledgeNode {
  final String id;
  final String text;
  final EntityType type;
  final String context;
  final double confidence;
  final List<EntitySource> sources;

  KnowledgeNode({
    required this.id,
    required this.text,
    required this.type,
    required this.context,
    required this.confidence,
    required this.sources,
  });

  @override
  String toString() {
    return 'Node(id: $id, text: $text, type: ${type.name})';
  }
}

/// Knowledge graph edge
class KnowledgeEdge {
  final String from;
  final String to;
  final String type;
  final String description;
  final double confidence;
  final EntitySource source;

  const KnowledgeEdge({
    required this.from,
    required this.to,
    required this.type,
    required this.description,
    required this.confidence,
    required this.source,
  });

  @override
  String toString() {
    return 'Edge($from --[$type]--> $to)';
  }
}
