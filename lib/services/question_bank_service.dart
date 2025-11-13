import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flaire/models/question_bank.dart';
import 'package:flaire/models/exam.dart';

/// Service for managing question banks in Firestore
class QuestionBankService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Collection reference for question banks
  CollectionReference get _questionBanksCollection =>
      _firestore.collection('question_banks');

  /// Get current user ID
  String get _currentUserId => _auth.currentUser?.uid ?? '';

  /// Create a new question bank
  Future<QuestionBank> createQuestionBank({
    required String name,
    required String description,
    required List<String> tags,
    required String category,
    required String difficulty,
    required List<ExamQuestion> questions,
    bool isPublic = false,
  }) async {
    try {
      // Validate user is authenticated
      if (_currentUserId.isEmpty) {
        throw Exception('User must be authenticated to create question banks');
      }

      // Create question bank
      final questionBank = QuestionBank.create(
        name: name,
        description: description,
        tags: tags,
        category: category,
        difficulty: difficulty,
        questions: questions,
        createdBy: _currentUserId,
        isPublic: isPublic,
      );

      // Validate
      final validationError = questionBank.validate();
      if (validationError != null) {
        throw Exception(validationError);
      }

      // Save to Firestore
      await _questionBanksCollection
          .doc(questionBank.id)
          .set(questionBank.toMap());

      return questionBank;
    } catch (e) {
      throw Exception('Failed to create question bank: $e');
    }
  }

  /// Get a question bank by ID
  Future<QuestionBank?> getQuestionBank(String id) async {
    try {
      final doc = await _questionBanksCollection.doc(id).get();
      if (!doc.exists) {
        return null;
      }
      return QuestionBank.fromMap(doc.data() as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Failed to get question bank: $e');
    }
  }

  /// Update a question bank
  Future<void> updateQuestionBank(QuestionBank questionBank) async {
    try {
      // Check if user owns this question bank
      if (questionBank.createdBy != _currentUserId) {
        throw Exception('You can only update your own question banks');
      }

      // Validate
      final validationError = questionBank.validate();
      if (validationError != null) {
        throw Exception(validationError);
      }

      // Update timestamp
      final updated = questionBank.copyWith(updatedAt: DateTime.now());

      // Save to Firestore
      await _questionBanksCollection.doc(updated.id).update(updated.toMap());
    } catch (e) {
      throw Exception('Failed to update question bank: $e');
    }
  }

  /// Delete a question bank
  Future<void> deleteQuestionBank(String id) async {
    try {
      // Get question bank to check ownership
      final questionBank = await getQuestionBank(id);
      if (questionBank == null) {
        throw Exception('Question bank not found');
      }

      // Check if user owns this question bank
      if (questionBank.createdBy != _currentUserId) {
        throw Exception('You can only delete your own question banks');
      }

      // Delete from Firestore
      await _questionBanksCollection.doc(id).delete();
    } catch (e) {
      throw Exception('Failed to delete question bank: $e');
    }
  }

  /// Get all question banks created by current user
  Stream<List<QuestionBank>> getMyQuestionBanks() {
    return _questionBanksCollection
        .where('createdBy', isEqualTo: _currentUserId)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map(
              (doc) => QuestionBank.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    });
  }

  /// Get all public question banks
  Stream<List<QuestionBank>> getPublicQuestionBanks() {
    return _questionBanksCollection
        .where('isPublic', isEqualTo: true)
        .orderBy('usageCount', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map(
              (doc) => QuestionBank.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    });
  }

  /// Search question banks by name or description
  Future<List<QuestionBank>> searchQuestionBanks(String query) async {
    try {
      // Get user's question banks
      final mySnapshot = await _questionBanksCollection
          .where('createdBy', isEqualTo: _currentUserId)
          .get();

      // Get public question banks
      final publicSnapshot = await _questionBanksCollection
          .where('isPublic', isEqualTo: true)
          .get();

      // Combine results
      final allDocs = [...mySnapshot.docs, ...publicSnapshot.docs];

      // Filter by query
      final lowerQuery = query.toLowerCase();
      final results = allDocs
          .map(
              (doc) => QuestionBank.fromMap(doc.data() as Map<String, dynamic>))
          .where((bank) =>
              bank.name.toLowerCase().contains(lowerQuery) ||
              bank.description.toLowerCase().contains(lowerQuery) ||
              bank.tags.any((tag) => tag.toLowerCase().contains(lowerQuery)))
          .toList();

      // Sort by relevance (exact matches first)
      results.sort((a, b) {
        final aNameMatch = a.name.toLowerCase() == lowerQuery;
        final bNameMatch = b.name.toLowerCase() == lowerQuery;
        if (aNameMatch && !bNameMatch) return -1;
        if (!aNameMatch && bNameMatch) return 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });

      return results;
    } catch (e) {
      throw Exception('Failed to search question banks: $e');
    }
  }

  /// Filter question banks by category
  Stream<List<QuestionBank>> filterByCategory(String category) {
    return _questionBanksCollection
        .where('category', isEqualTo: category)
        .where('createdBy', isEqualTo: _currentUserId)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map(
              (doc) => QuestionBank.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    });
  }

  /// Filter question banks by difficulty
  Stream<List<QuestionBank>> filterByDifficulty(String difficulty) {
    return _questionBanksCollection
        .where('difficulty', isEqualTo: difficulty)
        .where('createdBy', isEqualTo: _currentUserId)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map(
              (doc) => QuestionBank.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    });
  }

  /// Filter question banks by tag
  Stream<List<QuestionBank>> filterByTag(String tag) {
    return _questionBanksCollection
        .where('tags', arrayContains: tag)
        .where('createdBy', isEqualTo: _currentUserId)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map(
              (doc) => QuestionBank.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    });
  }

  /// Add a question to a question bank
  Future<void> addQuestion(String bankId, ExamQuestion question) async {
    try {
      final questionBank = await getQuestionBank(bankId);
      if (questionBank == null) {
        throw Exception('Question bank not found');
      }

      // Check ownership
      if (questionBank.createdBy != _currentUserId) {
        throw Exception('You can only modify your own question banks');
      }

      // Add question
      final updated = questionBank.copyWith(
        questions: [...questionBank.questions, question],
        updatedAt: DateTime.now(),
      );

      // Validate
      final validationError = updated.validate();
      if (validationError != null) {
        throw Exception(validationError);
      }

      // Save
      await _questionBanksCollection.doc(bankId).update(updated.toMap());
    } catch (e) {
      throw Exception('Failed to add question: $e');
    }
  }

  /// Remove a question from a question bank
  Future<void> removeQuestion(String bankId, int questionIndex) async {
    try {
      final questionBank = await getQuestionBank(bankId);
      if (questionBank == null) {
        throw Exception('Question bank not found');
      }

      // Check ownership
      if (questionBank.createdBy != _currentUserId) {
        throw Exception('You can only modify your own question banks');
      }

      // Validate index
      if (questionIndex < 0 || questionIndex >= questionBank.questions.length) {
        throw Exception('Invalid question index');
      }

      // Remove question
      final questions = List<ExamQuestion>.from(questionBank.questions);
      questions.removeAt(questionIndex);

      final updated = questionBank.copyWith(
        questions: questions,
        updatedAt: DateTime.now(),
      );

      // Validate
      final validationError = updated.validate();
      if (validationError != null) {
        throw Exception(validationError);
      }

      // Save
      await _questionBanksCollection.doc(bankId).update(updated.toMap());
    } catch (e) {
      throw Exception('Failed to remove question: $e');
    }
  }

  /// Update a question in a question bank
  Future<void> updateQuestion(
      String bankId, int questionIndex, ExamQuestion question) async {
    try {
      final questionBank = await getQuestionBank(bankId);
      if (questionBank == null) {
        throw Exception('Question bank not found');
      }

      // Check ownership
      if (questionBank.createdBy != _currentUserId) {
        throw Exception('You can only modify your own question banks');
      }

      // Validate index
      if (questionIndex < 0 || questionIndex >= questionBank.questions.length) {
        throw Exception('Invalid question index');
      }

      // Update question
      final questions = List<ExamQuestion>.from(questionBank.questions);
      questions[questionIndex] = question;

      final updated = questionBank.copyWith(
        questions: questions,
        updatedAt: DateTime.now(),
      );

      // Validate
      final validationError = updated.validate();
      if (validationError != null) {
        throw Exception(validationError);
      }

      // Save
      await _questionBanksCollection.doc(bankId).update(updated.toMap());
    } catch (e) {
      throw Exception('Failed to update question: $e');
    }
  }

  /// Increment usage count when a question bank is used in an exam
  Future<void> incrementUsageCount(String bankId) async {
    try {
      await _questionBanksCollection.doc(bankId).update({
        'usageCount': FieldValue.increment(1),
      });
    } catch (e) {
      throw Exception('Failed to increment usage count: $e');
    }
  }

  /// Duplicate a question bank (create a copy)
  Future<QuestionBank> duplicateQuestionBank(String bankId) async {
    try {
      final original = await getQuestionBank(bankId);
      if (original == null) {
        throw Exception('Question bank not found');
      }

      // Create copy with new ID and current user as creator
      final copy = QuestionBank.create(
        name: '${original.name} (Copy)',
        description: original.description,
        tags: original.tags,
        category: original.category,
        difficulty: original.difficulty,
        questions: original.questions,
        createdBy: _currentUserId,
        isPublic: false,
      );

      // Save copy
      await _questionBanksCollection.doc(copy.id).set(copy.toMap());

      return copy;
    } catch (e) {
      throw Exception('Failed to duplicate question bank: $e');
    }
  }

  /// Get question banks statistics for current user
  Future<Map<String, dynamic>> getStatistics() async {
    try {
      final snapshot = await _questionBanksCollection
          .where('createdBy', isEqualTo: _currentUserId)
          .get();

      final banks = snapshot.docs
          .map(
              (doc) => QuestionBank.fromMap(doc.data() as Map<String, dynamic>))
          .toList();

      // Calculate statistics
      final totalBanks = banks.length;
      final totalQuestions =
          banks.fold(0, (total, bank) => total + bank.questionCount);
      final totalUsage =
          banks.fold(0, (total, bank) => total + bank.usageCount);
      final publicBanks = banks.where((bank) => bank.isPublic).length;

      // Category breakdown
      final categoryBreakdown = <String, int>{};
      for (var bank in banks) {
        categoryBreakdown[bank.category] =
            (categoryBreakdown[bank.category] ?? 0) + 1;
      }

      // Difficulty breakdown
      final difficultyBreakdown = <String, int>{};
      for (var bank in banks) {
        difficultyBreakdown[bank.difficulty] =
            (difficultyBreakdown[bank.difficulty] ?? 0) + 1;
      }

      return {
        'totalBanks': totalBanks,
        'totalQuestions': totalQuestions,
        'totalUsage': totalUsage,
        'publicBanks': publicBanks,
        'categoryBreakdown': categoryBreakdown,
        'difficultyBreakdown': difficultyBreakdown,
      };
    } catch (e) {
      throw Exception('Failed to get statistics: $e');
    }
  }

  /// Get all available categories
  Future<List<String>> getCategories() async {
    try {
      final snapshot = await _questionBanksCollection
          .where('createdBy', isEqualTo: _currentUserId)
          .get();

      final categories = snapshot.docs
          .map((doc) =>
              (doc.data() as Map<String, dynamic>)['category'] as String)
          .toSet()
          .toList();

      categories.sort();
      return categories;
    } catch (e) {
      throw Exception('Failed to get categories: $e');
    }
  }

  /// Get all available tags
  Future<List<String>> getTags() async {
    try {
      final snapshot = await _questionBanksCollection
          .where('createdBy', isEqualTo: _currentUserId)
          .get();

      final tags = <String>{};
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final bankTags = List<String>.from(data['tags'] ?? []);
        tags.addAll(bankTags);
      }

      final tagList = tags.toList();
      tagList.sort();
      return tagList;
    } catch (e) {
      throw Exception('Failed to get tags: $e');
    }
  }
}
