import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Cleanup utility to remove duplicate "My Documents" courses
/// Run this ONCE to clean up the database
class DuplicateCourseCleanup {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Delete all duplicate "My Documents" courses, keeping only the oldest one
  static Future<Map<String, dynamic>> cleanupDuplicateMyDocuments({
    required String userId,
  }) async {
    debugPrint('🧹 Starting cleanup of duplicate "My Documents" courses...');

    try {
      // Find all "My Documents" courses for this user
      final snapshot = await _firestore
          .collection('courses')
          .where('userId', isEqualTo: userId)
          .where('title', isEqualTo: 'My Documents')
          .get();

      final docs = snapshot.docs;
      debugPrint('📊 Found ${docs.length} "My Documents" courses');

      if (docs.length <= 1) {
        debugPrint('✅ No duplicates found - nothing to clean up');
        return {
          'success': true,
          'found': docs.length,
          'deleted': 0,
          'kept': docs.length,
        };
      }

      // Sort by createdAt (oldest first) - keep the oldest one
      docs.sort((a, b) {
        final aCreated = a.data()['createdAt'] as Timestamp?;
        final bCreated = b.data()['createdAt'] as Timestamp?;
        if (aCreated == null && bCreated == null) return 0;
        if (aCreated == null) return 1;
        if (bCreated == null) return -1;
        return aCreated.compareTo(bCreated);
      });

      // Keep the first one (oldest), delete the rest
      final keepDoc = docs.first;
      final docsToDelete = docs.skip(1).toList();

      debugPrint('📌 Keeping course: ${keepDoc.id} (oldest)');
      debugPrint('🗑️ Deleting ${docsToDelete.length} duplicate courses...');

      // Delete in batches of 500 (Firestore limit)
      int deleted = 0;
      for (int i = 0; i < docsToDelete.length; i += 500) {
        final batch = _firestore.batch();
        final batchEnd = (i + 500).clamp(0, docsToDelete.length);

        for (int j = i; j < batchEnd; j++) {
          batch.delete(docsToDelete[j].reference);
          deleted++;
        }

        await batch.commit();
        debugPrint('   Deleted batch ${i ~/ 500 + 1}: ${batchEnd - i} courses');
      }

      debugPrint('✅ Cleanup complete! Deleted $deleted duplicate courses');

      return {
        'success': true,
        'found': docs.length,
        'deleted': deleted,
        'kept': 1,
        'keptId': keepDoc.id,
      };
    } catch (e) {
      debugPrint('❌ Cleanup failed: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  /// Delete ALL courses with 0 chapters (empty courses)
  /// BUT: Only if they're older than 5 minutes (to avoid race conditions with newly created courses)
  static Future<Map<String, dynamic>> cleanupEmptyCourses({
    required String userId,
  }) async {
    debugPrint('🧹 Starting cleanup of empty courses...');

    try {
      // Find all courses for this user
      final snapshot = await _firestore
          .collection('courses')
          .where('userId', isEqualTo: userId)
          .get();

      final docs = snapshot.docs;
      debugPrint('📊 Found ${docs.length} total courses');

      // Filter to only empty courses (0 chapters) that are OLDER than 5 minutes
      final now = DateTime.now();
      final emptyCourses = docs.where((doc) {
        final data = doc.data();
        final chapters = data['chapters'] as List<dynamic>?;

        // Safety check: Don't delete recently created courses (< 5 minutes old)
        // This prevents race conditions where cleanup runs before course data is fully synced
        final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
        if (createdAt != null) {
          final age = now.difference(createdAt);
          if (age.inMinutes < 5) {
            // Course is less than 5 minutes old - give it time to populate
            debugPrint(
                '⏭️ Skipping recent course (${age.inSeconds}s old): ${doc.id}');
            return false;
          }
        } else {
          // No createdAt timestamp - skip deletion to be safe
          debugPrint(
              '⚠️ Skipping course without createdAt timestamp: ${doc.id}');
          return false;
        }

        return chapters == null || chapters.isEmpty;
      }).toList();

      debugPrint(
          '📊 Found ${emptyCourses.length} empty courses (older than 5 min)');

      if (emptyCourses.isEmpty) {
        debugPrint('✅ No old empty courses found - nothing to clean up');
        return {
          'success': true,
          'found': 0,
          'deleted': 0,
        };
      }

      // Delete in batches
      int deleted = 0;
      for (int i = 0; i < emptyCourses.length; i += 500) {
        final batch = _firestore.batch();
        final batchEnd = (i + 500).clamp(0, emptyCourses.length);

        for (int j = i; j < batchEnd; j++) {
          batch.delete(emptyCourses[j].reference);
          deleted++;
        }

        await batch.commit();
        debugPrint('   Deleted batch ${i ~/ 500 + 1}: ${batchEnd - i} courses');
      }

      debugPrint('✅ Cleanup complete! Deleted $deleted empty courses');

      return {
        'success': true,
        'found': emptyCourses.length,
        'deleted': deleted,
      };
    } catch (e) {
      debugPrint('❌ Cleanup failed: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  /// Get count of duplicate "My Documents" courses
  static Future<int> countDuplicateMyDocuments(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('courses')
          .where('userId', isEqualTo: userId)
          .where('title', isEqualTo: 'My Documents')
          .get();
      return snapshot.docs.length;
    } catch (e) {
      debugPrint('Error counting duplicates: $e');
      return -1;
    }
  }

  /// Get count of empty courses (0 chapters)
  static Future<int> countEmptyCourses(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('courses')
          .where('userId', isEqualTo: userId)
          .get();

      return snapshot.docs.where((doc) {
        final chapters = doc.data()['chapters'] as List<dynamic>?;
        return chapters == null || chapters.isEmpty;
      }).length;
    } catch (e) {
      debugPrint('Error counting empty courses: $e');
      return -1;
    }
  }
}
