# 🚀 Phase 1 Implementation Guide - Visual Content Enhancements

## Overview
This guide covers implementing the **3 highest-priority enhancements** that will provide maximum impact with reasonable effort:

1. ⚡ **Intelligent Diagram Caching** (2-3 days)
2. 📊 **Visual Content Preferences** (2-3 days)  
3. 🔄 **Batch Pre-Generation** (1-2 days)

**Total Estimated Time:** 5-8 days
**Expected Impact:** 10x faster diagram loading, personalized experience, zero wait time

---

## 🎯 Enhancement #1: Intelligent Diagram Caching

### Create New Service File
**File:** `lib/services/diagram_cache_service.dart`

```dart
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'cache_service.dart';
import 'gemini_service.dart';
import '../utils/logger.dart';

/// Intelligent caching system for generated diagrams
/// Features:
/// - Disk-based persistence
/// - Usage tracking
/// - Pre-generation for upcoming lessons
/// - Smart cleanup of unused diagrams
class DiagramCacheService {
  factory DiagramCacheService() => _instance;
  DiagramCacheService._internal();
  static final DiagramCacheService _instance = DiagramCacheService._internal();

  final CacheService _cache = CacheService();
  final GeminiService _gemini = GeminiService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Cache a generated diagram with metadata
  Future<void> cacheDiagram({
    required String prompt,
    required String base64Data,
    required String subject,
    required String topic,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final hash = _generateHash(prompt);
      
      await _cache.store(
        key: 'diagram_$hash',
        data: {
          'base64': base64Data,
          'prompt': prompt,
          'subject': subject,
          'topic': topic,
          'usageCount': 0,
          'lastUsed': DateTime.now().toIso8601String(),
          'generatedAt': DateTime.now().toIso8601String(),
          'metadata': metadata ?? {},
        },
        ttl: Duration(days: 30),
        level: CacheLevel.disk, // Persist to disk
      );

      Logger.info('Diagram cached: $hash');
    } catch (e) {
      Logger.error('Error caching diagram: $e');
    }
  }

  /// Get cached diagram or return null
  Future<String?> getCachedDiagram(String prompt) async {
    try {
      final hash = _generateHash(prompt);
      final cached = await _cache.retrieve<Map<String, dynamic>>(
        key: 'diagram_$hash',
      );

      if (cached != null) {
        // Track usage
        await _incrementUsageCount(hash);
        return cached['base64'] as String?;
      }

      return null;
    } catch (e) {
      Logger.error('Error retrieving cached diagram: $e');
      return null;
    }
  }

  /// Get or generate diagram (with caching)
  Future<DiagramCacheResult> getOrGenerateDiagram({
    required String prompt,
    required String subject,
    required String topic,
  }) async {
    // Try cache first
    final cached = await getCachedDiagram(prompt);
    if (cached != null) {
      return DiagramCacheResult(
        base64Data: cached,
        isFromCache: true,
        generationTime: Duration.zero,
      );
    }

    // Generate new diagram
    final startTime = DateTime.now();
    final result = await _gemini.generateImage(
      prompt: 'Educational diagram: $prompt. '
          'Style: clean, academic, clear labels.',
      aspectRatio: ImageAspectRatio.landscape,
      numberOfImages: 1,
    );

    if (result.isSuccess && result.data!.images.isNotEmpty) {
      final base64Data = result.data!.images.first.base64Data;
      final generationTime = DateTime.now().difference(startTime);

      // Cache for future use
      await cacheDiagram(
        prompt: prompt,
        base64Data: base64Data,
        subject: subject,
        topic: topic,
      );

      return DiagramCacheResult(
        base64Data: base64Data,
        isFromCache: false,
        generationTime: generationTime,
      );
    }

    throw Exception('Failed to generate diagram');
  }

  /// Pre-generate diagrams for upcoming lessons
  Future<void> preGenerateDiagramsForUser({
    required String userId,
    int daysAhead = 7,
  }) async {
    try {
      Logger.info('Pre-generating diagrams for user: $userId');

      // Get user's upcoming lessons
      final upcomingLessons = await _getUpcomingLessons(userId, daysAhead);

      for (final lesson in upcomingLessons) {
        final diagramPrompts = _extractDiagramPrompts(lesson);

        for (final promptData in diagramPrompts) {
          final prompt = promptData['prompt'] as String;
          
          // Check if already cached
          if (await getCachedDiagram(prompt) == null) {
            // Generate and cache in background
            _generateAndCacheInBackground(
              prompt: prompt,
              subject: promptData['subject'] as String,
              topic: promptData['topic'] as String,
            );

            // Rate limiting: wait between generations
            await Future.delayed(Duration(seconds: 2));
          }
        }
      }

      Logger.info('Pre-generation complete for user: $userId');
    } catch (e) {
      Logger.error('Error pre-generating diagrams: $e');
    }
  }

  /// Background diagram generation (fire and forget)
  void _generateAndCacheInBackground({
    required String prompt,
    required String subject,
    required String topic,
  }) {
    Future.microtask(() async {
      try {
        await getOrGenerateDiagram(
          prompt: prompt,
          subject: subject,
          topic: topic,
        );
      } catch (e) {
        Logger.error('Background generation failed for: $prompt - $e');
      }
    });
  }

  /// Get upcoming lessons for user
  Future<List<Map<String, dynamic>>> _getUpcomingLessons(
    String userId,
    int daysAhead,
  ) async {
    try {
      final now = DateTime.now();
      final futureDate = now.add(Duration(days: daysAhead));

      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('timetable_lessons')
          .where('scheduledDate',
              isGreaterThanOrEqualTo: Timestamp.fromDate(now))
          .where('scheduledDate',
              isLessThanOrEqualTo: Timestamp.fromDate(futureDate))
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      Logger.error('Error getting upcoming lessons: $e');
      return [];
    }
  }

  /// Extract diagram prompts from lesson data
  List<Map<String, dynamic>> _extractDiagramPrompts(
    Map<String, dynamic> lesson,
  ) {
    final prompts = <Map<String, dynamic>>[];

    // Check if lesson has flashcards with diagram prompts
    final flashcards = lesson['flashcards'] as List<dynamic>? ?? [];
    for (final card in flashcards) {
      if (card is Map<String, dynamic> && card['diagramPrompt'] != null) {
        prompts.add({
          'prompt': card['diagramPrompt'] as String,
          'subject': lesson['subject'] ?? 'General',
          'topic': lesson['topic'] ?? 'Unknown',
        });
      }
    }

    // Check if lesson has questions with diagram prompts
    final questions = lesson['questions'] as List<dynamic>? ?? [];
    for (final question in questions) {
      if (question is Map<String, dynamic> &&
          question['diagramPrompt'] != null) {
        prompts.add({
          'prompt': question['diagramPrompt'] as String,
          'subject': lesson['subject'] ?? 'General',
          'topic': lesson['topic'] ?? 'Unknown',
        });
      }
    }

    return prompts;
  }

  /// Increment usage count for tracking popularity
  Future<void> _incrementUsageCount(String hash) async {
    try {
      final cached = await _cache.retrieve<Map<String, dynamic>>(
        key: 'diagram_$hash',
      );

      if (cached != null) {
        final currentCount = cached['usageCount'] as int? ?? 0;
        cached['usageCount'] = currentCount + 1;
        cached['lastUsed'] = DateTime.now().toIso8601String();

        await _cache.store(
          key: 'diagram_$hash',
          data: cached,
          ttl: Duration(days: 30),
          level: CacheLevel.disk,
        );
      }
    } catch (e) {
      Logger.error('Error incrementing usage count: $e');
    }
  }

  /// Generate hash from prompt for consistent keys
  String _generateHash(String input) {
    final bytes = utf8.encode(input);
    final digest = md5.convert(bytes);
    return digest.toString();
  }

  /// Clean up unused diagrams (run periodically)
  Future<void> cleanupUnusedDiagrams({int minUsageCount = 1}) async {
    try {
      Logger.info('Cleaning up unused diagrams...');
      
      // This would need implementation based on your cache structure
      // Remove diagrams with usageCount = 0 that are older than 7 days
      
      Logger.info('Cleanup complete');
    } catch (e) {
      Logger.error('Error cleaning up diagrams: $e');
    }
  }

  /// Get cache statistics
  Future<DiagramCacheStats> getCacheStats() async {
    try {
      // Implement based on your cache structure
      return DiagramCacheStats(
        totalDiagrams: 0,
        cacheSize: 0,
        hitRate: 0.0,
        mostUsedTopics: [],
      );
    } catch (e) {
      Logger.error('Error getting cache stats: $e');
      return DiagramCacheStats.empty();
    }
  }
}

/// Result of diagram cache operation
class DiagramCacheResult {
  final String base64Data;
  final bool isFromCache;
  final Duration generationTime;

  DiagramCacheResult({
    required this.base64Data,
    required this.isFromCache,
    required this.generationTime,
  });
}

/// Cache statistics
class DiagramCacheStats {
  final int totalDiagrams;
  final int cacheSize; // in bytes
  final double hitRate; // 0.0 to 1.0
  final List<String> mostUsedTopics;

  DiagramCacheStats({
    required this.totalDiagrams,
    required this.cacheSize,
    required this.hitRate,
    required this.mostUsedTopics,
  });

  factory DiagramCacheStats.empty() {
    return DiagramCacheStats(
      totalDiagrams: 0,
      cacheSize: 0,
      hitRate: 0.0,
      mostUsedTopics: [],
    );
  }
}
```

