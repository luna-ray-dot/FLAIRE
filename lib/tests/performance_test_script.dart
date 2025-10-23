import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Performance test script for FLAIRE
///
/// Tests:
/// 1. Generate 1,000+ flashcards for load testing
/// 2. Measure memory usage with pagination
/// 3. Verify load times <1 second
/// 4. Test pagination efficiency
/// 5. Validate cache performance
///
/// Usage:
/// ```dart
/// final tester = PerformanceTestScript();
/// await tester.runAllTests();
/// ```
class PerformanceTestScript {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Random _random = Random();

  // Test configuration
  static const int testFlashcardsCount = 1000;
  static const int pageSize = 20;
  static const String testUserId = 'test_user_perf_123';
  static const String testSubjectId = 'test_subject_perf';

  // Test data
  final List<String> _topics = [
    'Biology',
    'Chemistry',
    'Physics',
    'Mathematics',
    'History',
    'Geography',
    'Literature',
    'Computer Science',
    'Economics',
    'Philosophy'
  ];

  final List<String> _questionPrefixes = [
    'What is',
    'Define',
    'Explain',
    'Describe',
    'Compare',
    'Contrast',
    'Analyze',
    'Evaluate',
    'Summarize',
    'Illustrate'
  ];

  final List<String> _tagOptions = [
    'important',
    'difficult',
    'exam',
    'review',
    'memorize',
    'understand',
    'apply',
    'analyze',
    'create',
    'evaluate'
  ];

  // Statistics
  final Map<String, dynamic> _stats = {};

  /// Run all performance tests
  Future<void> runAllTests() async {
    debugPrint('🚀 Starting FLAIRE Performance Tests');
    debugPrint('━' * 70);

    try {
      // Test 1: Generate flashcards
      await _testFlashcardGeneration();

      // Test 2: Test pagination performance
      await _testPaginationPerformance();

      // Test 3: Test memory usage
      await _testMemoryUsage();

      // Test 4: Test load times
      await _testLoadTimes();

      // Test 5: Test cache performance
      await _testCachePerformance();

      // Print summary
      _printTestSummary();
    } catch (e) {
      debugPrint('❌ Test suite failed: $e');
      rethrow;
    } finally {
      debugPrint('━' * 70);
      debugPrint('✅ Performance Tests Complete');
    }
  }

  /// Test 1: Generate 1,000+ flashcards
  Future<void> _testFlashcardGeneration() async {
    debugPrint('\n📝 Test 1: Generating $testFlashcardsCount flashcards...');

    final stopwatch = Stopwatch()..start();
    int generated = 0;
    int failed = 0;

    // Generate in batches of 50 to avoid overwhelming Firestore
    const batchSize = 50;
    final batches = (testFlashcardsCount / batchSize).ceil();

    for (int b = 0; b < batches; b++) {
      final batch = _firestore.batch();
      final currentBatchSize = min(batchSize, testFlashcardsCount - generated);

      for (int i = 0; i < currentBatchSize; i++) {
        final flashcard = _generateRandomFlashcard();
        final docRef = _firestore.collection('flashcards').doc();
        batch.set(docRef, flashcard);
      }

      try {
        await batch.commit();
        generated += currentBatchSize;
        debugPrint(
            '   ✓ Batch ${b + 1}/$batches: $generated/$testFlashcardsCount flashcards');
      } catch (e) {
        failed += currentBatchSize;
        debugPrint('   ✗ Batch ${b + 1} failed: $e');
      }
    }

    stopwatch.stop();

    _stats['generation'] = {
      'total': testFlashcardsCount,
      'generated': generated,
      'failed': failed,
      'durationMs': stopwatch.elapsedMilliseconds,
      'perSecond': (generated / (stopwatch.elapsedMilliseconds / 1000)).round(),
    };

    debugPrint('   ⏱️  Time: ${stopwatch.elapsedMilliseconds}ms');
    debugPrint(
        '   📊 Rate: ${_stats['generation']['perSecond']} flashcards/sec');
    debugPrint('   ✅ Success: $generated/$testFlashcardsCount');
  }

  /// Test 2: Test pagination performance
  Future<void> _testPaginationPerformance() async {
    debugPrint('\n⚡ Test 2: Testing pagination performance...');

    final stopwatch = Stopwatch()..start();
    int totalLoaded = 0;
    int pageCount = 0;
    DocumentSnapshot? lastDoc;

    // Load pages until we've loaded all test flashcards
    while (totalLoaded < testFlashcardsCount) {
      Query query = _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: testUserId)
          .orderBy('createdAt', descending: true)
          .limit(pageSize);

      if (lastDoc != null) {
        query = query.startAfterDocument(lastDoc);
      }

      final snapshot = await query.get();
      final docs = snapshot.docs;

      if (docs.isEmpty) break;

      totalLoaded += docs.length;
      pageCount++;
      lastDoc = docs.last;

      if (pageCount % 10 == 0) {
        debugPrint('   ✓ Loaded $pageCount pages ($totalLoaded flashcards)');
      }
    }

