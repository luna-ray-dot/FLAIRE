import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flaire/models/exam.dart';

/// Question Bank Model
/// Represents a collection of exam questions that can be reused across multiple exams
class QuestionBank {
  final String id;
  final String name;
  final String description;
  final List<String> tags;
  final String category;
  final String difficulty; // 'easy', 'medium', 'hard'
  final List<ExamQuestion> questions;
  final String createdBy; // User ID who created this bank
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isPublic; // Whether this bank can be shared with others
  final int usageCount; // How many exams use questions from this bank

  QuestionBank({
    required this.id,
    required this.name,
    required this.description,
    required this.tags,
    required this.category,
    required this.difficulty,
    required this.questions,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    this.isPublic = false,
    this.usageCount = 0,
  });

  /// Create a new QuestionBank with a generated ID
  factory QuestionBank.create({
    required String name,
    required String description,
    required List<String> tags,
    required String category,
    required String difficulty,
    required List<ExamQuestion> questions,
    required String createdBy,
    bool isPublic = false,
  }) {
    final now = DateTime.now();
    return QuestionBank(
      id: FirebaseFirestore.instance.collection('question_banks').doc().id,
      name: name,
      description: description,
      tags: tags,
      category: category,
      difficulty: difficulty,
      questions: questions,
      createdBy: createdBy,
      createdAt: now,
      updatedAt: now,
      isPublic: isPublic,
      usageCount: 0,
    );
  }

  /// Create from Firestore document
  factory QuestionBank.fromMap(Map<String, dynamic> map) {
    return QuestionBank(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      tags: List<String>.from(map['tags'] ?? []),
      category: map['category'] ?? '',
      difficulty: map['difficulty'] ?? 'medium',
      questions: (map['questions'] as List<dynamic>?)
              ?.map((q) => ExamQuestion.fromMap(q as Map<String, dynamic>))
              .toList() ??
          [],
      createdBy: map['createdBy'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isPublic: map['isPublic'] ?? false,
      usageCount: map['usageCount'] ?? 0,
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'tags': tags,
      'category': category,
      'difficulty': difficulty,
      'questions': questions.map((q) => q.toMap()).toList(),
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isPublic': isPublic,
      'usageCount': usageCount,
    };
  }

  /// Create a copy with updated fields
  QuestionBank copyWith({
    String? id,
    String? name,
    String? description,
    List<String>? tags,
    String? category,
    String? difficulty,
    List<ExamQuestion>? questions,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isPublic,
    int? usageCount,
  }) {
    return QuestionBank(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      tags: tags ?? this.tags,
      category: category ?? this.category,
      difficulty: difficulty ?? this.difficulty,
      questions: questions ?? this.questions,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isPublic: isPublic ?? this.isPublic,
      usageCount: usageCount ?? this.usageCount,
    );
  }

  /// Get question count
  int get questionCount => questions.length;

  /// Get questions by type
  Map<String, int> get questionTypeBreakdown {
    final breakdown = <String, int>{};
    for (var question in questions) {
      breakdown[question.type] = (breakdown[question.type] ?? 0) + 1;
    }
    return breakdown;
  }

  /// Get difficulty color
  static Color getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return const Color(0xFF4CAF50); // Green
      case 'medium':
        return const Color(0xFFFF9800); // Orange
      case 'hard':
        return const Color(0xFFF44336); // Red
      default:
        return const Color(0xFF9E9E9E); // Grey
    }
  }

  /// Get difficulty icon
  static IconData getDifficultyIcon(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return Icons.trending_down;
      case 'medium':
        return Icons.trending_flat;
      case 'hard':
        return Icons.trending_up;
      default:
        return Icons.help_outline;
    }
  }

  /// Validate question bank
  String? validate() {
    if (name.trim().isEmpty) {
      return 'Question bank name cannot be empty';
    }
    if (name.length > 100) {
      return 'Question bank name must be 100 characters or less';
    }
    if (description.length > 500) {
      return 'Description must be 500 characters or less';
    }
    if (category.trim().isEmpty) {
      return 'Category cannot be empty';
    }
    if (!['easy', 'medium', 'hard'].contains(difficulty.toLowerCase())) {
      return 'Difficulty must be easy, medium, or hard';
    }
    if (questions.isEmpty) {
      return 'Question bank must contain at least one question';
    }
    if (questions.length > 500) {
      return 'Question bank cannot contain more than 500 questions';
    }
    return null;
  }

  /// Search questions by text
  List<ExamQuestion> searchQuestions(String query) {
    if (query.trim().isEmpty) {
      return questions;
    }

    final lowerQuery = query.toLowerCase();
    return questions.where((question) {
      return question.question.toLowerCase().contains(lowerQuery) ||
          question.explanation.toLowerCase().contains(lowerQuery);
    }).toList();
  }

  /// Filter questions by type
  List<ExamQuestion> filterByType(String type) {
    return questions.where((q) => q.type == type).toList();
  }

  /// Get total points
  double get totalPoints {
    return questions.fold(0.0, (total, q) => total + q.points);
  }

  @override
  String toString() {
    return 'QuestionBank(id: $id, name: $name, questions: ${questions.length})';
  }
}
