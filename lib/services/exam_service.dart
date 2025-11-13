import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/exam.dart';

/// ExamService to fetch and manage exams from Firestore
class ExamService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isLoading = false;
  List<Exam> _exams = const [];

  // Offline storage keys
  static const String _examsOfflineKey = 'offline_exams';
  static const String _lastSyncKey = 'exams_last_sync';

  bool get isLoading => _isLoading;
  List<Exam> get exams => _exams;

  Future<void> loadExams() async {
    _isLoading = true;
    notifyListeners();

    // Try to load from local cache first
    await _loadFromLocalCache();

    try {
      final user = _auth.currentUser;
      if (user == null) {
        _exams = [];
        return;
      }

      // Fetch exams from Firestore - ONLY AI-GENERATED EXAMS
      final snapshot = await _firestore
          .collection('exams')
          .where('userId', isEqualTo: user.uid)
          .where('type', isEqualTo: 'weekly_auto_generated') // AI-only filter
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();

      _exams = snapshot.docs
          .map((doc) {
            try {
              return Exam.fromFirestore(doc);
            } catch (e) {
              print('Error parsing exam ${doc.id}: $e');
              return null;
            }
          })
          .whereType<Exam>()
          .toList();

      // Save to local cache after successful fetch
      await _saveToLocalCache();
    } catch (e) {
      print('Error loading exams: $e');
      // Keep cached data if Firestore fails
      print('Using cached exams (${_exams.length} exams)');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Minimal API for question management used by screens
  Future<void> addQuestionToExam(String examId, ExamQuestion question) async {
    // In a real implementation, persist to backend. Here we update local list for compile-time wiring.
    final idx = _exams.indexWhere((e) => e.id == examId);
    if (idx != -1) {
      final exam = _exams[idx];
      final updated = exam.copyWith(questions: [...exam.questions, question]);
      _exams = [..._exams]..[idx] = updated;
      await _saveToLocalCache(); // Save to offline cache
      notifyListeners();
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }

  Future<void> updateQuestion(String examId, ExamQuestion question) async {
    final idx = _exams.indexWhere((e) => e.id == examId);
    if (idx != -1) {
      final exam = _exams[idx];
      final qIdx = exam.questions.indexWhere((q) => q.id == question.id);
      if (qIdx != -1) {
        final updatedQuestions = [...exam.questions]..[qIdx] = question;
        final updated = exam.copyWith(questions: updatedQuestions);
        _exams = [..._exams]..[idx] = updated;
        await _saveToLocalCache(); // Save to offline cache
        notifyListeners();
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }

  // ============================================================================
  // OFFLINE STORAGE METHODS
  // ============================================================================

  /// Save exams to local cache (SharedPreferences)
  Future<void> _saveToLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Convert exams to JSON
      final examsJson = _exams.map((exam) => exam.toFirestore()).toList();
      await prefs.setString(_examsOfflineKey, jsonEncode(examsJson));

      // Save last sync time
      await prefs.setString(_lastSyncKey, DateTime.now().toIso8601String());

      debugPrint('ExamService: Saved ${_exams.length} exams to offline cache');
    } catch (e) {
      debugPrint('ExamService: Error saving to cache: $e');
    }
  }

  /// Load exams from local cache
  Future<void> _loadFromLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final examsJson = prefs.getString(_examsOfflineKey);
      if (examsJson != null) {
        final List<dynamic> examsList = jsonDecode(examsJson);
        _exams = examsList
            .map((examJson) {
              try {
                // Create a mock DocumentSnapshot for fromFirestore
                return Exam.fromMap(examJson as Map<String, dynamic>);
              } catch (e) {
                debugPrint('Error parsing cached exam: $e');
                return null;
              }
            })
            .whereType<Exam>()
            .toList();
      }

      final lastSync = prefs.getString(_lastSyncKey);
      debugPrint(
          'ExamService: Loaded ${_exams.length} exams from offline cache (last sync: $lastSync)');
    } catch (e) {
      debugPrint('ExamService: Error loading from cache: $e');
    }
  }

  /// Get last sync time
  Future<DateTime?> getLastSyncTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastSyncStr = prefs.getString(_lastSyncKey);
      if (lastSyncStr != null) {
        return DateTime.parse(lastSyncStr);
      }
    } catch (e) {
      debugPrint('ExamService: Error getting last sync time: $e');
    }
    return null;
  }

  /// Check if offline cache exists
  Future<bool> hasOfflineCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.containsKey(_examsOfflineKey);
    } catch (e) {
      debugPrint('ExamService: Error checking cache: $e');
      return false;
    }
  }

  /// Clear offline cache
  Future<void> clearOfflineCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_examsOfflineKey);
      await prefs.remove(_lastSyncKey);
      debugPrint('ExamService: Cleared offline cache');
    } catch (e) {
      debugPrint('ExamService: Error clearing cache: $e');
    }
  }

  /// Sync exams with Firestore and update cache
  Future<void> syncExams() async {
    await loadExams();
  }
}
