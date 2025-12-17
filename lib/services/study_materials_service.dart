import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path/path.dart' as path;
import '../models/study_material.dart';
import '../models/enhanced_battle.dart';
import '../services/ai_service.dart';
import '../services/pdf_service.dart';
import '../services/ocr_service.dart';

class StudyMaterialsService {
  factory StudyMaterialsService() => _instance;
  StudyMaterialsService._internal();
  static final StudyMaterialsService _instance =
      StudyMaterialsService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final AIService _aiService = AIService();
  final PDFService _pdfService = PDFService();
  final OcrService _ocrService = OcrService();

  // Upload and process materials
  Future<String?> uploadMaterial({
    required File file,
    required String name,
    required String subject,
    String? chapter,
    String? topic,
    String? description,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      // Upload file to storage
      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${path.basename(file.path)}';
      final ref = _storage.ref().child('study_materials/${user.uid}/$fileName');

      final uploadTask = ref.putFile(file);
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      // Extract text from file
      final extractedText = await _extractTextFromFile(file);
      if (extractedText.isEmpty) {
        return 'Failed to extract text from file';
      }

      // Get file info
      final fileSize = await file.length();
      final pageCount = await _getPageCount(file);

      // Create material document
      final material = StudyMaterial(
        id: '',
        userId: user.uid,
        name: name,
        fileName: path.basename(file.path),
        fileUrl: downloadUrl,
        fileType: path.extension(file.path).toLowerCase(),
        fileSize: fileSize,
        pageCount: pageCount,
        subject: subject,
        chapter: chapter,
        topic: topic,
        description: description,
        isCovered: false,
        uploadedAt: DateTime.now(),
        updatedAt: DateTime.now(),
        stats: const StudyMaterialStats(
          totalQuestions: 0,
          usedQuestions: 0,
          availableQuestions: 0,
          timesUsed: 0,
          reviewCount: 0,
          averageScore: 0.0,
          difficultyBreakdown: {},
        ),
      );

      final docRef = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('study_materials')
          .add(material.toMap());

      // Update with ID
      await docRef.update({'id': docRef.id});

      // Store extracted text for question generation
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('study_materials')
          .doc(docRef.id)
          .collection('extracted_text')
          .doc('content')
          .set({
        'text': extractedText,
        'extractedAt': DateTime.now(),
      });

      return null; // Success
    } catch (e) {
      return 'Failed to upload material: $e';
    }
  }

