import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;

/// AI-powered accessibility service specifically for diagram content
///
/// Complements the general AccessibilityService with diagram-specific features:
/// - AI vision analysis using Gemini Vision API
/// - Alt text generation for diagrams
/// - Detailed audio descriptions
/// - Semantic element labeling
/// - Educational context extraction
///
/// Philosophy: All features work in background, integrated seamlessly
/// Compliance: WCAG 2.1 AA, ADA, Section 508
class DiagramAccessibilityService {
  final FirebaseFirestore _firestore;
  final Box<dynamic>? _cache;
  final String _geminiApiKey;

  // In-memory cache for quick access
  final Map<String, DiagramAccessibilityData> _memoryCache = {};

  // Stream controller for accessibility updates
  final _accessibilityController =
      StreamController<DiagramAccessibilityData>.broadcast();

  DiagramAccessibilityService({
    required FirebaseFirestore firestore,
    Box<dynamic>? cache,
    required String geminiApiKey,
  })  : _firestore = firestore,
        _cache = cache,
        _geminiApiKey = geminiApiKey;

  /// Stream of accessibility data updates
  Stream<DiagramAccessibilityData> get accessibilityStream =>
      _accessibilityController.stream;

  /// Generate comprehensive accessibility data for a diagram
  ///
  /// Runs in background after diagram generation
  /// Uses Gemini Vision API to analyze diagram content
  /// Generates alt text, audio description, and semantic labels
  Future<DiagramAccessibilityData> generateAccessibilityData({
    required String prompt,
    required String base64ImageData,
    required String subject,
    required String topic,
    String? diagramType,
    int? userAge,
  }) async {
    try {
      // Check cache first
      final cacheKey = _getCacheKey(prompt, subject, topic);

      // Check memory cache
      if (_memoryCache.containsKey(cacheKey)) {
        debugPrint('✅ Diagram accessibility data found in memory cache');
        return _memoryCache[cacheKey]!;
      }

      // Check Hive cache
      if (_cache != null) {
        final cached = _cache!.get(cacheKey);
        if (cached != null) {
          debugPrint('✅ Diagram accessibility data found in Hive cache');
          final data = DiagramAccessibilityData.fromJson(
              Map<String, dynamic>.from(cached));
          _memoryCache[cacheKey] = data;
          return data;
        }
      }

      // Check Firestore
      final firestoreData = await _getFromFirestore(cacheKey);
      if (firestoreData != null) {
        debugPrint('✅ Diagram accessibility data found in Firestore');
        _memoryCache[cacheKey] = firestoreData;
        if (_cache != null) {
          await _cache!.put(cacheKey, firestoreData.toJson());
        }
        return firestoreData;
      }

      // Generate using AI vision
      debugPrint('🤖 Generating diagram accessibility data with AI...');
      final data = await _generateWithAI(
        prompt: prompt,
        base64ImageData: base64ImageData,
        subject: subject,
        topic: topic,
        diagramType: diagramType,
        userAge: userAge,
      );

      // Cache the result
      _memoryCache[cacheKey] = data;
      if (_cache != null) {
        await _cache!.put(cacheKey, data.toJson());
      }

      // Save to Firestore for persistence
      await _saveToFirestore(data, cacheKey);

      // Broadcast update
      _accessibilityController.add(data);

      debugPrint('✅ Diagram accessibility data generated and cached');
      return data;
    } catch (e) {
      debugPrint('❌ Error generating diagram accessibility data: $e');

      // Return fallback data
      return _generateFallbackData(
        prompt: prompt,
        subject: subject,
        topic: topic,
        diagramType: diagramType,
      );
    }
  }

  /// Generate accessibility data using Gemini Vision API
  Future<DiagramAccessibilityData> _generateWithAI({
    required String prompt,
    required String base64ImageData,
    required String subject,
    required String topic,
    String? diagramType,
    int? userAge,
  }) async {
    // Prepare vision analysis prompt
    final analysisPrompt = _buildAnalysisPrompt(
      prompt: prompt,
      subject: subject,
      topic: topic,
      diagramType: diagramType,
      userAge: userAge,
    );

    // Call Gemini Vision API
    final response = await _callGeminiVision(
      imageData: base64ImageData,
      prompt: analysisPrompt,
    );

    // Parse AI response
    return _parseAIResponse(response, prompt, subject, topic, diagramType);
  }

