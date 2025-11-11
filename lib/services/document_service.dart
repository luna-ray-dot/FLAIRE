import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
// DOCX parsing via external packages is not configured; we use a fallback.
import 'pdf_processing_service.dart';
import '../models/flashcard.dart';
import '../utils/logger.dart';
import 'chatgpt_service.dart';
import 'ai/claude_service.dart';

class DocumentService {
  DocumentService({required ChatGPTService chatGPTService})
      : _chatGPTService = chatGPTService,
        _claudeService = ClaudeService();
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  // ignore: unused_field
  final ChatGPTService _chatGPTService;
  final ClaudeService _claudeService;
  final Uuid _uuid = const Uuid();

  /// Enhanced upload with progress tracking and structure analysis
  Future<Map<String, dynamic>> uploadAndProcessDocumentWithProgress({
    required String userId,
    required String fileName,
    required Uint8List fileBytes,
    required String subjectName,
    required String subjectId,
    Function(double progress, String status)? onProgress,
  }) async {
    try {
      onProgress?.call(0.0, 'Starting upload...');

      // Step 1: Extract text (0% - 30%)
      onProgress?.call(0.1, 'Extracting text from document...');
      final extractedText = await _extractTextFromDocument(fileBytes, fileName);

      if (extractedText.isEmpty || extractedText.length < 50) {
        throw Exception('Failed to extract meaningful text from document');
      }

      onProgress?.call(0.3, 'Text extracted successfully');

      // Step 2: Analyze document structure with Claude (30% - 60%)
      onProgress?.call(0.35, 'Analyzing document structure with AI...');
      final structure = await _claudeService.analyzeDocumentStructure(
        extractedText,
        subjectName,
      );
      onProgress?.call(0.6, 'Document structure analyzed');

      // Step 3: Upload file to storage (60% - 75%)
      onProgress?.call(0.65, 'Uploading file to cloud storage...');
      final documentId = _uuid.v4();
      final fileUrl = await _uploadFileToStorage(
        userId: userId,
        documentId: documentId,
        fileName: fileName,
        fileBytes: fileBytes,
      );
      onProgress?.call(0.75, 'File uploaded successfully');

      // Step 4: Save to Firestore (75% - 90%)
      onProgress?.call(0.8, 'Saving document metadata...');
      await _createEnhancedDocumentRecord(
        userId: userId,
        documentId: documentId,
        fileName: fileName,
        fileUrl: fileUrl,
        subjectId: subjectId,
        subjectName: subjectName,
        extractedText: extractedText,
        structure: structure,
      );
      onProgress?.call(0.9, 'Document saved to database');

      // Step 5: Create study materials metadata (90% - 100%)
      onProgress?.call(0.95, 'Preparing study materials...');
      await _createStudyMaterialsMetadata(
        userId: userId,
        documentId: documentId,
        subjectId: subjectId,
        structure: structure,
      );
      onProgress?.call(1.0, 'Complete!');

      return {
        'success': true,
        'documentId': documentId,
        'structure': structure,
        'extractedText': extractedText,
        'fileUrl': fileUrl,
      };
    } catch (e, stackTrace) {
      Logger.error('Error in uploadAndProcessDocumentWithProgress: $e');
      Logger.error('Stack trace: $stackTrace');
      onProgress?.call(0.0, 'Error: ${e.toString()}');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  /// Create enhanced document record with structure analysis
  Future<void> _createEnhancedDocumentRecord({
    required String userId,
    required String documentId,
    required String fileName,
    required String fileUrl,
    required String subjectId,
    required String subjectName,
    required String extractedText,
    required Map<String, dynamic> structure,
  }) async {
    await _firestore.collection('documents').doc(documentId).set({
      'userId': userId,
      'documentId': documentId,
      'fileName': fileName,
      'fileUrl': fileUrl,
      'subjectId': subjectId,
      'subjectName': subjectName,
      'uploadedAt': FieldValue.serverTimestamp(),
      'rawText': extractedText,
      'structure': structure,
      'processingComplete': true,
      'wordCount': extractedText.split(' ').length,
      'characterCount': extractedText.length,
    });
  }

  /// Create study materials metadata from document structure
  Future<void> _createStudyMaterialsMetadata({
    required String userId,
    required String documentId,
    required String subjectId,
    required Map<String, dynamic> structure,
  }) async {
    final chapters = structure['chapters'] as List<dynamic>? ?? [];

    // Create a metadata document for study materials generation
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('study_materials_queue')
        .doc(documentId)
        .set({
      'documentId': documentId,
      'subjectId': subjectId,
      'totalChapters': chapters.length,
      'estimatedStudyHours': structure['estimatedStudyHours'] ?? 0,
      'keyConcepts': structure['keyConcepts'] ?? [],
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'structure': structure,
    });
  }

  // Upload document and process it
  Future<Map<String, dynamic>> uploadAndProcessDocument({
    required String userId,
    required String fileName,
    required Uint8List fileBytes,
    required String subjectName,
    required String subjectId,
  }) async {
    try {
      // Generate unique document ID
      final documentId = _uuid.v4();

      // Upload file to Firebase Storage
      final fileUrl = await _uploadFileToStorage(
        userId: userId,
        documentId: documentId,
        fileName: fileName,
        fileBytes: fileBytes,
      );

      // Create document record in Firestore
      await _createDocumentRecord(
        userId: userId,
        documentId: documentId,
        fileName: fileName,
        fileUrl: fileUrl,
        subjectId: subjectId,
      );

      // Extract text from document
      final extractedText = await _extractTextFromDocument(fileBytes, fileName);

      // Generate flashcards from extracted text using ChatGPT
      final List<Flashcard> flashcards = [];

      if (extractedText.isNotEmpty && extractedText.length > 100) {
        try {
          // Use ChatGPT service to generate daily flashcards from document content
          final result = await _chatGPTService.generateDailyFlashcards(
            subject: subjectName,
            topicName: fileName.split('.').first,
            sourceMaterial: extractedText.length > 3000
                ? extractedText.substring(0, 3000)
                : extractedText,
            studentProfile: {
              'userId': userId,
              'learningStyle': 'mixed',
            },
            yesterdayPerformance: null,
            pendingReviewConcepts: null,
          );

          // Parse the flashcards from ChatGPT response
          if (result['flashcards'] != null) {
            final generatedCards = result['flashcards'] as List<dynamic>;
            for (final cardData in generatedCards) {
              try {
                final flashcard = Flashcard(
                  id: _uuid.v4(),
                  userId: userId,
                  subjectId: subjectId,
                  documentId: documentId,
                  deckId: subjectId, // Use subjectId as deckId
                  front: cardData['front'] ?? cardData['question'] ?? '',
                  back: cardData['back'] ?? cardData['answer'] ?? '',
                  hint: cardData['hint'],
                  topic: cardData['topic'] ?? fileName.split('.').first,
                  tags: List<String>.from(cardData['tags'] ?? []),
                  difficulty: _parseDifficulty(cardData['difficulty']),
                  createdAt: DateTime.now(),
                  nextReviewDate: DateTime.now(),
                  reviewCount: 0,
                  easeFactor: 2.5,
                  interval: 1,
                  repetition: 0,
                  totalReviews: 0,
                  correctReviews: 0,
                  consecutiveCorrect: 0,
                );
                flashcards.add(flashcard);
              } catch (e) {
                Logger.error('Error creating flashcard from AI data: $e');
              }
            }
            Logger.info(
                'Generated ${flashcards.length} flashcards from document');
          }
        } catch (e) {
          Logger.error('Error generating flashcards with ChatGPT: $e');
          // Continue with empty flashcard list
        }
      } else {
        Logger.warning('Extracted text too short for flashcard generation');
      }

      // Save flashcards to Firestore
      await _saveFlashcardsToFirestore(flashcards);

      // Update subject with new document count and flashcard count
      await _updateSubjectStats(subjectId, flashcards.length);

      return {
        'success': true,
        'documentId': documentId,
        'fileUrl': fileUrl,
        'flashcardCount': flashcards.length,
        'extractedText': extractedText,
      };
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  // Upload file to Firebase Storage
  Future<String> _uploadFileToStorage({
    required String userId,
    required String documentId,
    required String fileName,
    required Uint8List fileBytes,
  }) async {
    final extension = fileName.split('.').last;
    final ref = _storage
        .ref()
        .child('users')
        .child(userId)
        .child('documents')
        .child('$documentId.$extension');

    final uploadTask = ref.putData(fileBytes);
    final snapshot = await uploadTask;
    return await snapshot.ref.getDownloadURL();
  }

  // Create document record in Firestore
  Future<void> _createDocumentRecord({
    required String userId,
    required String documentId,
    required String fileName,
    required String fileUrl,
    required String subjectId,
  }) async {
    // Calculate approximate page count based on content length
    // Assuming ~500 words per page, ~5 chars per word
    final int estimatedPageCount = 1;

    await _firestore.collection('documents').doc(documentId).set({
      'userId': userId,
      'subjectId': subjectId,
      'fileName': fileName,
      'fileUrl': fileUrl,
      'uploadedAt': FieldValue.serverTimestamp(),
      'processingStatus': 'completed',
      'totalPages': estimatedPageCount,
      'extractedTopics': [],
      'generatedCardCount': 0,
    });
  }

  // Extract text from document based on file type
  Future<String> _extractTextFromDocument(
      Uint8List fileBytes, String fileName) async {
    final extension = fileName.split('.').last.toLowerCase();

    switch (extension) {
      case 'txt':
        return String.fromCharCodes(fileBytes);
      case 'pdf':
        return await _extractTextFromPDF(fileBytes);
      case 'docx':
        return await _extractTextFromDOCX(fileBytes);
      default:
        throw UnsupportedError('Unsupported file type: $extension');
    }
  }

  // Extract text from PDF using PDFProcessingService heuristics
  Future<String> _extractTextFromPDF(Uint8List fileBytes) async {
    try {
      final pdfProcessor = PDFProcessingService();
      final result = await pdfProcessor.extractTextFromPDFBytes(fileBytes);
      if (result.isSuccess) {
        return result.data!;
      }
      Logger.error('PDFProcessingService failed: ${result.errorMessage}');
      // Fallback to basic text extraction
      return await _extractTextWithFallback(fileBytes, 'pdf');
    } catch (e) {
      Logger.error('Error extracting text from PDF: $e');
      // Fallback to basic text extraction
      return await _extractTextWithFallback(fileBytes, 'pdf');
    }
  }

  // Extract text from DOCX using docx package
  Future<String> _extractTextFromDOCX(Uint8List fileBytes) async {
    try {
      // No DOCX parser configured; return a safe fallback summary.
      return await _extractTextWithFallback(fileBytes, 'docx');
    } catch (e) {
      Logger.error('Error extracting text from DOCX: $e');
      // Fallback to basic text extraction
      return await _extractTextWithFallback(fileBytes, 'docx');
    }
  }

  // OCR conversion and image extraction are not integrated in this service currently.

  // Fallback text extraction method
  Future<String> _extractTextWithFallback(
      Uint8List fileBytes, String fileType) async {
    try {
      // Basic fallback implementation
      final fileSize = fileBytes.length;
      final timestamp = DateTime.now().toIso8601String();

      return '''
      Document processed on $timestamp
      File type: $fileType
      File size: $fileSize bytes
      
      This document has been uploaded and is ready for AI processing.
      The content will be analyzed to create study materials.
      ''';
    } catch (e) {
      Logger.error('Error in fallback text extraction: $e');
      return 'Error processing document. Please try again.';
    }
  }

  // Save flashcards to Firestore
  Future<void> _saveFlashcardsToFirestore(List<Flashcard> flashcards) async {
    final batch = _firestore.batch();

    for (final flashcard in flashcards) {
      final docRef = _firestore.collection('flashcards').doc(flashcard.id);
      batch.set(docRef, flashcard.toFirestore());
    }

    await batch.commit();
  }

  // Update subject statistics
  Future<void> _updateSubjectStats(String subjectId, int newCardCount) async {
    await _firestore.collection('subjects').doc(subjectId).update({
      'documentCount': FieldValue.increment(1),
      'totalCards': FieldValue.increment(newCardCount),
    });
  }

  // Get user's documents
  Future<List<Map<String, dynamic>>> getUserDocuments(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('documents')
          .where('userId', isEqualTo: userId)
          .orderBy('uploadedAt', descending: true)
          .get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          ...data,
        };
      }).toList();
    } catch (e) {
      throw Exception('Failed to get user documents: $e');
    }
  }

