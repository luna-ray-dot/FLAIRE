import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/course.dart';
import '../services/integration_service.dart';
import '../services/adaptive_learning_service.dart';
import '../config/environment_config.dart';
import '../core/result/result.dart';
import '../utils/logger.dart';

/// Document provider for managing uploaded documents and courses
class DocumentProvider extends ChangeNotifier {
  DocumentProvider({required IntegrationService integrationService})
      : _integrationService = integrationService;
  final IntegrationService _integrationService;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Lazy initialization of adaptive learning service for cascade delete
  AdaptiveLearningService? _adaptiveLearningService;
  AdaptiveLearningService get _adaptiveService {
    _adaptiveLearningService ??= AdaptiveLearningService(
      apiKey: EnvironmentConfig.openAIApiKey,
    );
    return _adaptiveLearningService!;
  }

  List<Course> _courses = [];
  List<Map<String, dynamic>> _documents = [];
  bool _isLoading = false;
  String? _error;

  // Getters
  List<Course> get courses => _courses;
  List<Map<String, dynamic>> get documents => _documents;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Load courses
  Future<void> loadCourses() async {
    _setLoading(true);
    try {
      Logger.info('📚 Loading courses...');
      final result = await _integrationService.getCourses();
      if (result.isSuccess) {
        Logger.info('✅ Got ${result.data?.length ?? 0} courses from Firestore');
        // Convert maps to Course objects
        _courses = (result.data ?? []).map((map) {
          try {
            Logger.info(
                '   Parsing course: ${map['title']} (ID: ${map['id']})');
            return Course.fromMap(map);
          } catch (e) {
            Logger.error('   ❌ Failed to parse course: $e');
            Logger.error('   Course data: $map');
            rethrow;
          }
        }).toList();
        Logger.info('✅ Successfully loaded ${_courses.length} courses');
        _error = null;
      } else {
        Logger.error('❌ Failed to get courses: ${result.errorMessage}');
        _error = result.errorMessage;
      }
    } catch (e) {
      Logger.error('❌ Error loading courses: $e');
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Load documents
  Future<void> loadDocuments() async {
    _setLoading(true);
    try {
      final result = await _integrationService.getDocuments();
      if (result.isSuccess) {
        _documents = result.data ?? [];
        _error = null;
      } else {
        _error = result.errorMessage;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Upload document
  Future<Result<Course>> uploadDocument({
    required String filePath,
    required String fileName,
  }) async {
    _setLoading(true);
    try {
      // Determine file type from extension
      final fileType = fileName.split('.').last.toLowerCase();

      final result = await _integrationService.uploadDocument(
        filePath: filePath,
        fileName: fileName,
        fileType: fileType,
      );

      if (result.isSuccess) {
        // Refresh courses
        await loadCourses();
        // Convert map to Course object
        final course = Course.fromMap(result.data ?? {});
        return Result.success(course);
      }

      return Result.error(result.errorMessage ?? 'Failed to upload document');
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Delete document
  Future<Result<bool>> deleteDocument({
    required String documentId,
  }) async {
    _setLoading(true);
    try {
      final result = await _integrationService.deleteDocument(documentId);

      if (result.isSuccess) {
        // Refresh documents
        await loadDocuments();
      }

      return result;
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Get course details
  Future<Result<Course>> getCourseDetails({
    required String courseId,
  }) async {
    _setLoading(true);
    try {
      final result = await _integrationService.getCourseDetails(courseId);
      if (result.isSuccess) {
        // Convert map to Course object
        final course = Course.fromMap(result.data ?? {});
        return Result.success(course);
      }
      return Result.error(
          result.errorMessage ?? 'Failed to get course details');
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  /// Load course details
  Future<void> loadCourseDetails(String courseId) async {
    _setLoading(true);
    try {
      // Load course details from Firestore
      final courseDoc =
          await _firestore.collection('courses').doc(courseId).get();
      if (courseDoc.exists) {
        final course = Course.fromFirestore(courseDoc);

        // Update or add course to local state
        final existingIndex = _courses.indexWhere((c) => c.id == courseId);
        if (existingIndex != -1) {
          _courses[existingIndex] = course;
        } else {
          _courses.add(course);
        }

        // Load course documents
        await _loadCourseDocuments(courseId);
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Get course by ID
  Course? getCourseById(String courseId) {
    try {
      return _courses.firstWhere((course) => course.id == courseId);
    } catch (e) {
      return null;
    }
  }

  /// Delete course with FULL cascade delete of all related data
  Future<void> deleteCourse(String courseId) async {
    _setLoading(true);
    try {
      Logger.info('🗑️ Deleting course with full cascade: $courseId');

      // CRITICAL: Use the comprehensive cascade delete from AdaptiveLearningService
      // This deletes ALL related data: flashcards, documents, sessions, progress, etc.
      await _adaptiveService.deleteCourse(courseId);

      // Remove from local state
      _courses.removeWhere((course) => course.id == courseId);
      _documents.removeWhere((doc) => doc['courseId'] == courseId);

      Logger.info('✅ Course and all related data deleted: $courseId');
      notifyListeners();
    } catch (e) {
      Logger.error('❌ Error deleting course: $e');
      _error = e.toString();
      rethrow; // Propagate error so UI can show appropriate message
    } finally {
      _setLoading(false);
    }
  }

  /// Get recent uploads
  List<Map<String, dynamic>> get recentUploads => _documents.take(5).toList();

  /// Load course documents
  Future<void> _loadCourseDocuments(String courseId) async {
    try {
      final documentsSnapshot = await _firestore
          .collection('documents')
          .where('courseId', isEqualTo: courseId)
          .orderBy('uploadedAt', descending: true)
          .get();

      final courseDocuments = documentsSnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          ...data,
        };
      }).toList();

      // Add course documents to local state
      for (final doc in courseDocuments) {
        if (!_documents.any((existingDoc) => existingDoc['id'] == doc['id'])) {
          _documents.add(doc);
        }
      }
    } catch (e) {
      Logger.error('Error loading course documents: $e');
    }
  }

  /// Optimistically remove course from UI (for instant deletion feedback)
  /// Returns the removed course for potential rollback
  Course? removeCourseOptimistically(String courseId) {
    final courseIndex = _courses.indexWhere((c) => c.id == courseId);
    if (courseIndex != -1) {
      final removedCourse = _courses.removeAt(courseIndex);
      notifyListeners(); // Update UI immediately
      Logger.info(
          '✅ Course removed from UI optimistically: ${removedCourse.title}');
      return removedCourse;
    }
    return null;
  }

  /// Rollback optimistic deletion (if backend deletion fails)
  void rollbackCourseRemoval(Course course) {
    _courses.add(course);
    notifyListeners(); // Restore UI
    Logger.info(
        '⚠️ Course restored to UI after deletion failure: ${course.title}');
  }
}