  /// Build comprehensive analysis prompt for AI
  String _buildAnalysisPrompt({
    required String prompt,
    required String subject,
    required String topic,
    String? diagramType,
    int? userAge,
  }) {
    final buffer = StringBuffer();

    buffer.writeln(
        'Analyze this educational diagram and provide comprehensive accessibility information.');
    buffer.writeln('');
    buffer.writeln('CONTEXT:');
    buffer.writeln('• Subject: $subject');
    buffer.writeln('• Topic: $topic');
    if (diagramType != null) {
      buffer.writeln('• Diagram Type: $diagramType');
    }
    if (userAge != null) {
      buffer.writeln(
          '• Student Age: $userAge years (adjust language complexity accordingly)');
    }
    buffer.writeln('• Original Prompt: $prompt');
    buffer.writeln('');
    buffer.writeln('REQUIRED OUTPUT (valid JSON format):');
    buffer.writeln('{');
    buffer.writeln(
        '  "altText": "Brief description for screen readers (1-2 sentences, max 125 chars)",');
    buffer.writeln(
        '  "longDescription": "Detailed description of visual content (3-5 sentences)",');
    buffer.writeln(
        '  "audioDescription": "Natural narration for text-to-speech (conversational tone)",');
    buffer.writeln('  "semanticLabels": ["element1", "element2", "element3"],');
    buffer.writeln(
        '  "structureDescription": "Describe visual layout and structure",');
    buffer.writeln(
        '  "keyRelationships": "Describe how elements connect and relate",');
    buffer.writeln(
        '  "educationalContext": "What this diagram teaches and why it matters"');
    buffer.writeln('}');
    buffer.writeln('');
    buffer.writeln('GUIDELINES:');
    buffer.writeln('• Use clear, simple language');
    buffer.writeln('• Be specific about visual elements');
    buffer.writeln('• Describe colors, shapes, and spatial relationships');
    buffer.writeln('• Include all text visible in diagram');
    buffer.writeln('• Focus on educational value');

    return buffer.toString();
  }