  // Mark material as covered and generate questions
  Future<String?> markAsCovered(String materialId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      final materialRef = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('study_materials')
          .doc(materialId);

      // Get material and extracted text
      final materialDoc = await materialRef.get();
      if (!materialDoc.exists) return 'Material not found';

      final material = StudyMaterial.fromMap(materialDoc.data()!);

      final textDoc =
          await materialRef.collection('extracted_text').doc('content').get();

      if (!textDoc.exists) return 'Extracted text not found';

      final extractedText = textDoc.data()!['text'] as String;

      // Generate question pool (50-100 questions)
      final questionCount = _calculateQuestionCount(material.pageCount);
      final questions = await _aiService.generateQuestions(
        text: extractedText,
        count: questionCount,
        difficulty: 'mixed',
        subject: material.subject,
      );

      if (questions.isEmpty) return 'Failed to generate questions';

      // Store questions in pool
      final batch = _firestore.batch();

      for (int i = 0; i < questions.length; i++) {
        final question = questions[i];
        final questionPool = QuestionPool(
          id: '',
          materialId: materialId,
          question: question['question'] ?? '',
          options: List<String>.from(question['options'] ?? []),
          correctAnswer: question['correctAnswer'] ?? '',
          explanation: question['explanation'] ?? '',
          difficulty: question['difficulty'] ?? 'medium',
          subject: material.subject,
          timeLimit: 30,
          points: 10,
          hint: question['hint'],
          timesUsed: 0,
          usedInBattles: [],
          createdAt: DateTime.now(),
        );

        final questionRef = materialRef.collection('question_pool').doc();
        batch.set(questionRef, questionPool.toMap());
      }

      // Update material as covered
      batch.update(materialRef, {
        'isCovered': true,
        'coveredAt': DateTime.now(),
        'updatedAt': DateTime.now(),
        'stats.totalQuestions': questions.length,
        'stats.availableQuestions': questions.length,
      });

      await batch.commit();

      return null; // Success
    } catch (e) {
      return 'Failed to mark as covered: $e';
    }
  }

  // Get user's study materials
  Future<List<StudyMaterial>> getUserMaterials({
    String? subject,
    bool? isCovered,
    int limit = 50,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return [];

      Query query = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('study_materials')
          .orderBy('uploadedAt', descending: true)
          .limit(limit);

      if (subject != null) {
        query = query.where('subject', isEqualTo: subject);
      }

      if (isCovered != null) {
        query = query.where('isCovered', isEqualTo: isCovered);
      }

      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) =>
              StudyMaterial.fromMap(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  // Get covered materials for battle creation
  Future<List<StudyMaterial>> getCoveredMaterials() async {
    return getUserMaterials(isCovered: true);
  }

  // Get questions from material pools
  Future<List<BattleQuestion>> getQuestionsFromPools({
    required List<String> materialIds,
    required int questionCount,
    required BattleDifficulty difficulty,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return [];

      final questions = <BattleQuestion>[];
      final questionsPerMaterial = questionCount ~/ materialIds.length;
      final remainingQuestions = questionCount % materialIds.length;

      for (int i = 0; i < materialIds.length; i++) {
        final materialId = materialIds[i];
        final countForThisMaterial =
            questionsPerMaterial + (i < remainingQuestions ? 1 : 0);

        // Simplified query - get questions and sort client-side
        final poolSnapshot = await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('study_materials')
            .doc(materialId)
            .collection('question_pool')
            .orderBy('timesUsed')
            .limit(countForThisMaterial * 2) // Get more to filter
            .get();

        var poolQuestions = poolSnapshot.docs
            .map((doc) => QuestionPool.fromMap(doc.data()))
            .toList();

        // Sort client-side by least used, then by lastUsedAt
        poolQuestions.sort((a, b) {
          final usedCompare = a.timesUsed.compareTo(b.timesUsed);
          if (usedCompare != 0) return usedCompare;
          return (b.lastUsedAt ?? DateTime(2000))
              .compareTo(a.lastUsedAt ?? DateTime(2000));
        });

        // Take the required count
        poolQuestions = poolQuestions.take(countForThisMaterial).toList();

        // Convert to BattleQuestion
        for (final poolQuestion in poolQuestions) {
          questions.add(BattleQuestion(
            id: poolQuestion.id,
            question: poolQuestion.question,
            options: poolQuestion.options,
            correctAnswer: poolQuestion.correctAnswer,
            explanation: poolQuestion.explanation,
            difficulty: BattleDifficulty.values.firstWhere(
              (d) => d.name == poolQuestion.difficulty,
              orElse: () => difficulty,
            ),
            subject: poolQuestion.subject,
            timeLimit: poolQuestion.timeLimit,
            points: poolQuestion.points,
            hint: poolQuestion.hint,
          ));
        }
      }

      // Shuffle and return
      questions.shuffle();
      return questions.take(questionCount).toList();
    } catch (e) {
      return [];
    }
  }

  // Mark questions as used
  Future<void> markQuestionsAsUsed({
    required List<String> questionIds,
    required String battleId,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      final batch = _firestore.batch();
      final now = DateTime.now();

      for (final questionId in questionIds) {
        // Find the question in all materials
        final materials = await getUserMaterials();

        for (final material in materials) {
          final questionRef = _firestore
              .collection('users')
              .doc(user.uid)
              .collection('study_materials')
              .doc(material.id)
              .collection('question_pool')
              .doc(questionId);

          final questionDoc = await questionRef.get();
          if (questionDoc.exists) {
            batch.update(questionRef, {
              'timesUsed': FieldValue.increment(1),
              'lastUsedAt': now,
              'usedInBattles': FieldValue.arrayUnion([battleId]),
            });

            // Update material stats
            final materialRef = _firestore
                .collection('users')
                .doc(user.uid)
                .collection('study_materials')
                .doc(material.id);

            batch.update(materialRef, {
              'stats.usedQuestions': FieldValue.increment(1),
              'stats.availableQuestions': FieldValue.increment(-1),
              'stats.timesUsed': FieldValue.increment(1),
              'stats.lastUsedAt': now,
            });

            break; // Found the question, no need to check other materials
          }
        }
      }

      await batch.commit();
    } catch (e) {
      // Handle error silently
    }
  }

  // Regenerate question pool
  Future<String?> regenerateQuestionPool(String materialId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      final materialRef = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('study_materials')
          .doc(materialId);

      // Get material and extracted text
      final materialDoc = await materialRef.get();
      if (!materialDoc.exists) return 'Material not found';

      final material = StudyMaterial.fromMap(materialDoc.data()!);

      final textDoc =
          await materialRef.collection('extracted_text').doc('content').get();

      if (!textDoc.exists) return 'Extracted text not found';

      final extractedText = textDoc.data()!['text'] as String;

      // Delete existing question pool
      final existingQuestions =
          await materialRef.collection('question_pool').get();

      final batch = _firestore.batch();
      for (final doc in existingQuestions.docs) {
        batch.delete(doc.reference);
      }

      // Generate new questions
      final questionCount = _calculateQuestionCount(material.pageCount);
      final questions = await _aiService.generateQuestions(
        text: extractedText,
        count: questionCount,
        difficulty: 'mixed',
        subject: material.subject,
      );

      if (questions.isEmpty) return 'Failed to generate questions';

      // Store new questions
      for (int i = 0; i < questions.length; i++) {
        final question = questions[i];
        final questionPool = QuestionPool(
          id: '',
          materialId: materialId,
          question: question['question'] ?? '',
          options: List<String>.from(question['options'] ?? []),
          correctAnswer: question['correctAnswer'] ?? '',
          explanation: question['explanation'] ?? '',
          difficulty: question['difficulty'] ?? 'medium',
          subject: material.subject,
          timeLimit: 30,
          points: 10,
          hint: question['hint'],
          timesUsed: 0,
          usedInBattles: [],
          createdAt: DateTime.now(),
        );

        final questionRef = materialRef.collection('question_pool').doc();
        batch.set(questionRef, questionPool.toMap());
      }

      // Update material stats
      batch.update(materialRef, {
        'stats.totalQuestions': questions.length,
        'stats.usedQuestions': 0,
        'stats.availableQuestions': questions.length,
        'stats.timesUsed': 0,
        'stats.lastUsedAt': null,
        'updatedAt': DateTime.now(),
      });

      await batch.commit();

      return null; // Success
    } catch (e) {
      return 'Failed to regenerate questions: $e';
    }
  }

  // Delete material
  Future<String?> deleteMaterial(String materialId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      final materialRef = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('study_materials')
          .doc(materialId);

      // Get material to delete file from storage
      final materialDoc = await materialRef.get();
      if (materialDoc.exists) {
        final material = StudyMaterial.fromMap(materialDoc.data()!);

        // Delete file from storage
        try {
          await _storage.refFromURL(material.fileUrl).delete();
        } catch (e) {
          // File might already be deleted, continue
        }
      }

      // Delete all subcollections and document
      await _deleteCollection(materialRef.collection('question_pool'));
      await _deleteCollection(materialRef.collection('extracted_text'));
      await materialRef.delete();

      return null; // Success
    } catch (e) {
      return 'Failed to delete material: $e';
    }
  }

  // Get material statistics
  Future<Map<String, dynamic>> getMaterialStats() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return {};

      final materials = await getUserMaterials();

      final int totalMaterials = materials.length;
      final int coveredMaterials = materials.where((m) => m.isCovered).length;
      final int totalQuestions =
          materials.fold(0, (acc, m) => acc + m.stats.totalQuestions);
      final int availableQuestions =
          materials.fold(0, (acc, m) => acc + m.stats.availableQuestions);

      final subjectBreakdown = <String, int>{};
      for (final material in materials) {
        subjectBreakdown[material.subject] =
            (subjectBreakdown[material.subject] ?? 0) + 1;
      }

      return {
        'totalMaterials': totalMaterials,
        'coveredMaterials': coveredMaterials,
        'coveragePercentage': totalMaterials > 0
            ? (coveredMaterials / totalMaterials) * 100
            : 0.0,
        'totalQuestions': totalQuestions,
        'availableQuestions': availableQuestions,
        'subjectBreakdown': subjectBreakdown,
      };
    } catch (e) {
      return {};
    }
  }

  // Helper methods
  Future<String> _extractTextFromFile(File file) async {
    final extension = path.extension(file.path).toLowerCase();

    switch (extension) {
      case '.pdf':
        return await _pdfService.extractText(file);
      case '.jpg':
      case '.jpeg':
      case '.png':
        return await _ocrService.extractText(file);
      case '.txt':
        return await file.readAsString();
      default:
        return '';
    }
  }

  Future<int> _getPageCount(File file) async {
    final extension = path.extension(file.path).toLowerCase();

    if (extension == '.pdf') {
      return await _pdfService.getPageCount(file);
    }

    // For images and text files, assume 1 page
    return 1;
  }

  int _calculateQuestionCount(int pageCount) {
    // Generate 3-5 questions per page, minimum 20, maximum 100
    const questionsPerPage = 4;
    final totalQuestions = pageCount * questionsPerPage;
    return totalQuestions.clamp(20, 100);
  }

  Future<void> _deleteCollection(CollectionReference collection) async {
    final batch = _firestore.batch();
    final snapshot = await collection.get();

    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }

  // Stream methods for real-time updates
  Stream<List<StudyMaterial>> watchUserMaterials({
    String? subject,
    bool? isCovered,
  }) {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);

    Query query = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('study_materials')
        .orderBy('uploadedAt', descending: true);

    if (subject != null) {
      query = query.where('subject', isEqualTo: subject);
    }

    if (isCovered != null) {
      query = query.where('isCovered', isEqualTo: isCovered);
    }

    return query.snapshots().map((snapshot) => snapshot.docs
        .map((doc) => StudyMaterial.fromMap(doc.data() as Map<String, dynamic>))
        .toList());
  }

  Stream<StudyMaterial?> watchMaterial(String materialId) {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(null);

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('study_materials')
        .doc(materialId)
        .snapshots()
        .map((doc) => doc.exists ? StudyMaterial.fromMap(doc.data()!) : null);
  }
}
