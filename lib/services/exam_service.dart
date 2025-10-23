import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/exam.dart';

/// ExamService to fetch and manage exams from Firestore
class ExamService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isLoading = false;
  List<Exam> _exams = const [];

  bool get isLoading => _isLoading;
  List<Exam> get exams => _exams;

  Future<void> loadExams() async {
    _isLoading = true;
    notifyListeners();
    try {
      final user = _auth.currentUser;
      if (user == null) {
        _exams = [];
        return;
      }

      // Fetch exams from Firestore
      final snapshot = await _firestore
          .collection('exams')
          .where('userId', isEqualTo: user.uid)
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
    } catch (e) {
      print('Error loading exams: $e');
      _exams = [];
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
        notifyListeners();
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
}