  /// Call Gemini Vision API
  Future<Map<String, dynamic>> _callGeminiVision({
    required String imageData,
    required String prompt,
  }) async {
    try {
      final url = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$_geminiApiKey');

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt},
                {
                  'inline_data': {
                    'mime_type': 'image/png',
                    'data': imageData,
                  }
                },
              ],
            }
          ],
          'generationConfig': {
            'temperature': 0.4,
            'topK': 32,
            'topP': 1,
            'maxOutputTokens': 2048,
          },
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception(
            'Gemini Vision API error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error calling Gemini Vision API: $e');
      rethrow;
    }
  }

  /// Parse AI response into DiagramAccessibilityData
  DiagramAccessibilityData _parseAIResponse(
    Map<String, dynamic> response,
    String prompt,
    String subject,
    String topic,
    String? diagramType,
  ) {
    try {
      final candidates = response['candidates'] as List;
      if (candidates.isEmpty) {
        throw Exception('No candidates in AI response');
      }

      final content = candidates[0]['content'];
      final parts = content['parts'] as List;
      if (parts.isEmpty) {
        throw Exception('No parts in AI response');
      }

      final text = parts[0]['text'] as String;

      // Extract JSON from response (may have markdown formatting)
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(text);
      if (jsonMatch == null) {
        throw Exception('No JSON found in AI response');
      }

      final jsonText = jsonMatch.group(0)!;
      final aiData = jsonDecode(jsonText) as Map<String, dynamic>;

      return DiagramAccessibilityData(
        altText: aiData['altText'] as String,
        longDescription: aiData['longDescription'] as String,
        audioDescription: aiData['audioDescription'] as String,
        semanticLabels: List<String>.from(aiData['semanticLabels'] ?? []),
        structureDescription: aiData['structureDescription'] as String,
        keyRelationships: aiData['keyRelationships'] as String,
        educationalContext: aiData['educationalContext'] as String,
        diagramType: diagramType,
        subject: subject,
        topic: topic,
        generatedAt: DateTime.now(),
      );
    } catch (e) {
      debugPrint('❌ Error parsing AI response: $e');
      debugPrint('Response: $response');

      // Return fallback
      return _generateFallbackData(
        prompt: prompt,
        subject: subject,
        topic: topic,
        diagramType: diagramType,
      );
    }
  }

  /// Generate fallback accessibility data when AI fails
  DiagramAccessibilityData _generateFallbackData({
    required String prompt,
    required String subject,
    required String topic,
    String? diagramType,
  }) {
    return DiagramAccessibilityData(
      altText: 'Educational diagram: $prompt',
      longDescription:
          'This is an educational diagram about $topic in the subject of $subject. '
          'The diagram illustrates the key concepts and relationships related to $prompt.',
      audioDescription:
          'This educational diagram shows $topic concepts from $subject. '
          'The visual elements depict $prompt, helping students understand the material.',
      semanticLabels: [
        subject.toLowerCase(),
        topic.toLowerCase(),
        ..._extractKeywords(prompt),
      ],
      structureDescription:
          'Visual diagram with labeled components and connecting relationships',
      keyRelationships:
          'Elements are visually connected to show their relationships and interactions',
      educationalContext:
          'This diagram helps students understand $topic concepts in $subject by '
          'providing a clear visual representation of $prompt',
      diagramType: diagramType,
      subject: subject,
      topic: topic,
      generatedAt: DateTime.now(),
    );
  }

  /// Extract keywords from prompt for fallback semantic labels
  List<String> _extractKeywords(String text) {
    final words = text
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), '')
        .split(' ')
        .where((w) => w.length > 3)
        .toList();

    // Remove common words
    const commonWords = {
      'show',
      'with',
      'that',
      'this',
      'from',
      'about',
      'diagram'
    };
    return words.where((w) => !commonWords.contains(w)).take(5).toList();
  }

  /// Get accessibility data from cache/database
  Future<DiagramAccessibilityData?> getAccessibilityData({
    required String prompt,
    required String subject,
    required String topic,
  }) async {
    try {
      final cacheKey = _getCacheKey(prompt, subject, topic);

      // Check memory cache
      if (_memoryCache.containsKey(cacheKey)) {
        return _memoryCache[cacheKey];
      }

      // Check Hive cache
      if (_cache != null) {
        final cached = _cache!.get(cacheKey);
        if (cached != null) {
          final data = DiagramAccessibilityData.fromJson(
              Map<String, dynamic>.from(cached));
          _memoryCache[cacheKey] = data;
          return data;
        }
      }

      // Check Firestore
      final data = await _getFromFirestore(cacheKey);
      if (data != null) {
        _memoryCache[cacheKey] = data;
        if (_cache != null) {
          await _cache!.put(cacheKey, data.toJson());
        }
        return data;
      }

      return null;
    } catch (e) {
      debugPrint('❌ Error getting diagram accessibility data: $e');
      return null;
    }
  }

  /// Get accessibility data from Firestore
  Future<DiagramAccessibilityData?> _getFromFirestore(String cacheKey) async {
    try {
      final doc = await _firestore
          .collection('diagram_accessibility')
          .doc(cacheKey)
          .get();

      if (doc.exists && doc.data() != null) {
        return DiagramAccessibilityData.fromJson(doc.data()!);
      }

      return null;
    } catch (e) {
      debugPrint('❌ Error getting from Firestore: $e');
      return null;
    }
  }

  /// Save accessibility data to Firestore
  Future<void> _saveToFirestore(
    DiagramAccessibilityData data,
    String cacheKey,
  ) async {
    try {
      await _firestore
          .collection('diagram_accessibility')
          .doc(cacheKey)
          .set(data.toJson(), SetOptions(merge: true));
    } catch (e) {
      debugPrint('❌ Error saving to Firestore: $e');
    }
  }

  /// Get screen reader optimized text
  ///
  /// Returns text formatted specifically for screen readers
  /// Includes semantic markup and navigation hints
  String getScreenReaderText(DiagramAccessibilityData data) {
    final buffer = StringBuffer();

    // Role announcement
    buffer.writeln('Educational diagram.');
    buffer.writeln('');

    // Context
    buffer.writeln('Subject: ${data.subject}.');
    buffer.writeln('Topic: ${data.topic}.');

    if (data.diagramType != null) {
      buffer.writeln('Type: ${data.diagramType}.');
    }
    buffer.writeln('');

    // Main description (optimized for TTS)
    buffer.writeln(data.audioDescription);
    buffer.writeln('');

    // Semantic labels (as list)
    if (data.semanticLabels.isNotEmpty) {
      buffer.writeln('Key elements include:');
      for (final label in data.semanticLabels) {
        buffer.writeln('$label.');
      }
      buffer.writeln('');
    }

    // Structure and relationships
    buffer.writeln('Visual structure: ${data.structureDescription}');
    buffer.writeln('');
    buffer.writeln('Element relationships: ${data.keyRelationships}');
    buffer.writeln('');

    // Educational context
    buffer.writeln('Learning purpose: ${data.educationalContext}');

    return buffer.toString();
  }

  /// Generate cache key
  String _getCacheKey(String prompt, String subject, String topic) {
    final combined = '$prompt|$subject|$topic';
    // Create safe cache key
    return combined
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9|]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
  }

  /// Clear cached accessibility data
  Future<void> clearCache() async {
    _memoryCache.clear();
    if (_cache != null) {
      await _cache!.clear();
    }
    debugPrint('✅ Diagram accessibility cache cleared');
  }

  /// Get cache statistics
  Map<String, dynamic> getCacheStats() {
    return {
      'memoryCache': _memoryCache.length,
      'hiveCache': _cache?.length ?? 0,
    };
  }

  /// Dispose resources
  void dispose() {
    _accessibilityController.close();
    _memoryCache.clear();
  }
}