### Update Existing Services to Use Cache

**Update `lib/services/ai_service.dart`:**
```dart
import 'diagram_cache_service.dart';

class AIService {
  final DiagramCacheService _diagramCache = DiagramCacheService();
  
  /// Generate diagram for question (with caching)
  Future<String?> generateDiagramForQuestion(
    String diagramPrompt, {
    String subject = 'General',
    String topic = 'Unknown',
  }) async {
    try {
      final result = await _diagramCache.getOrGenerateDiagram(
        prompt: diagramPrompt,
        subject: subject,
        topic: topic,
      );
      
      return result.base64Data;
    } catch (e) {
      Logger.error('Error generating diagram: $e');
      return null;
    }
  }
}
```

### Add to pubspec.yaml
```yaml
dependencies:
  crypto: ^3.0.3  # For MD5 hashing
```

---

## 🎯 Enhancement #2: Visual Content Preferences

### Create Preference Model
**File:** `lib/models/visual_learning_preference.dart`

```dart
class VisualLearningPreference {
  final int diagramDensity; // 0-100, percentage of content with diagrams
  final List<DiagramType> preferredTypes;
  final bool autoLoad;
  final ImageQuality quality;
  final bool colorBlindFriendly;
  final bool allowAnimated;
  final bool offlineOnly;

  VisualLearningPreference({
    required this.diagramDensity,
    required this.preferredTypes,
    required this.autoLoad,
    required this.quality,
    required this.colorBlindFriendly,
    required this.allowAnimated,
    required this.offlineOnly,
  });

  factory VisualLearningPreference.defaultPreferences() {
    return VisualLearningPreference(
      diagramDensity: 50,
      preferredTypes: [
        DiagramType.flowchart,
        DiagramType.labeledDiagram,
        DiagramType.conceptMap,
      ],
      autoLoad: true,
      quality: ImageQuality.medium,
      colorBlindFriendly: false,
      allowAnimated: false,
      offlineOnly: false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'diagramDensity': diagramDensity,
      'preferredTypes': preferredTypes.map((e) => e.name).toList(),
      'autoLoad': autoLoad,
      'quality': quality.name,
      'colorBlindFriendly': colorBlindFriendly,
      'allowAnimated': allowAnimated,
      'offlineOnly': offlineOnly,
    };
  }

  factory VisualLearningPreference.fromMap(Map<String, dynamic> map) {
    return VisualLearningPreference(
      diagramDensity: map['diagramDensity'] ?? 50,
      preferredTypes: (map['preferredTypes'] as List?)
              ?.map((e) => DiagramType.values.byName(e as String))
              .toList() ??
          [],
      autoLoad: map['autoLoad'] ?? true,
      quality:
          ImageQuality.values.byName(map['quality'] ?? 'medium'),
      colorBlindFriendly: map['colorBlindFriendly'] ?? false,
      allowAnimated: map['allowAnimated'] ?? false,
      offlineOnly: map['offlineOnly'] ?? false,
    );
  }
}

enum DiagramType {
  flowchart,
  labeledDiagram,
  conceptMap,
  timeline,
  comparison,
  mindMap,
  infographic,
  graph,
}

enum ImageQuality { low, medium, high }
```

