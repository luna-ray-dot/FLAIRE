import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart' as excel_pkg;
import 'package:xml/xml.dart' as xml;
import '../../models/exam.dart';
import '../../models/question_bank.dart';
import 'package:flutter/foundation.dart';

/// Service for managing question banks - reusable question pools
/// Supports CRUD operations, import/export, search, and filtering
class QuestionBankService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Collection reference for question banks
  CollectionReference get _questionBanksCollection =>
      _firestore.collection('question_banks');

  // ==================== CRUD OPERATIONS ====================

  /// Create a new question bank
  Future<String> createQuestionBank({
    required String userId,
    required String name,
    required String description,
    required String subject,
    List<String> tags = const [],
  }) async {
    try {
      final docRef = await _questionBanksCollection.add({
        'userId': userId,
        'name': name,
        'description': description,
        'subject': subject,
        'tags': tags,
        'questionCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create question bank: $e');
    }
  }

  /// Get all question banks for a user
  Future<List<Map<String, dynamic>>> getUserQuestionBanks(String userId) async {
    try {
      final snapshot = await _questionBanksCollection
          .where('userId', isEqualTo: userId)
          .orderBy('updatedAt', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          ...data,
          'createdAt': (data['createdAt'] as Timestamp?)?.toDate(),
          'updatedAt': (data['updatedAt'] as Timestamp?)?.toDate(),
        };
      }).toList();
    } catch (e) {
      throw Exception('Failed to fetch question banks: $e');
    }
  }

  /// Get public question banks (shared by community)
  /// Alias for backward compatibility
  Future<List<Map<String, dynamic>>> getPublicQuestionBanks() async {
    try {
      final snapshot = await _questionBanksCollection
          .where('isPublic', isEqualTo: true)
          .orderBy('updatedAt', descending: true)
          .limit(50)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          ...data,
          'createdAt': (data['createdAt'] as Timestamp?)?.toDate(),
          'updatedAt': (data['updatedAt'] as Timestamp?)?.toDate(),
        };
      }).toList();
    } catch (e) {
      // Return empty list if index not ready or query fails
      debugPrint('Failed to fetch public question banks: $e');
      return [];
    }
  }

  /// Get user's own question banks
  /// Alias for getUserQuestionBanks for backward compatibility
  Future<List<Map<String, dynamic>>> getMyQuestionBanks(String userId) async {
    return getUserQuestionBanks(userId);
  }

  // ==================== STREAM METHODS (for StreamBuilder compatibility) ====================

  /// Get public question banks as a Stream of QuestionBank objects
  Stream<List<QuestionBank>> getPublicQuestionBanksStream() {
    return _questionBanksCollection
        .where('isPublic', isEqualTo: true)
        .orderBy('updatedAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return QuestionBank.fromMap({'id': doc.id, ...data});
            }).toList());
  }

  /// Get user's question banks as a Stream of QuestionBank objects
  Stream<List<QuestionBank>> getMyQuestionBanksStream(String userId) {
    return _questionBanksCollection
        .where('userId', isEqualTo: userId)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return QuestionBank.fromMap({'id': doc.id, ...data});
            }).toList());
  }

  /// Get a single question bank by ID
  Future<Map<String, dynamic>?> getQuestionBank(String bankId) async {
    try {
      final doc = await _questionBanksCollection.doc(bankId).get();
      if (!doc.exists) return null;

      final data = doc.data() as Map<String, dynamic>;
      return {
        'id': doc.id,
        ...data,
        'createdAt': (data['createdAt'] as Timestamp?)?.toDate(),
        'updatedAt': (data['updatedAt'] as Timestamp?)?.toDate(),
      };
    } catch (e) {
      throw Exception('Failed to fetch question bank: $e');
    }
  }

  /// Update question bank metadata
  Future<void> updateQuestionBank(
    String bankId, {
    String? name,
    String? description,
    String? subject,
    List<String>? tags,
  }) async {
    try {
      final updates = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (name != null) updates['name'] = name;
      if (description != null) updates['description'] = description;
      if (subject != null) updates['subject'] = subject;
      if (tags != null) updates['tags'] = tags;

      await _questionBanksCollection.doc(bankId).update(updates);
    } catch (e) {
      throw Exception('Failed to update question bank: $e');
    }
  }

  /// Delete a question bank and all its questions
  Future<void> deleteQuestionBank(String bankId) async {
    try {
      // Delete all questions in the bank
      final questionsSnapshot = await _questionBanksCollection
          .doc(bankId)
          .collection('questions')
          .get();

      final batch = _firestore.batch();
      for (var doc in questionsSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Delete the bank itself
      batch.delete(_questionBanksCollection.doc(bankId));

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to delete question bank: $e');
    }
  }

  // ==================== QUESTION OPERATIONS ====================

  /// Add a question to a bank
  Future<String> addQuestion(String bankId, ExamQuestion question) async {
    try {
      final docRef = await _questionBanksCollection
          .doc(bankId)
          .collection('questions')
          .add(question.toMap());

      // Update question count
      await _questionBanksCollection.doc(bankId).update({
        'questionCount': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return docRef.id;
    } catch (e) {
      throw Exception('Failed to add question: $e');
    }
  }

  /// Add multiple questions to a bank (bulk operation)
  Future<void> addQuestions(String bankId, List<ExamQuestion> questions) async {
    try {
      final batch = _firestore.batch();
      final questionsRef =
          _questionBanksCollection.doc(bankId).collection('questions');

      for (var question in questions) {
        final docRef = questionsRef.doc();
        batch.set(docRef, question.toMap());
      }

      // Update question count
      batch.update(_questionBanksCollection.doc(bankId), {
        'questionCount': FieldValue.increment(questions.length),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to add questions: $e');
    }
  }

  /// Get all questions from a bank
  Future<List<ExamQuestion>> getQuestions(String bankId) async {
    try {
      final snapshot = await _questionBanksCollection
          .doc(bankId)
          .collection('questions')
          .get();

      return snapshot.docs
          .map((doc) => ExamQuestion.fromMap({
                'id': doc.id,
                ...doc.data(),
              }))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch questions: $e');
    }
  }

  /// Update a question in a bank
  Future<void> updateQuestion(
    String bankId,
    String questionId,
    ExamQuestion question,
  ) async {
    try {
      await _questionBanksCollection
          .doc(bankId)
          .collection('questions')
          .doc(questionId)
          .update(question.toMap());

      await _questionBanksCollection.doc(bankId).update({
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update question: $e');
    }
  }

  /// Delete a question from a bank
  Future<void> deleteQuestion(String bankId, String questionId) async {
    try {
      await _questionBanksCollection
          .doc(bankId)
          .collection('questions')
          .doc(questionId)
          .delete();

      // Update question count
      await _questionBanksCollection.doc(bankId).update({
        'questionCount': FieldValue.increment(-1),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to delete question: $e');
    }
  }

  // ==================== SEARCH & FILTER ====================

  /// Search questions by text query
  Future<List<ExamQuestion>> searchQuestions(
    String bankId,
    String query, {
    String? subject,
    String? topic,
    String? difficulty,
    List<String>? tags,
  }) async {
    try {
      Query questionsQuery =
          _questionBanksCollection.doc(bankId).collection('questions');

      // Apply filters
      if (subject != null && subject.isNotEmpty) {
        questionsQuery = questionsQuery.where('subject', isEqualTo: subject);
      }
      if (topic != null && topic.isNotEmpty) {
        questionsQuery = questionsQuery.where('topic', isEqualTo: topic);
      }
      if (difficulty != null && difficulty.isNotEmpty) {
        questionsQuery =
            questionsQuery.where('difficulty', isEqualTo: difficulty);
      }
      if (tags != null && tags.isNotEmpty) {
        questionsQuery = questionsQuery.where('tags', arrayContainsAny: tags);
      }

      final snapshot = await questionsQuery.get();
      var questions = snapshot.docs
          .map((doc) => ExamQuestion.fromMap({
                'id': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();

      // Client-side text search (Firestore doesn't support full-text search)
      if (query.isNotEmpty) {
        final lowerQuery = query.toLowerCase();
        questions = questions.where((q) {
          return q.question.toLowerCase().contains(lowerQuery) ||
              q.explanation.toLowerCase().contains(lowerQuery) ||
              q.topic.toLowerCase().contains(lowerQuery);
        }).toList();
      }

      return questions;
    } catch (e) {
      throw Exception('Failed to search questions: $e');
    }
  }

  /// Get questions filtered by criteria
  Future<List<ExamQuestion>> getFilteredQuestions(
    String bankId, {
    String? subject,
    String? topic,
    String? difficulty,
    String? type,
    int? limit,
  }) async {
    try {
      Query query =
          _questionBanksCollection.doc(bankId).collection('questions');

      if (subject != null) {
        query = query.where('subject', isEqualTo: subject);
      }
      if (topic != null) {
        query = query.where('topic', isEqualTo: topic);
      }
      if (difficulty != null) {
        query = query.where('difficulty', isEqualTo: difficulty);
      }
      if (type != null) {
        query = query.where('type', isEqualTo: type);
      }
      if (limit != null) {
        query = query.limit(limit);
      }

      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) => ExamQuestion.fromMap({
                'id': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();
    } catch (e) {
      throw Exception('Failed to get filtered questions: $e');
    }
  }

  /// Get random questions from a bank
  Future<List<ExamQuestion>> getRandomQuestions(
    String bankId, {
    required int count,
    String? difficulty,
    String? topic,
  }) async {
    try {
      final questions = await getFilteredQuestions(
        bankId,
        difficulty: difficulty,
        topic: topic,
      );

      if (questions.length <= count) return questions;

      // Shuffle and take count
      questions.shuffle();
      return questions.take(count).toList();
    } catch (e) {
      throw Exception('Failed to get random questions: $e');
    }
  }

  // ==================== IMPORT FUNCTIONS ====================

  /// Import questions from CSV file
  Future<List<ExamQuestion>> importFromCSV(String filePath) async {
    try {
      final file = File(filePath);
      final csvString = await file.readAsString();
      final rows = const CsvToListConverter().convert(csvString);

      if (rows.isEmpty || rows.length < 2) {
        throw Exception('CSV file is empty or has no data rows');
      }

      final headers = rows[0].map((h) => h.toString().toLowerCase()).toList();
      final questions = <ExamQuestion>[];

      for (var i = 1; i < rows.length; i++) {
        final row = rows[i];
        if (row.length < headers.length) continue;

        final questionData = <String, dynamic>{};
        for (var j = 0; j < headers.length; j++) {
          questionData[headers[j]] = row[j];
        }

        questions.add(_parseQuestionFromMap(questionData));
      }

      return questions;
    } catch (e) {
      throw Exception('Failed to import from CSV: $e');
    }
  }

  /// Import questions from Excel file
  Future<List<ExamQuestion>> importFromExcel(String filePath) async {
    try {
      final file = File(filePath);
      final bytes = await file.readAsBytes();
      final excelFile = excel_pkg.Excel.decodeBytes(bytes);

      final questions = <ExamQuestion>[];

      for (var table in excelFile.tables.keys) {
        final sheet = excelFile.tables[table]!;
        if (sheet.rows.isEmpty) continue;

        final headers = sheet.rows[0]
            .map((cell) => cell?.value?.toString().toLowerCase() ?? '')
            .toList();

        for (var i = 1; i < sheet.rows.length; i++) {
          final row = sheet.rows[i];
          if (row.isEmpty) continue;

          final questionData = <String, dynamic>{};
          for (var j = 0; j < headers.length && j < row.length; j++) {
            questionData[headers[j]] = row[j]?.value?.toString() ?? '';
          }

          questions.add(_parseQuestionFromMap(questionData));
        }
      }

      return questions;
    } catch (e) {
      throw Exception('Failed to import from Excel: $e');
    }
  }

  /// Import questions from QTI (Question Test Interoperability) XML format
  Future<List<ExamQuestion>> importFromQTI(String filePath) async {
    try {
      final file = File(filePath);
      final xmlString = await file.readAsString();
      final document = xml.XmlDocument.parse(xmlString);

      final questions = <ExamQuestion>[];
      final items = document.findAllElements('item');

      for (var item in items) {
        final question = _parseQTIItem(item);
        if (question != null) {
          questions.add(question);
        }
      }

      return questions;
    } catch (e) {
      throw Exception('Failed to import from QTI: $e');
    }
  }

  /// Helper: Parse question from CSV/Excel map
  ExamQuestion _parseQuestionFromMap(Map<String, dynamic> data) {
    // Required fields
    final question = data['question']?.toString() ?? '';
    final type = data['type']?.toString() ?? 'multiple_choice';
    final correctAnswer = data['correct_answer']?.toString() ??
        data['correctanswer']?.toString() ??
        '';

    // Optional fields with defaults
    final topic = data['topic']?.toString() ?? 'General';
    final difficulty = data['difficulty']?.toString() ?? 'medium';
    final points = int.tryParse(data['points']?.toString() ?? '1') ?? 1;
    final explanation = data['explanation']?.toString() ?? '';

    // Parse options (comma-separated or pipe-separated)
    List<String> options = [];
    if (data['options'] != null) {
      final optionsStr = data['options'].toString();
      if (optionsStr.contains('|')) {
        options = optionsStr.split('|').map((s) => s.trim()).toList();
      } else if (optionsStr.contains(',')) {
        options = optionsStr.split(',').map((s) => s.trim()).toList();
      } else {
        options = [optionsStr];
      }
    }

    // Parse tags
    List<String> tags = [];
    if (data['tags'] != null) {
      final tagsStr = data['tags'].toString();
      tags = tagsStr.split(',').map((s) => s.trim()).toList();
    }

    return ExamQuestion(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: type,
      question: question,
      options: options,
      correctAnswer: correctAnswer,
      points: points,
      difficulty: difficulty,
      topic: topic,
      explanation: explanation,
      hints: tags,
    );
  }

  /// Helper: Parse QTI XML item element
  ExamQuestion? _parseQTIItem(xml.XmlElement item) {
    try {
      final identifier = item.getAttribute('identifier') ?? '';
      final title = item.getAttribute('title') ?? '';

      // Get question text
      final presentation = item.findElements('presentation').firstOrNull;
      if (presentation == null) return null;

      final material = presentation.findElements('material').firstOrNull;
      final mattext = material?.findElements('mattext').firstOrNull;
      final questionText = mattext?.innerText.trim() ?? title;

      // Determine question type and parse accordingly
      final responseType = presentation
              .findElements('response_lid')
              .firstOrNull
              ?.getAttribute('rcardinality') ??
          'Single';

      final type = responseType.toLowerCase() == 'multiple'
          ? 'multiple_select'
          : 'multiple_choice';

      // Parse options
      final renderChoice = presentation
          .findElements('response_lid')
          .firstOrNull
          ?.findElements('render_choice')
          .firstOrNull;

      final options = <String>[];
      final optionIdentifiers = <String>[];

      if (renderChoice != null) {
        for (var responseLabelElement
            in renderChoice.findElements('response_label')) {
          final ident = responseLabelElement.getAttribute('ident') ?? '';
          final mat = responseLabelElement.findElements('material').firstOrNull;
          final text =
              mat?.findElements('mattext').firstOrNull?.innerText.trim() ?? '';

          if (text.isNotEmpty) {
            options.add(text);
            optionIdentifiers.add(ident);
          }
        }
      }

      // Get correct answer
      final resprocessing = item.findElements('resprocessing').firstOrNull;
      final respcondition =
          resprocessing?.findElements('respcondition').firstOrNull;
      final conditionvar =
          respcondition?.findElements('conditionvar').firstOrNull;
      final varequal = conditionvar?.findElements('varequal').firstOrNull;
      final correctIdent = varequal?.innerText.trim() ?? '';

      // Find correct answer text from identifier
      String correctAnswer = '';
      final correctIndex = optionIdentifiers.indexOf(correctIdent);
      if (correctIndex >= 0 && correctIndex < options.length) {
        correctAnswer = options[correctIndex];
      }

      return ExamQuestion(
        id: identifier,
        type: type,
        question: questionText,
        options: options,
        correctAnswer: correctAnswer,
        points: 1,
        difficulty: 'medium',
        topic: 'Imported',
        explanation: '',
        hints: [],
      );
    } catch (e) {
      debugPrint('Error parsing QTI item: $e');
      return null;
    }
  }

  // ==================== EXPORT FUNCTIONS ====================

  /// Export questions to CSV format
  Future<String> exportToCSV(List<ExamQuestion> questions) async {
    try {
      final rows = <List<dynamic>>[
        // Header row
        [
          'Question',
          'Type',
          'Subject',
          'Topic',
          'Difficulty',
          'Points',
          'Options',
          'Correct Answer',
          'Explanation',
          'Tags',
        ],
      ];

      // Data rows
      for (var question in questions) {
        rows.add([
          question.question,
          question.type,
          'General', // Default subject
          question.topic,
          question.difficulty,
          question.points,
          question.options.join('|'),
          question.correctAnswer,
          question.explanation,
          question.hints.join(','),
        ]);
      }

      return const ListToCsvConverter().convert(rows);
    } catch (e) {
      throw Exception('Failed to export to CSV: $e');
    }
  }

  /// Export questions to Excel format
  Future<List<int>> exportToExcel(List<ExamQuestion> questions) async {
    try {
      final excel = excel_pkg.Excel.createExcel();
      final sheet = excel['Questions'];

      // Header row
      sheet.appendRow([
        excel_pkg.TextCellValue('Question'),
        excel_pkg.TextCellValue('Type'),
        excel_pkg.TextCellValue('Subject'),
        excel_pkg.TextCellValue('Topic'),
        excel_pkg.TextCellValue('Difficulty'),
        excel_pkg.TextCellValue('Points'),
        excel_pkg.TextCellValue('Options'),
        excel_pkg.TextCellValue('Correct Answer'),
        excel_pkg.TextCellValue('Explanation'),
        excel_pkg.TextCellValue('Tags'),
      ]);

      // Data rows
      for (var question in questions) {
        sheet.appendRow([
          excel_pkg.TextCellValue(question.question),
          excel_pkg.TextCellValue(question.type),
          excel_pkg.TextCellValue('General'),
          excel_pkg.TextCellValue(question.topic),
          excel_pkg.TextCellValue(question.difficulty),
          excel_pkg.IntCellValue(question.points),
          excel_pkg.TextCellValue(question.options.join('|')),
          excel_pkg.TextCellValue(question.correctAnswer),
          excel_pkg.TextCellValue(question.explanation),
          excel_pkg.TextCellValue(question.hints.join(',')),
        ]);
      }

      return excel.encode()!;
    } catch (e) {
      throw Exception('Failed to export to Excel: $e');
    }
  }

  // ==================== STATISTICS ====================

  /// Get statistics for a question bank
  Future<Map<String, dynamic>> getBankStatistics(String bankId) async {
    try {
      final questions = await getQuestions(bankId);

      final typeDistribution = <String, int>{};
      final difficultyDistribution = <String, int>{};
      final topicDistribution = <String, int>{};
      var totalPoints = 0;

      for (var question in questions) {
        // Type distribution
        typeDistribution[question.type] =
            (typeDistribution[question.type] ?? 0) + 1;

        // Difficulty distribution
        difficultyDistribution[question.difficulty] =
            (difficultyDistribution[question.difficulty] ?? 0) + 1;

        // Topic distribution
        topicDistribution[question.topic] =
            (topicDistribution[question.topic] ?? 0) + 1;

        totalPoints += question.points;
      }

      return {
        'totalQuestions': questions.length,
        'totalPoints': totalPoints,
        'typeDistribution': typeDistribution,
        'difficultyDistribution': difficultyDistribution,
        'topicDistribution': topicDistribution,
        'averagePoints':
            questions.isNotEmpty ? totalPoints / questions.length : 0.0,
      };
    } catch (e) {
      throw Exception('Failed to get bank statistics: $e');
    }
  }
}