/// Accessibility data for a diagram
class DiagramAccessibilityData {
  final String altText; // Brief alt text (<125 chars) for img alt attribute
  final String longDescription; // Detailed description (3-5 sentences)
  final String audioDescription; // Optimized for text-to-speech (natural flow)
  final List<String> semanticLabels; // Key elements for semantic navigation
  final String structureDescription; // Visual structure and layout
  final String keyRelationships; // Relationships between elements
  final String educationalContext; // What it teaches and why it matters
  final String? diagramType;
  final String subject;
  final String topic;
  final DateTime generatedAt;

  DiagramAccessibilityData({
    required this.altText,
    required this.longDescription,
    required this.audioDescription,
    required this.semanticLabels,
    required this.structureDescription,
    required this.keyRelationships,
    required this.educationalContext,
    this.diagramType,
    required this.subject,
    required this.topic,
    required this.generatedAt,
  });

  Map<String, dynamic> toJson() => {
        'altText': altText,
        'longDescription': longDescription,
        'audioDescription': audioDescription,
        'semanticLabels': semanticLabels,
        'structureDescription': structureDescription,
        'keyRelationships': keyRelationships,
        'educationalContext': educationalContext,
        'diagramType': diagramType,
        'subject': subject,
        'topic': topic,
        'generatedAt': generatedAt.toIso8601String(),
      };

  factory DiagramAccessibilityData.fromJson(Map<String, dynamic> json) {
    return DiagramAccessibilityData(
      altText: json['altText'] as String,
      longDescription: json['longDescription'] as String,
      audioDescription: json['audioDescription'] as String,
      semanticLabels: List<String>.from(json['semanticLabels'] ?? []),
      structureDescription: json['structureDescription'] as String,
      keyRelationships: json['keyRelationships'] as String,
      educationalContext: json['educationalContext'] as String,
      diagramType: json['diagramType'] as String?,
      subject: json['subject'] as String,
      topic: json['topic'] as String,
      generatedAt: DateTime.parse(json['generatedAt'] as String),
    );
  }
}