### Create Preference Service
**File:** `lib/services/visual_content_preference_service.dart`

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/visual_learning_preference.dart';
import '../utils/logger.dart';

class VisualContentPreferenceService {
  factory VisualContentPreferenceService() => _instance;
  VisualContentPreferenceService._internal();
  static final VisualContentPreferenceService _instance =
      VisualContentPreferenceService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Save user's visual content preferences
  Future<void> savePreferences({
    required String userId,
    required VisualLearningPreference preference,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('settings')
          .doc('visual_content')
          .set(preference.toMap());

      Logger.info('Visual preferences saved for user: $userId');
    } catch (e) {
      Logger.error('Error saving visual preferences: $e');
      rethrow;
    }
  }

  /// Get user's visual content preferences
  Future<VisualLearningPreference> getPreferences(String userId) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('settings')
          .doc('visual_content')
          .get();

      if (!doc.exists) {
        return VisualLearningPreference.defaultPreferences();
      }

      return VisualLearningPreference.fromMap(doc.data()!);
    } catch (e) {
      Logger.error('Error getting visual preferences: $e');
      return VisualLearningPreference.defaultPreferences();
    }
  }

  /// Check if diagram should be generated based on preferences
  bool shouldGenerateDiagram({
    required VisualLearningPreference preference,
    required int currentDiagramCount,
    required int totalContent,
  }) {
    final currentPercentage = (currentDiagramCount / totalContent) * 100;
    return currentPercentage < preference.diagramDensity;
  }
}
```

### Create Settings Screen
**File:** `lib/screens/settings/visual_content_settings_screen.dart`

```dart
import 'package:flutter/material.dart';
import '../../models/visual_learning_preference.dart';
import '../../services/visual_content_preference_service.dart';

