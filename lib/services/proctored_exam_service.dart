import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../models/exam.dart';
import '../services/chatgpt_service_v2.dart';
import '../utils/logger.dart';

class ProctoredExamService {
  ProctoredExamService({required ChatGPTServiceV2 chatGPTService})
      : _chatGPTService = chatGPTService;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ChatGPTServiceV2 _chatGPTService;
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableContours: true,
      enableLandmarks: true,
      enableClassification: true,
      enableTracking: true,
      minFaceSize: 0.1,
    ),
  );

  // Create a new exam
  Future<Exam> createExam({
    required String userId,
    required String subjectId,
    required String title,
    required int durationMinutes,
    required List<String> topics,
    required Map<String, dynamic> studentPerformance,
  }) async {
    try {
      // Generate exam using ChatGPT V2 service
      final ai = await _chatGPTService.generateWeeklyExam(
        topicsCovered:
            topics.map((topic) => {'name': topic, 'mastery': 75}).toList(),
        performanceData: studentPerformance,
        failedQuestions: const <Map<String, dynamic>>[],
        subject: subjectId,
      );
      if (ai.isError) {
        throw Exception(ai.errorMessage ?? 'Failed to generate exam');
      }
      final Map<String, dynamic> examData = ai.data!;

      final Exam exam = Exam(
        id: '',
        userId: userId,
        title: examData['title'] ?? title,
        subject: examData['subject'] ?? subjectId,
        totalPoints: examData['totalPoints'] ?? 100,
        timeLimit: examData['timeLimit'] ?? durationMinutes,
        questions: (examData['questions'] as List<dynamic>?)
                ?.map((q) => ExamQuestion.fromMap(q as Map<String, dynamic>))
                .toList() ??
            <ExamQuestion>[],
        topics: List<String>.from(examData['topics'] ?? topics),
        difficultyDistribution:
            Map<String, int>.from(examData['difficultyDistribution'] ?? {}),
        instructions: examData['instructions'] ?? '',
        passingScore: examData['passingScore'] ?? 70,
        status: 'draft',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final DocumentReference examRef =
          await _firestore.collection('exams').add(exam.toFirestore());

      final Exam savedExam = exam.copyWith(id: examRef.id);

      Logger.info('Exam created: ${savedExam.id}');
      return savedExam;
    } catch (e) {
      Logger.error('Error creating exam: $e');
      rethrow;
    }
  }

  // Start exam with proctoring
  Future<void> startExam({
    required String examId,
    required CameraController cameraController,
    required Function(ProctoringStatus) onProctoringStatusChanged,
    required Function(String) onSuspiciousActivity,
  }) async {
    try {
      // Update exam status
      await _firestore.collection('exams').doc(examId).update({
        'status': 'active',
        'startTime': FieldValue.serverTimestamp(),
      });

      // Start proctoring
      _startProctoring(
        examId: examId,
        cameraController: cameraController,
        onProctoringStatusChanged: onProctoringStatusChanged,
        onSuspiciousActivity: onSuspiciousActivity,
      );

      Logger.info('Exam started with proctoring: $examId');
    } catch (e) {
      Logger.error('Error starting exam: $e');
      rethrow;
    }
  }

  // Active proctoring timer reference for cleanup
  Timer? _proctoringTimer;
  
  // Adaptive polling intervals based on status
  static const int _normalPollingSeconds = 5;      // Normal: check every 5 seconds
  static const int _suspiciousPollingSeconds = 2;  // Suspicious: check every 2 seconds
  static const int _errorPollingSeconds = 10;      // Error: backoff to 10 seconds
  
  int _currentPollingInterval = _normalPollingSeconds;
  int _consecutiveNormalChecks = 0;
  
  // Start proctoring system with adaptive polling for battery optimization
  void _startProctoring({
    required String examId,
    required CameraController cameraController,
    required Function(ProctoringStatus) onProctoringStatusChanged,
    required Function(String) onSuspiciousActivity,
  }) {
    // Cancel any existing timer
    _proctoringTimer?.cancel();
    _currentPollingInterval = _normalPollingSeconds;
    _consecutiveNormalChecks = 0;
    
    void scheduleNextCheck() {
      _proctoringTimer = Timer(Duration(seconds: _currentPollingInterval), () async {
        try {
          if (!cameraController.value.isInitialized) {
            onProctoringStatusChanged(ProctoringStatus.cameraNotReady);
            _currentPollingInterval = _errorPollingSeconds;
            scheduleNextCheck();
            return;
          }

          // Capture frame
          final XFile image = await cameraController.takePicture();
          final File imageFile = File(image.path);

          // Process image for face detection
          final InputImage inputImage = InputImage.fromFile(imageFile);
          final List<Face> faces = await _faceDetector.processImage(inputImage);

          // Analyze proctoring data
          final ProctoringAnalysis analysis = _analyzeProctoringData(faces);

          // Update proctoring status
          onProctoringStatusChanged(analysis.status);

          // Adjust polling interval based on status (adaptive for battery)
          if (analysis.status == ProctoringStatus.normal) {
            _consecutiveNormalChecks++;
            // After 10 normal checks, relax to longer interval
            if (_consecutiveNormalChecks > 10) {
              _currentPollingInterval = _normalPollingSeconds + 2; // 7 seconds
            } else {
              _currentPollingInterval = _normalPollingSeconds;
            }
          } else {
            _consecutiveNormalChecks = 0;
            _currentPollingInterval = _suspiciousPollingSeconds;
          }

          // Check for suspicious activities
          if (analysis.suspiciousActivities.isNotEmpty) {
            for (final String activity in analysis.suspiciousActivities) {
              onSuspiciousActivity(activity);
              await _recordSuspiciousActivity(examId, activity);
            }
          }

          // Save proctoring data (batch save every 3rd check to reduce writes)
          if (_consecutiveNormalChecks % 3 == 0 || analysis.suspiciousActivities.isNotEmpty) {
            await _saveProctoringData(examId, analysis);
          }

          // Clean up image file
          await imageFile.delete();

          // Check if exam is completed
          final DocumentSnapshot examDoc =
              await _firestore.collection('exams').doc(examId).get();

          if (examDoc.exists) {
            final Exam exam = Exam.fromFirestore(examDoc);
            if (exam.status == 'completed') {
              _proctoringTimer?.cancel();
              _proctoringTimer = null;
              return; // Don't schedule next check
            }
          }
          
          // Schedule next check
          scheduleNextCheck();
        } catch (e) {
          Logger.error('Error in proctoring: $e');
          onProctoringStatusChanged(ProctoringStatus.error);
          _currentPollingInterval = _errorPollingSeconds;
          scheduleNextCheck();
        }
      });
    }
    
    // Start the first check
    scheduleNextCheck();
  }

  // Analyze proctoring data
  ProctoringAnalysis _analyzeProctoringData(List<Face> faces) {
    final List<String> suspiciousActivities = [];
    ProctoringStatus status = ProctoringStatus.normal;

    if (faces.isEmpty) {
      suspiciousActivities.add('No face detected - student may have left');
      status = ProctoringStatus.noFaceDetected;
    } else if (faces.length > 1) {
      suspiciousActivities.add('Multiple faces detected - possible cheating');
      status = ProctoringStatus.multipleFaces;
    } else {
      final Face face = faces.first;

      // Check if face is looking away
      if (face.headEulerAngleY != null && face.headEulerAngleY!.abs() > 30) {
        suspiciousActivities.add('Student looking away from screen');
        status = ProctoringStatus.lookingAway;
      }

      // Check if eyes are closed (simplified check)
      if (face.leftEyeOpenProbability != null &&
          face.leftEyeOpenProbability! < 0.3) {
        suspiciousActivities.add('Eyes appear to be closed');
        status = ProctoringStatus.eyesClosed;
      }

      // Check if face is too close or too far
      if (face.boundingBox.width < 100 || face.boundingBox.width > 400) {
        suspiciousActivities.add('Face too close or too far from camera');
        status = ProctoringStatus.facePosition;
      }

      // Check for unusual head movements
      if (face.headEulerAngleX != null && face.headEulerAngleX!.abs() > 20) {
        suspiciousActivities.add('Unusual head movement detected');
        status = ProctoringStatus.unusualMovement;
      }

      // Check for face occlusion
      if (face.leftEyeOpenProbability != null &&
          face.rightEyeOpenProbability != null) {
        final eyeOpenness =
            (face.leftEyeOpenProbability! + face.rightEyeOpenProbability!) / 2;
        if (eyeOpenness < 0.2) {
          suspiciousActivities.add('Face may be partially occluded');
          status = ProctoringStatus.faceOccluded;
        }
      }

      // Check for consistent face position (anti-cheating)
      if (face.boundingBox.center.dx < 100 ||
          face.boundingBox.center.dx > 300) {
        suspiciousActivities
            .add('Face positioned unusually - possible external help');
        status = ProctoringStatus.suspiciousPosition;
      }
    }

    return ProctoringAnalysis(
      status: status,
      suspiciousActivities: suspiciousActivities,
      faceCount: faces.length,
      faceDetected: faces.isNotEmpty,
      confidence: faces.isNotEmpty ? _calculateConfidence(faces.first) : 0.0,
      timestamp: DateTime.now(),
    );
  }

  // Calculate confidence score for face detection
  double _calculateConfidence(Face face) {
    double confidence = 1.0;

    // Reduce confidence for poor face quality
    if (face.boundingBox.width < 150 || face.boundingBox.width > 350) {
      confidence -= 0.2;
    }

    // Reduce confidence for unusual angles
    if (face.headEulerAngleY != null && face.headEulerAngleY!.abs() > 20) {
      confidence -= 0.3;
    }

    if (face.headEulerAngleX != null && face.headEulerAngleX!.abs() > 15) {
      confidence -= 0.2;
    }

    // Reduce confidence for closed eyes
    if (face.leftEyeOpenProbability != null &&
        face.leftEyeOpenProbability! < 0.5) {
      confidence -= 0.2;
    }

    return confidence.clamp(0.0, 1.0);
  }

  // Record suspicious activity
  Future<void> _recordSuspiciousActivity(String examId, String activity) async {
    try {
      await _firestore.collection('exams').doc(examId).update({
        'proctoringData.suspiciousActivities': FieldValue.arrayUnion([
          {
            'activity': activity,
            'timestamp': FieldValue.serverTimestamp(),
          }
        ]),
      });
    } catch (e) {
      Logger.error('Error recording suspicious activity: $e');
    }
  }

  // Save proctoring data
  Future<void> _saveProctoringData(
      String examId, ProctoringAnalysis analysis) async {
    try {
      await _firestore.collection('exams').doc(examId).update({
        'proctoringData.faceDetections': FieldValue.arrayUnion([
          {
            'timestamp': FieldValue.serverTimestamp(),
            'faceCount': analysis.faceCount,
            'faceDetected': analysis.faceDetected,
            'status': analysis.status.toString().split('.').last,
            'confidence': analysis.confidence,
          }
        ]),
      });
    } catch (e) {
      Logger.error('Error saving proctoring data: $e');
    }
  }

  // Submit exam answer
  Future<void> submitAnswer({
    required String examId,
    required int questionIndex,
    required String answer,
  }) async {
    try {
      await _firestore.collection('exams').doc(examId).update({
        'answers.$questionIndex': {
          'answer': answer,
          'submittedAt': FieldValue.serverTimestamp(),
        },
      });
    } catch (e) {
      Logger.error('Error submitting answer: $e');
      rethrow;
    }
  }

  // Complete exam
  Future<ExamResult> completeExam(String examId) async {
    try {
      // Get exam data
      final DocumentSnapshot examDoc =
          await _firestore.collection('exams').doc(examId).get();

      if (!examDoc.exists) {
        throw Exception('Exam not found');
      }

      final Exam exam = Exam.fromFirestore(examDoc);
      final Map<String, dynamic> raw =
          (examDoc.data() as Map<String, dynamic>? ?? <String, dynamic>{});
      final Map<String, dynamic> storedAnswers =
          Map<String, dynamic>.from(raw['answers'] ?? <String, dynamic>{});

      // Calculate score
      final ExamResult result = _calculateExamScore(exam, storedAnswers);

      // Update exam with results
      await _firestore.collection('exams').doc(examId).update({
        'status': 'completed',
        'endTime': FieldValue.serverTimestamp(),
        'score': result.score,
        'passed': result.passed,
        'answers': result.answers,
      });

      Logger.info('Exam completed: $examId, Score: ${result.score}%');
      return result;
    } catch (e) {
      Logger.error('Error completing exam: $e');
      rethrow;
    }
  }

  // Calculate exam score
  ExamResult _calculateExamScore(
    Exam exam,
    Map<String, dynamic> storedAnswers,
  ) {
    int totalPoints = 0;
    int earnedPoints = 0;
    final Map<String, dynamic> answers = {};

    for (int i = 0; i < exam.questions.length; i++) {
      final ExamQuestion question = exam.questions[i];
      totalPoints += question.points;
      // Get student's answer from stored responses map (answers indexed by question index as string)
      final Map<String, dynamic>? stored =
          storedAnswers['$i'] is Map<String, dynamic>
              ? Map<String, dynamic>.from(storedAnswers['$i'])
              : null;
      final String studentAnswer = (stored?['answer'] as String?)?.trim() ?? '';

      if (question.type == 'multiple_choice') {
        if (studentAnswer == question.correctAnswer) {
          earnedPoints += question.points;
        }
      } else {
        // For short/essay answers, assume partial credit for now
        earnedPoints += (question.points * 0.5).round();
      }

      answers[i.toString()] = {
        'answer': studentAnswer,
        'correct': studentAnswer == question.correctAnswer,
        'points': studentAnswer == question.correctAnswer ? question.points : 0,
      };
    }

    final int score =
        totalPoints > 0 ? ((earnedPoints / totalPoints) * 100).round() : 0;
    final bool passed = score >= exam.passingScore;

    return ExamResult(
      score: score,
      totalPoints: totalPoints,
      earnedPoints: earnedPoints,
      passed: passed,
      answers: answers,
    );
  }

  // Get user's exams
  Future<List<Exam>> getUserExams(String userId) async {
    try {
      final QuerySnapshot snapshot = await _firestore
          .collection('exams')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => Exam.fromFirestore(doc)).toList();
    } catch (e) {
      Logger.error('Error getting user exams: $e');
      return [];
    }
  }

  // Get exam by ID
  Future<Exam?> getExam(String examId) async {
    try {
      final DocumentSnapshot doc =
          await _firestore.collection('exams').doc(examId).get();

      if (doc.exists) {
        return Exam.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      Logger.error('Error getting exam: $e');
      return null;
    }
  }

  // Check if exam is in progress
  Future<bool> isExamInProgress(String examId) async {
    try {
      final DocumentSnapshot doc =
          await _firestore.collection('exams').doc(examId).get();

      if (doc.exists) {
        final Exam exam = Exam.fromFirestore(doc);
        return exam.status == 'active';
      }
      return false;
    } catch (e) {
      Logger.error('Error checking exam status: $e');
      return false;
    }
  }

  // Get exam statistics
  Future<Map<String, dynamic>> getExamStatistics(String userId) async {
    try {
      final exams = await getUserExams(userId);
      final completedExams =
          exams.where((exam) => exam.status == 'completed').toList();

      if (completedExams.isEmpty) {
        return {
          'totalExams': 0,
          'averageScore': 0,
          'passedExams': 0,
          'passRate': 0,
          'totalSuspiciousActivities': 0,
        };
      }

      final totalExams = completedExams.length;
      final averageScore = completedExams
              .map((exam) => exam.score ?? 0)
              .fold<int>(0, (a, b) => a + b) /
          totalExams;
      final passedExams = completedExams
          .where((exam) => (exam.score ?? 0) >= exam.passingScore)
          .length;
      // Read suspicious activities count from raw documents since model doesn't include it
      int totalSuspiciousActivities = 0;
      for (final exam in exams) {
        try {
          final doc = await _firestore.collection('exams').doc(exam.id).get();
          final raw = doc.data();
          if (raw is Map<String, dynamic>) {
            final acts = (raw['proctoringData']?['suspiciousActivities']
                        as List<dynamic>?)
                    ?.length ??
                0;
            totalSuspiciousActivities += acts;
          }
        } catch (e) {
          Logger.warning(
              'Failed to read suspicious activities for exam ${exam.id}: $e');
          // Continue to next exam - don't fail entire stats collection
        }
      }

      return {
        'totalExams': totalExams,
        'averageScore': averageScore.round(),
        'passedExams': passedExams,
        'passRate': (passedExams / totalExams * 100).round(),
        'totalSuspiciousActivities': totalSuspiciousActivities,
      };
    } catch (e) {
      Logger.error('Error getting exam statistics: $e');
      return {
        'totalExams': 0,
        'averageScore': 0,
        'passedExams': 0,
        'passRate': 0,
        'totalSuspiciousActivities': 0,
      };
    }
  }

  // Get proctoring report for an exam
  Future<Map<String, dynamic>> getProctoringReport(String examId) async {
    try {
      final doc = await _firestore.collection('exams').doc(examId).get();
      if (!doc.exists) throw Exception('Exam not found');
      final data = doc.data() as Map<String, dynamic>;
      final Map<String, dynamic> proctoringData =
          Map<String, dynamic>.from(data['proctoringData'] ?? {});
      final List<dynamic> suspiciousActivities =
          List<dynamic>.from(proctoringData['suspiciousActivities'] ?? []);
      final List<dynamic> faceDetections =
          List<dynamic>.from(proctoringData['faceDetections'] ?? []);

      // Analyze suspicious activities
      final Map<String, int> activityCounts = {};
      for (final activity in suspiciousActivities) {
        final activityType =
            (activity as Map<String, dynamic>)['activity'] ?? 'Unknown';
        activityCounts[activityType] = (activityCounts[activityType] ?? 0) + 1;
      }

      // Calculate risk score
      int riskScore = 0;
      if (suspiciousActivities.length > 10) {
        riskScore += 30;
      }
      if (activityCounts
          .containsKey('Multiple faces detected - possible cheating')) {
        riskScore += 50;
      }
      if (activityCounts
          .containsKey('No face detected - student may have left')) {
        riskScore += 20;
      }
      if (activityCounts.containsKey('Student looking away from screen')) {
        riskScore += 15;
      }

      return {
        'examId': examId,
        'totalSuspiciousActivities': suspiciousActivities.length,
        'activityCounts': activityCounts,
        'riskScore': riskScore,
        'riskLevel': _getRiskLevel(riskScore),
        'faceDetectionCount': faceDetections.length,
        'appSwitches': proctoringData['appSwitches'] ?? 0,
        'timeAway': proctoringData['timeAway'] ?? 0,
      };
    } catch (e) {
      Logger.error('Error getting proctoring report: $e');
      rethrow;
    }
  }

  String _getRiskLevel(int riskScore) {
    if (riskScore >= 70) return 'High';
    if (riskScore >= 40) return 'Medium';
    if (riskScore >= 20) return 'Low';
    return 'Minimal';
  }

  // Pause exam (for breaks)
  Future<void> pauseExam(String examId) async {
    try {
      await _firestore.collection('exams').doc(examId).update({
        'status': 'paused',
        'pausedAt': FieldValue.serverTimestamp(),
      });
      Logger.info('Exam paused: $examId');
    } catch (e) {
      Logger.error('Error pausing exam: $e');
      rethrow;
    }
  }

  // Resume exam
  Future<void> resumeExam(String examId) async {
    try {
      await _firestore.collection('exams').doc(examId).update({
        'status': 'active',
        'resumedAt': FieldValue.serverTimestamp(),
      });
      Logger.info('Exam resumed: $examId');
    } catch (e) {
      Logger.error('Error resuming exam: $e');
      rethrow;
    }
  }

  // Extend exam time
  Future<void> extendExamTime(String examId, int additionalMinutes) async {
    try {
      final exam = await getExam(examId);
      if (exam == null) throw Exception('Exam not found');

      final newDuration = exam.durationMinutes + additionalMinutes;
      await _firestore.collection('exams').doc(examId).update({
        'timeLimit': newDuration,
        'extendedAt': FieldValue.serverTimestamp(),
        'extensionMinutes': additionalMinutes,
      });
      Logger.info('Exam time extended: $examId, +$additionalMinutes minutes');
    } catch (e) {
      Logger.error('Error extending exam time: $e');
      rethrow;
    }
  }

  void dispose() {
    // Cancel proctoring timer to prevent memory leaks
    _proctoringTimer?.cancel();
    _proctoringTimer = null;
    _faceDetector.close();
  }
}

class ProctoringAnalysis {
  ProctoringAnalysis({
    required this.status,
    required this.suspiciousActivities,
    required this.faceCount,
    required this.faceDetected,
    required this.confidence,
    required this.timestamp,
  });
  final ProctoringStatus status;
  final List<String> suspiciousActivities;
  final int faceCount;
  final bool faceDetected;
  final double confidence;
  final DateTime timestamp;
}

class ExamResult {
  ExamResult({
    required this.score,
    required this.totalPoints,
    required this.earnedPoints,
    required this.passed,
    required this.answers,
  });
  final int score;
  final int totalPoints;
  final int earnedPoints;
  final bool passed;
  final Map<String, dynamic> answers;
}

enum ProctoringStatus {
  normal,
  noFaceDetected,
  multipleFaces,
  lookingAway,
  eyesClosed,
  facePosition,
  unusualMovement,
  faceOccluded,
  suspiciousPosition,
  cameraNotReady,
  error,
}