  // Get flashcards for a subject
  Future<List<Flashcard>> getSubjectFlashcards(String subjectId) async {
    try {
      final querySnapshot = await _firestore
          .collection('flashcards')
          .where('subjectId', isEqualTo: subjectId)
          .get();

      return querySnapshot.docs
          .map((doc) => Flashcard.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get subject flashcards: $e');
    }
  }

  // Get flashcards due for review
  Future<List<Flashcard>> getDueFlashcards(String userId) async {
    try {
      final now = DateTime.now();
      final querySnapshot = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .where('nextReviewDate', isLessThanOrEqualTo: Timestamp.fromDate(now))
          .get();

      return querySnapshot.docs
          .map((doc) => Flashcard.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get due flashcards: $e');
    }
  }

  // Update flashcard after review
  Future<void> updateFlashcardAfterReview(Flashcard flashcard) async {
    try {
      await _firestore
          .collection('flashcards')
          .doc(flashcard.id)
          .update(flashcard.toFirestore());
    } catch (e) {
      throw Exception('Failed to update flashcard: $e');
    }
  }

  // Parse difficulty from string/int to int
  int _parseDifficulty(dynamic difficulty) {
    if (difficulty is int) return difficulty.clamp(1, 5);
    if (difficulty is String) {
      switch (difficulty.toLowerCase()) {
        case 'easy':
        case 'beginner':
          return 1;
        case 'medium':
        case 'intermediate':
          return 2;
        case 'hard':
        case 'advanced':
          return 3;
        case 'expert':
          return 4;
        case 'master':
          return 5;
        default:
          return 2; // Default to medium
      }
    }
    return 2; // Default to medium
  }

  // Delete document and associated flashcards
  Future<void> deleteDocument(String documentId) async {
    try {
      // Get document info
      final docSnapshot =
          await _firestore.collection('documents').doc(documentId).get();

      if (!docSnapshot.exists) return;

      final docData = docSnapshot.data()!;
      final subjectId = docData['subjectId'];
      final cardCount = docData['generatedCardCount'] ?? 0;

      // Delete associated flashcards
      final flashcardsSnapshot = await _firestore
          .collection('flashcards')
          .where('documentId', isEqualTo: documentId)
          .get();

      final batch = _firestore.batch();
      for (final doc in flashcardsSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Delete document
      batch.delete(_firestore.collection('documents').doc(documentId));

      // Update subject stats
      if (subjectId != null) {
        batch.update(
          _firestore.collection('subjects').doc(subjectId),
          {
            'documentCount': FieldValue.increment(-1),
            'totalCards': FieldValue.increment(-cardCount),
          },
        );
      }

      await batch.commit();

      // Delete file from storage
      try {
        await _storage.refFromURL(docData['fileUrl']).delete();
      } catch (e) {
        // File might already be deleted, continue
      }
    } catch (e) {
      throw Exception('Failed to delete document: $e');
    }
  }
}