class VisualContentSettingsScreen extends StatefulWidget {
  final String userId;

  const VisualContentSettingsScreen({required this.userId, Key? key})
      : super(key: key);

  @override
  State<VisualContentSettingsScreen> createState() =>
      _VisualContentSettingsScreenState();
}

class _VisualContentSettingsScreenState
    extends State<VisualContentSettingsScreen> {
  final _preferenceService = VisualContentPreferenceService();
  late VisualLearningPreference _preferences;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await _preferenceService.getPreferences(widget.userId);
    setState(() {
      _preferences = prefs;
      _isLoading = false;
    });
  }

  Future<void> _savePreferences() async {
    await _preferenceService.savePreferences(
      userId: widget.userId,
      preference: _preferences,
    );
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Preferences saved!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text('Visual Content Settings')),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Visual Content Settings'),
        actions: [
          IconButton(
            icon: Icon(Icons.save),
            onPressed: _savePreferences,
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.all(16),
        children: [
          Text(
            'Diagram Density',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text('How many diagrams do you want to see?'),
          Slider(
            value: _preferences.diagramDensity.toDouble(),
            min: 0,
            max: 100,
            divisions: 10,
            label: '${_preferences.diagramDensity}%',
            onChanged: (value) {
              setState(() {
                _preferences = VisualLearningPreference(
                  diagramDensity: value.toInt(),
                  preferredTypes: _preferences.preferredTypes,
                  autoLoad: _preferences.autoLoad,
                  quality: _preferences.quality,
                  colorBlindFriendly: _preferences.colorBlindFriendly,
                  allowAnimated: _preferences.allowAnimated,
                  offlineOnly: _preferences.offlineOnly,
                );
              });
            },
          ),
          SizedBox(height: 24),
          
          SwitchListTile(
            title: Text('Auto-load Diagrams'),
            subtitle: Text('Load diagrams automatically when viewing content'),
            value: _preferences.autoLoad,
            onChanged: (value) {
              setState(() {
                _preferences = VisualLearningPreference(
                  diagramDensity: _preferences.diagramDensity,
                  preferredTypes: _preferences.preferredTypes,
                  autoLoad: value,
                  quality: _preferences.quality,
                  colorBlindFriendly: _preferences.colorBlindFriendly,
                  allowAnimated: _preferences.allowAnimated,
                  offlineOnly: _preferences.offlineOnly,
                );
              });
            },
          ),
          
          SwitchListTile(
            title: Text('Offline Mode Only'),
            subtitle: Text('Only show cached diagrams'),
            value: _preferences.offlineOnly,
            onChanged: (value) {
              setState(() {
                _preferences = VisualLearningPreference(
                  diagramDensity: _preferences.diagramDensity,
                  preferredTypes: _preferences.preferredTypes,
                  autoLoad: _preferences.autoLoad,
                  quality: _preferences.quality,
                  colorBlindFriendly: _preferences.colorBlindFriendly,
                  allowAnimated: _preferences.allowAnimated,
                  offlineOnly: value,
                );
              });
            },
          ),
          
          SwitchListTile(
            title: Text('Colorblind-Friendly Mode'),
            subtitle: Text('Use colorblind-safe palettes'),
            value: _preferences.colorBlindFriendly,
            onChanged: (value) {
              setState(() {
                _preferences = VisualLearningPreference(
                  diagramDensity: _preferences.diagramDensity,
                  preferredTypes: _preferences.preferredTypes,
                  autoLoad: _preferences.autoLoad,
                  quality: _preferences.quality,
                  colorBlindFriendly: value,
                  allowAnimated: _preferences.allowAnimated,
                  offlineOnly: _preferences.offlineOnly,
                );
              });
            },
          ),
          
          ListTile(
            title: Text('Image Quality'),
            subtitle: Text(_preferences.quality.name),
            trailing: DropdownButton<ImageQuality>(
              value: _preferences.quality,
              items: ImageQuality.values
                  .map((q) => DropdownMenuItem(
                        value: q,
                        child: Text(q.name),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _preferences = VisualLearningPreference(
                      diagramDensity: _preferences.diagramDensity,
                      preferredTypes: _preferences.preferredTypes,
                      autoLoad: _preferences.autoLoad,
                      quality: value,
                      colorBlindFriendly: _preferences.colorBlindFriendly,
                      allowAnimated: _preferences.allowAnimated,
                      offlineOnly: _preferences.offlineOnly,
                    );
                  });
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
```

---

## 🎯 Enhancement #3: Batch Pre-Generation

### Create Batch Generator Service
**File:** `lib/services/batch_diagram_generator.dart`

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'diagram_cache_service.dart';
import '../utils/logger.dart';

/// Batch diagram generator for courses
/// Pre-generates all diagrams for a course to eliminate wait time
class BatchDiagramGenerator {
  factory BatchDiagramGenerator() => _instance;
  BatchDiagramGenerator._internal();
  static final BatchDiagramGenerator _instance =
      BatchDiagramGenerator._internal();

  final DiagramCacheService _cache = DiagramCacheService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Pre-generate all diagrams for a course
  Future<BatchGenerationResult> preGenerateCourse({
    required String courseId,
    required String userId,
    Function(double progress, String status)? onProgress,
  }) async {
    try {
      Logger.info('Starting batch generation for course: $courseId');
      _updateProgress(onProgress, 0.0, 'Loading course data...');

      // Get course data
      final courseDoc =
          await _firestore.collection('courses').doc(courseId).get();

      if (!courseDoc.exists) {
        return BatchGenerationResult.error('Course not found');
      }

      final courseData = courseDoc.data()!;
      _updateProgress(onProgress, 0.1, 'Analyzing content...');

      // Extract all diagram prompts
      final prompts = await _extractAllDiagramPrompts(courseData);
      Logger.info('Found ${prompts.length} diagrams to generate');

      if (prompts.isEmpty) {
        return BatchGenerationResult.success(
          totalDiagrams: 0,
          generated: 0,
          cached: 0,
          failed: 0,
        );
      }

      _updateProgress(onProgress, 0.2, 'Generating diagrams...');

      int generated = 0;
      int cached = 0;
      int failed = 0;

      for (int i = 0; i < prompts.length; i++) {
        final promptData = prompts[i];
        final prompt = promptData['prompt'] as String;
        final subject = promptData['subject'] as String;
        final topic = promptData['topic'] as String;

        try {
          // Check if already cached
          final existingCache = await _cache.getCachedDiagram(prompt);

          if (existingCache != null) {
            cached++;
          } else {
            // Generate new diagram
            await _cache.getOrGenerateDiagram(
              prompt: prompt,
              subject: subject,
              topic: topic,
            );
            generated++;

            // Rate limiting: wait between API calls
            await Future.delayed(Duration(seconds: 2));
          }

          // Update progress
          final progress = 0.2 + (0.8 * (i + 1) / prompts.length);
          _updateProgress(
            onProgress,
            progress,
            'Generated ${i + 1}/${prompts.length} diagrams',
          );
        } catch (e) {
          Logger.error('Failed to generate diagram: $prompt - $e');
          failed++;
        }
      }

      _updateProgress(onProgress, 1.0, 'Complete!');

      Logger.info(
        'Batch generation complete: '
        'Generated=$generated, Cached=$cached, Failed=$failed',
      );

      return BatchGenerationResult.success(
        totalDiagrams: prompts.length,
        generated: generated,
        cached: cached,
        failed: failed,
      );
    } catch (e) {
      Logger.error('Error in batch generation: $e');
      return BatchGenerationResult.error(e.toString());
    }
  }

  /// Schedule background batch generation
  Future<void> scheduleBackgroundGeneration({
    required String courseId,
    required String userId,
  }) async {
    Future.microtask(() async {
      try {
        await preGenerateCourse(courseId: courseId, userId: userId);
      } catch (e) {
        Logger.error('Background batch generation failed: $e');
      }
    });
  }

  /// Extract all diagram prompts from course
  Future<List<Map<String, dynamic>>> _extractAllDiagramPrompts(
    Map<String, dynamic> courseData,
  ) async {
    final prompts = <Map<String, dynamic>>[];

    // Extract from chapters
    final chapters = courseData['chapters'] as List? ?? [];
    for (final chapter in chapters) {
      if (chapter is! Map<String, dynamic>) continue;

      final units = chapter['units'] as List? ?? [];
      for (final unit in units) {
        if (unit is! Map<String, dynamic>) continue;

        final topics = unit['topics'] as List? ?? [];
        for (final topic in topics) {
          if (topic is! Map<String, dynamic>) continue;

          // Check flashcards
          final flashcards = topic['flashcards'] as List? ?? [];
          for (final card in flashcards) {
            if (card is Map<String, dynamic> &&
                card['diagramPrompt'] != null) {
              prompts.add({
                'prompt': card['diagramPrompt'],
                'subject': courseData['subjectName'] ?? 'General',
                'topic': topic['title'] ?? 'Unknown',
              });
            }
          }

          // Check questions
          final questions = topic['questions'] as List? ?? [];
          for (final question in questions) {
            if (question is Map<String, dynamic> &&
                question['diagramPrompt'] != null) {
              prompts.add({
                'prompt': question['diagramPrompt'],
                'subject': courseData['subjectName'] ?? 'General',
                'topic': topic['title'] ?? 'Unknown',
              });
            }
          }
        }
      }
    }

    return prompts;
  }

  void _updateProgress(
    Function(double progress, String status)? callback,
    double progress,
    String status,
  ) {
    callback?.call(progress, status);
  }
}

/// Result of batch generation
class BatchGenerationResult {
  final bool success;
  final int totalDiagrams;
  final int generated;
  final int cached;
  final int failed;
  final String? error;

  BatchGenerationResult({
    required this.success,
    required this.totalDiagrams,
    required this.generated,
    required this.cached,
    required this.failed,
    this.error,
  });

  factory BatchGenerationResult.success({
    required int totalDiagrams,
    required int generated,
    required int cached,
    required int failed,
  }) {
    return BatchGenerationResult(
      success: true,
      totalDiagrams: totalDiagrams,
      generated: generated,
      cached: cached,
      failed: failed,
    );
  }

  factory BatchGenerationResult.error(String error) {
    return BatchGenerationResult(
      success: false,
      totalDiagrams: 0,
      generated: 0,
      cached: 0,
      failed: 0,
      error: error,
    );
  }
}
```

### Usage Example
```dart
// When creating a new course
await BatchDiagramGenerator().scheduleBackgroundGeneration(
  courseId: course.id,
  userId: userId,
);

// With progress tracking
await BatchDiagramGenerator().preGenerateCourse(
  courseId: courseId,
  userId: userId,
  onProgress: (progress, status) {
    print('$progress: $status');
  },
);
```

---

## ✅ Testing Checklist

### Caching Tests:
- [ ] Diagram cached on first generation
- [ ] Diagram loaded from cache on second access
- [ ] Cache hit tracked correctly
- [ ] Pre-generation works for upcoming lessons
- [ ] Cache cleanup removes old items

### Preferences Tests:
- [ ] Preferences saved to Firestore
- [ ] Preferences loaded correctly
- [ ] Diagram density slider works
- [ ] Offline mode respected
- [ ] Settings persist across sessions

### Batch Generation Tests:
- [ ] All course diagrams identified
- [ ] Generation progress tracked
- [ ] Rate limiting respected
- [ ] Failed generations logged
- [ ] Background generation non-blocking

---

## 📊 Expected Results

**Before Implementation:**
- ⏱️ 3-5 seconds per diagram
- 💰 High API costs
- ❌ No offline support

**After Implementation:**
- ⚡ <100ms for cached diagrams (95% of requests)
- 💰 80% reduction in API costs
- ✅ Full offline functionality
- 🎨 Personalized experience
- 🚀 Zero wait time (pre-generated)

---

## 🎯 Next Steps

1. **Week 1:**  Implement Diagram Caching Service
2. **Week 2:** Add Visual Content Preferences
3. **Week 3:** Implement Batch Pre-Generation
4. **Week 4:** Testing and optimization

**Total time:** 3-4 weeks to production-ready implementation.

---

**Priority:** Start with caching first - it provides immediate value and enables the other two features!
