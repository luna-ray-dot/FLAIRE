import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/logger.dart';
import '../../config/ai_config.dart';

/// Safety Service
/// Handles content moderation, quality scoring, and plagiarism detection
class SafetyService {
  factory SafetyService() => _instance;
  SafetyService._internal();
  static final SafetyService _instance = SafetyService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Plagiarism thresholds
  static const double _plagiarismThresholdHigh =
      0.85; // >85% similarity = plagiarized
  static const double _plagiarismThresholdMedium = 0.70; // 70-85% = suspicious

  /// Check content safety using OpenAI Moderation API
  Future<Map<String, dynamic>> checkContentSafety({
    required String title,
    required String description,
  }) async {
    try {
      final String combined = '$title\n\n$description';

      // Call OpenAI Moderation API
      final response = await http.post(
        Uri.parse('${AIConfig.openAIBaseUrl}/moderations'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${AIConfig.openAIKey}',
        },
        body: jsonEncode({
          'input': combined,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final result = data['results'][0];

        final bool isFlagged = result['flagged'] ?? false;
        final categories = result['categories'] as Map<String, dynamic>;
        final categoryScores =
            result['category_scores'] as Map<String, dynamic>;

        // Get the most concerning category
        String? flaggedCategory;
        double maxScore = 0.0;

        categories.forEach((key, value) {
          if (value == true) {
            final score = categoryScores[key] as double;
            if (score > maxScore) {
              maxScore = score;
              flaggedCategory = key;
            }
          }
        });

        return {
          'isSafe': !isFlagged,
          'reason': isFlagged ? 'Flagged for: $flaggedCategory' : '',
          'confidence': maxScore,
          'categories': categories,
          'categoryScores': categoryScores,
        };
      } else {
        Logger.error('OpenAI Moderation API error: ${response.statusCode}');
        // Fallback to basic check
        return _basicSafetyCheck(combined);
      }
    } catch (e) {
      Logger.error('Error checking content safety: $e');
      // Fallback to basic check
      return _basicSafetyCheck('$title $description');
    }
  }

  /// Basic safety check (fallback)
  Map<String, dynamic> _basicSafetyCheck(String content) {
    final String combined = content.toLowerCase();

    // Basic profanity/spam detection
    final List<String> bannedWords = [
      'spam',
      'scam',
      'illegal',
      'hack',
      'crack',
      'pirated',
      'stolen',
      'cheat',
      'fraud',
      'fake'
    ];
    bool hasBannedWords = bannedWords.any((word) => combined.contains(word));

    return {
      'isSafe': !hasBannedWords,
      'reason': hasBannedWords ? 'Contains inappropriate content' : '',
      'confidence': 0.7,
      'categories': {},
      'categoryScores': {},
    };
  }

  /// Detect plagiarism using text embeddings comparison
  Future<Map<String, dynamic>> checkPlagiarism({
    required String title,
    required String description,
    required String noteId,
  }) async {
    try {
      final String content = '$title\n$description';

      // Generate embedding for this content
      final embedding = await _generateEmbedding(content);
      if (embedding == null) {
        return {
          'isPlagiarized': false,
          'isSuspicious': false,
          'similarity': 0.0,
          'matchedNoteId': null,
          'confidence': 0.5,
          'embedding': null,
        };
      }

      // Get all existing note embeddings from Firestore
      final notesSnapshot = await _firestore
          .collection('marketplace_notes')
          .where('status', isEqualTo: 'published')
          .get();

      double maxSimilarity = 0.0;
      String? matchedNoteId;

      for (final doc in notesSnapshot.docs) {
        if (doc.id == noteId) continue; // Skip self

        final existingEmbedding = doc.data()['embedding'] as List<dynamic>?;
        if (existingEmbedding == null) continue;

        final similarity = _cosineSimilarity(
          embedding,
          existingEmbedding.map((e) => (e as num).toDouble()).toList(),
        );

        if (similarity > maxSimilarity) {
          maxSimilarity = similarity;
          matchedNoteId = doc.id;
        }
      }

      // Determine plagiarism status
      bool isPlagiarized = maxSimilarity >= _plagiarismThresholdHigh;
      bool isSuspicious = maxSimilarity >= _plagiarismThresholdMedium;

      return {
        'isPlagiarized': isPlagiarized,
        'isSuspicious': isSuspicious,
        'similarity': maxSimilarity,
        'matchedNoteId': matchedNoteId,
        'confidence': maxSimilarity,
        'embedding': embedding, // Store for future comparisons
      };
    } catch (e) {
      Logger.error('Error checking plagiarism: $e');
      return {
        'isPlagiarized': false,
        'isSuspicious': false,
        'similarity': 0.0,
        'matchedNoteId': null,
        'confidence': 0.0,
        'embedding': null,
      };
    }
  }

  /// Generate text embedding using OpenAI Embeddings API
  Future<List<double>?> _generateEmbedding(String text) async {
    try {
      final response = await http.post(
        Uri.parse('${AIConfig.openAIBaseUrl}/embeddings'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${AIConfig.openAIKey}',
        },
        body: jsonEncode({
          'input': text,
          'model': 'text-embedding-3-small', // Cheaper and faster
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final embedding = data['data'][0]['embedding'] as List<dynamic>;
        return embedding.map((e) => (e as num).toDouble()).toList();
      } else {
        Logger.error('OpenAI Embeddings API error: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      Logger.error('Error generating embedding: $e');
      return null;
    }
  }

  /// Calculate cosine similarity between two vectors
  double _cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length) return 0.0;

    double dotProduct = 0.0;
    double normA = 0.0;
    double normB = 0.0;

    for (int i = 0; i < a.length; i++) {
      dotProduct += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }

    if (normA == 0.0 || normB == 0.0) return 0.0;

    return dotProduct / (sqrt(normA) * sqrt(normB));
  }

  /// Calculate quality score for a note using AI
  /// Returns a score between 0.0 (poor) and 1.0 (excellent)
  Future<Map<String, dynamic>> calculateQualityScore({
    required String title,
    required String description,
    required String fileContent,
  }) async {
    try {
      // Use GPT-4o-mini for cost-effective quality analysis
      final response = await http.post(
        Uri.parse('${AIConfig.openAIBaseUrl}/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${AIConfig.openAIKey}',
        },
        body: jsonEncode({
          'model': 'gpt-4o-mini',
          'messages': [
            {
              'role': 'system',
              'content': '''You are a quality assessor for educational notes. 
Evaluate the following note and provide scores (0.0 to 1.0) for:
1. completeness - How complete and thorough is the content?
2. clarity - How clear and well-organized is the content?
3. educationalValue - How valuable is this for learning?
4. uniqueness - How original and unique is the perspective?

Respond ONLY with a JSON object like:
{"completeness": 0.8, "clarity": 0.9, "educationalValue": 0.85, "uniqueness": 0.7}'''
            },
            {
              'role': 'user',
              'content': '''Title: $title

Description: $description

Content preview: ${fileContent.substring(0, fileContent.length > 500 ? 500 : fileContent.length)}'''
            }
          ],
          'temperature': 0.3,
          'max_tokens': 150,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices'][0]['message']['content'];

        // Parse JSON response
        try {
          final scores = jsonDecode(content.trim()) as Map<String, dynamic>;

          double completeness = (scores['completeness'] ?? 0.5).toDouble();
          double clarity = (scores['clarity'] ?? 0.5).toDouble();
          double educationalValue =
              (scores['educationalValue'] ?? 0.5).toDouble();
          double uniqueness = (scores['uniqueness'] ?? 0.5).toDouble();

          double overallScore =
              (completeness + clarity + educationalValue + uniqueness) / 4.0;

          return {
            'overallScore': overallScore,
            'completeness': completeness,
            'clarity': clarity,
            'educationalValue': educationalValue,
            'uniqueness': uniqueness,
          };
        } catch (e) {
          Logger.error('Error parsing AI quality response: $e');
          return _calculateBasicQuality(title, description, fileContent);
        }
      } else {
        Logger.error('OpenAI Quality API error: ${response.statusCode}');
        // Fallback to basic calculation
        return _calculateBasicQuality(title, description, fileContent);
      }
    } catch (e) {
      Logger.error('Error calculating quality score: $e');
      return _calculateBasicQuality(title, description, fileContent);
    }
  }

  /// Basic quality calculation (fallback)
  Map<String, dynamic> _calculateBasicQuality(
    String title,
    String description,
    String fileContent,
  ) {
    double completeness =
        _calculateCompleteness(title, description, fileContent);
    double clarity = _calculateClarity(title, description);
    double educationalValue = 0.7; // Default
    double uniqueness = 0.8; // Default

    double overallScore =
        (completeness + clarity + educationalValue + uniqueness) / 4.0;

    return {
      'overallScore': overallScore,
      'completeness': completeness,
      'clarity': clarity,
      'educationalValue': educationalValue,
      'uniqueness': uniqueness,
    };
  }

  /// Calculate completeness score
  double _calculateCompleteness(
      String title, String description, String fileContent) {
    double score = 0.0;

    if (title.isNotEmpty && title.length >= 10) score += 0.25;
    if (description.isNotEmpty && description.length >= 50) score += 0.25;
    if (fileContent.isNotEmpty && fileContent.length >= 100) score += 0.5;

    return score.clamp(0.0, 1.0);
  }

  /// Calculate clarity score
  double _calculateClarity(String title, String description) {
    double score = 0.0;

    // Title quality
    if (title.length >= 10 && title.length <= 100) score += 0.3;
    if (!title.contains(RegExp(r'[!?]{2,}'))) {
      score += 0.2; // No excessive punctuation
    }

    // Description quality
    if (description.length >= 50 && description.length <= 500) score += 0.3;
    if (description.split(' ').length >= 10) score += 0.2; // At least 10 words

    return score.clamp(0.0, 1.0);
  }
}
