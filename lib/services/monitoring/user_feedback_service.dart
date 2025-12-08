import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// User Feedback Service
///
/// Collects and manages user feedback for continuous improvement
class UserFeedbackService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Show feedback dialog
  Future<void> showFeedbackDialog(
    BuildContext context, {
    String? feature,
    String? podcastId,
  }) async {
    int rating = 0;
    String comment = '';

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Share Your Feedback'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('How would you rate this feature?'),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  return IconButton(
                    icon: Icon(
                      index < rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                      size: 32,
                    ),
                    onPressed: () {
                      rating = index + 1;
                      (context as Element).markNeedsBuild();
                    },
                  );
                }),
              ),
              const SizedBox(height: 16),
              TextField(
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: 'Tell us more... (optional)',
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) => comment = value,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (rating > 0) {
                await submitFeedback(
                  rating: rating,
                  comment: comment.isEmpty ? null : comment,
                  feature: feature,
                  podcastId: podcastId,
                );
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Thank you for your feedback!'),
                    ),
                  );
                }
              }
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  /// Submit feedback
  Future<void> submitFeedback({
    required int rating,
    String? comment,
    String? feature,
    String? podcastId,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    await _firestore.collection('user_feedback').add({
      'userId': userId,
      'rating': rating,
      'comment': comment,
      'feature': feature,
      'podcastId': podcastId,
      'timestamp': FieldValue.serverTimestamp(),
      'platform': Theme.of(
        // Get platform info
        WidgetsBinding.instance.rootElement!,
      ).platform.toString(),
    });
  }

  /// Report bug
  Future<void> reportBug({
    required String title,
    required String description,
    String? stackTrace,
    Map<String, dynamic>? metadata,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    await _firestore.collection('bug_reports').add({
      'userId': userId,
      'title': title,
      'description': description,
      'stackTrace': stackTrace,
      'metadata': metadata,
      'status': 'new',
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  /// Request feature
  Future<void> requestFeature({
    required String title,
    required String description,
    String? category,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    await _firestore.collection('feature_requests').add({
      'userId': userId,
      'title': title,
      'description': description,
      'category': category,
      'votes': 1,
      'status': 'new',
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  /// Get user's feedback history
  Future<List<Map<String, dynamic>>> getFeedbackHistory() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return [];

    final snapshot = await _firestore
        .collection('user_feedback')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .limit(20)
        .get();

    return snapshot.docs.map((doc) => doc.data()).toList();
  }
}