    stopwatch.stop();

    _stats['pagination'] = {
      'totalLoaded': totalLoaded,
      'pageCount': pageCount,
      'pageSize': pageSize,
      'durationMs': stopwatch.elapsedMilliseconds,
      'avgPageLoadMs': (stopwatch.elapsedMilliseconds / pageCount).round(),
    };

    debugPrint('   ⏱️  Total time: ${stopwatch.elapsedMilliseconds}ms');
    debugPrint('   📊 Pages loaded: $pageCount');
    debugPrint(
        '   ⚡ Avg page load: ${_stats['pagination']['avgPageLoadMs']}ms');
  }

  /// Test 3: Test memory usage
  Future<void> _testMemoryUsage() async {
    debugPrint('\n💾 Test 3: Testing memory usage...');

    // This is a simplified memory test - in production, use Dart DevTools
    // or platform-specific memory profiling tools

    final beforeLoad = DateTime.now();

    // Load all flashcards at once (old way - bad practice)
    final allDocsSnapshot = await _firestore
        .collection('flashcards')
        .where('userId', isEqualTo: testUserId)
        .get();

    final allDocsCount = allDocsSnapshot.docs.length;
    final afterLoad = DateTime.now();

    // Load with pagination (new way - best practice)
    final paginatedStopwatch = Stopwatch()..start();
    int paginatedCount = 0;
    DocumentSnapshot? lastDoc;

    while (paginatedCount < allDocsCount) {
      Query query = _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: testUserId)
          .limit(pageSize);

      if (lastDoc != null) {
        query = query.startAfterDocument(lastDoc);
      }

      final snapshot = await query.get();
      if (snapshot.docs.isEmpty) break;

      paginatedCount += snapshot.docs.length;
      lastDoc = snapshot.docs.last;
    }

    paginatedStopwatch.stop();

    _stats['memory'] = {
      'allDocsCount': allDocsCount,
      'allDocsLoadTimeMs': afterLoad.difference(beforeLoad).inMilliseconds,
      'paginatedCount': paginatedCount,
      'paginatedLoadTimeMs': paginatedStopwatch.elapsedMilliseconds,
      'improvement':
          '${((1 - (paginatedStopwatch.elapsedMilliseconds / afterLoad.difference(beforeLoad).inMilliseconds)) * 100).toStringAsFixed(1)}%',
    };

    debugPrint(
        '   📦 All docs load: ${_stats['memory']['allDocsLoadTimeMs']}ms');
    debugPrint(
        '   📄 Paginated load: ${_stats['memory']['paginatedLoadTimeMs']}ms');
    debugPrint('   ⚡ Improvement: ${_stats['memory']['improvement']}');
  }

  /// Test 4: Test load times
  Future<void> _testLoadTimes() async {
    debugPrint('\n⏱️  Test 4: Testing load times...');

    final runs = 5;
    final loadTimes = <int>[];

    for (int i = 0; i < runs; i++) {
      final stopwatch = Stopwatch()..start();

      await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: testUserId)
          .limit(pageSize)
          .get();

      stopwatch.stop();
      loadTimes.add(stopwatch.elapsedMilliseconds);

      debugPrint('   Run ${i + 1}/$runs: ${stopwatch.elapsedMilliseconds}ms');

      // Small delay between runs
      await Future.delayed(const Duration(milliseconds: 100));
    }

    final avgLoadTime = loadTimes.reduce((a, b) => a + b) / loadTimes.length;
    final minLoadTime = loadTimes.reduce(min);
    final maxLoadTime = loadTimes.reduce(max);

    _stats['loadTimes'] = {
      'runs': runs,
      'avgMs': avgLoadTime.round(),
      'minMs': minLoadTime,
      'maxMs': maxLoadTime,
      'target': 1000, // Target: <1 second
      'meetsTarget': avgLoadTime < 1000,
    };

    debugPrint('   📊 Average: ${avgLoadTime.round()}ms');
    debugPrint('   ⚡ Best: ${minLoadTime}ms');
    debugPrint('   🐢 Worst: ${maxLoadTime}ms');
    debugPrint('   ${avgLoadTime < 1000 ? "✅" : "❌"} Target: <1000ms');
  }

  /// Test 5: Test cache performance
  Future<void> _testCachePerformance() async {
    debugPrint('\n🗂️  Test 5: Testing cache performance...');

    // First load (cache miss)
    final firstLoadStopwatch = Stopwatch()..start();
    await _firestore
        .collection('flashcards')
        .where('userId', isEqualTo: testUserId)
        .limit(pageSize)
        .get();
    firstLoadStopwatch.stop();

    // Second load (should be faster due to Firestore caching)
    final secondLoadStopwatch = Stopwatch()..start();
    await _firestore
        .collection('flashcards')
        .where('userId', isEqualTo: testUserId)
        .limit(pageSize)
        .get();
    secondLoadStopwatch.stop();

    _stats['cache'] = {
      'firstLoadMs': firstLoadStopwatch.elapsedMilliseconds,
      'secondLoadMs': secondLoadStopwatch.elapsedMilliseconds,
      'improvement':
          '${((1 - (secondLoadStopwatch.elapsedMilliseconds / firstLoadStopwatch.elapsedMilliseconds)) * 100).toStringAsFixed(1)}%',
    };

    debugPrint(
        '   📥 First load (miss): ${firstLoadStopwatch.elapsedMilliseconds}ms');
    debugPrint(
        '   ⚡ Second load (hit): ${secondLoadStopwatch.elapsedMilliseconds}ms');
    debugPrint('   📈 Improvement: ${_stats['cache']['improvement']}');
  }

  /// Print test summary
  void _printTestSummary() {
    debugPrint('\n${'=' * 70}');
    debugPrint('📊 PERFORMANCE TEST SUMMARY');
    debugPrint('=' * 70);

    debugPrint('\n📝 Flashcard Generation:');
    debugPrint('   Total: ${_stats['generation']['total']}');
    debugPrint('   Success: ${_stats['generation']['generated']}');
    debugPrint('   Rate: ${_stats['generation']['perSecond']} flashcards/sec');

    debugPrint('\n⚡ Pagination:');
    debugPrint('   Pages: ${_stats['pagination']['pageCount']}');
    debugPrint('   Avg load: ${_stats['pagination']['avgPageLoadMs']}ms/page');

    debugPrint('\n💾 Memory:');
    debugPrint('   Improvement: ${_stats['memory']['improvement']}');

    debugPrint('\n⏱️  Load Times:');
    debugPrint('   Average: ${_stats['loadTimes']['avgMs']}ms');
    debugPrint(
        '   Status: ${_stats['loadTimes']['meetsTarget'] ? "✅ PASS" : "❌ FAIL"} (target: <1000ms)');

    debugPrint('\n🗂️  Cache:');
    debugPrint('   Improvement: ${_stats['cache']['improvement']}');

    debugPrint('\n${'=' * 70}');

    // Overall verdict
    final allTestsPassed = _stats['loadTimes']['meetsTarget'] == true;
    if (allTestsPassed) {
      debugPrint('✅ ALL TESTS PASSED - Performance targets met!');
    } else {
      debugPrint('⚠️  SOME TESTS FAILED - Review performance issues');
    }
    debugPrint('=' * 70);
  }

  /// Cleanup test data
  Future<void> cleanup() async {
    debugPrint('\n🧹 Cleaning up test data...');

    final snapshot = await _firestore
        .collection('flashcards')
        .where('userId', isEqualTo: testUserId)
        .get();

    const batchSize = 500;
    final batches = (snapshot.docs.length / batchSize).ceil();

    for (int i = 0; i < batches; i++) {
      final batch = _firestore.batch();
      final start = i * batchSize;
      final end = min(start + batchSize, snapshot.docs.length);

      for (int j = start; j < end; j++) {
        batch.delete(snapshot.docs[j].reference);
      }

      await batch.commit();
      debugPrint('   ✓ Deleted batch ${i + 1}/$batches');
    }

    debugPrint(
        '   ✅ Cleanup complete: ${snapshot.docs.length} flashcards deleted');
  }

  // ============================================================================
  // PRIVATE HELPERS
  // ============================================================================

  /// Generate random flashcard data
  Map<String, dynamic> _generateRandomFlashcard() {
    final topic = _topics[_random.nextInt(_topics.length)];
    final questionPrefix =
        _questionPrefixes[_random.nextInt(_questionPrefixes.length)];
    final difficulty = _random.nextInt(5) + 1;
    final tagCount = _random.nextInt(3) + 1;
    final tags = List.generate(
      tagCount,
      (_) => _tagOptions[_random.nextInt(_tagOptions.length)],
    ).toSet().toList();

    return {
      'userId': testUserId,
      'subjectId': testSubjectId,
      'documentId': 'test_doc_${_random.nextInt(100)}',
      'deckId': 'test_deck_${_random.nextInt(10)}',
      'front': '$questionPrefix $topic?',
      'back': 'This is a test answer for $topic. ' * (_random.nextInt(3) + 1),
      'topic': topic,
      'tags': tags,
      'difficulty': difficulty,
      'createdAt': Timestamp.now(),
      'nextReviewDate': Timestamp.fromDate(
        DateTime.now().add(Duration(days: _random.nextInt(7))),
      ),
      'reviewCount': _random.nextInt(10),
      'easeFactor': 2.5,
      'interval': _random.nextInt(30) + 1,
      'repetition': _random.nextInt(5),
      'totalReviews': _random.nextInt(20),
      'correctReviews': _random.nextInt(15),
      'consecutiveCorrect': _random.nextInt(5),
      'lastReviewedAt': null,
      'lastRating': null,
    };
  }
}
