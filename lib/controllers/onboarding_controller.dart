import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/onboarding/onboarding_question.dart';
import '../services/ai/claude_service.dart';
import '../utils/error_handler.dart';

/// Controller for onboarding flow - Creates personalized learning profile
class OnboardingController extends ChangeNotifier {
  final ClaudeService _claudeService;
  final FirebaseFirestore _firestore;

  OnboardingController({
    ClaudeService? claudeService,
    FirebaseFirestore? firestore,
  })  : _claudeService = claudeService ?? ClaudeService(),
        _firestore = firestore ?? FirebaseFirestore.instance;

  int _currentQuestionIndex = 0;
  final Map<int, dynamic> _answers = {};
  bool _isLoading = false;
  String? _errorMessage;
  LearningProfile? _profile;

  // Getters
  int get currentQuestionIndex => _currentQuestionIndex;
  Map<int, dynamic> get answers => Map.unmodifiable(_answers);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  LearningProfile? get profile => _profile;
  bool get canGoNext => _answers.containsKey(_currentQuestionIndex + 1);
  bool get canGoPrevious => _currentQuestionIndex > 0;
  bool get isLastQuestion => _currentQuestionIndex == questions.length - 1;
  double get progress => (_currentQuestionIndex + 1) / questions.length;

  /// 10 essential onboarding questions for personalized learning
  final List<OnboardingQuestion> questions = [
    OnboardingQuestion(
      id: 1,
      question: 'What subjects are you studying?',
      type: QuestionType.multiSelect,
      options: [
        'Mathematics',
        'Physics',
        'Chemistry',
        'Biology',
        'Computer Science',
        'English Literature',
        'History',
        'Geography',
        'Economics',
        'Psychology',
        'Business Studies',
        'Engineering',
        'Medicine',
        'Law',
        'Arts & Design',
        'Languages',
        'Philosophy',
        'Statistics',
        'Other'
      ],
      hint: 'Select all subjects you\'re currently studying',
    ),
    OnboardingQuestion(
      id: 2,
      question: 'How long can you focus without interruption?',
      type: QuestionType.slider,
      minValue: 15,
      maxValue: 180,
      defaultValue: 60,
      hint: 'Minutes per study session',
    ),
    OnboardingQuestion(
      id: 3,
      question: 'What is your preferred learning style?',
      type: QuestionType.singleSelect,
      options: [
        'Visual (diagrams, charts, images)',
        'Auditory (listening, discussions)',
        'Reading/Writing (text, notes)',
        'Kinesthetic (hands-on, practice)',
        'Mixed (combination of styles)',
      ],
      hint: 'Choose the one that describes you best',
    ),
    OnboardingQuestion(
      id: 4,
      question: 'When do you study most effectively?',
      type: QuestionType.singleSelect,
      options: [
        'Early Morning (5 AM - 9 AM)',
        'Late Morning (9 AM - 12 PM)',
        'Afternoon (12 PM - 5 PM)',
        'Evening (5 PM - 9 PM)',
        'Late Night (9 PM - 1 AM)',
      ],
      hint: 'Select your peak productivity time',
    ),
    OnboardingQuestion(
      id: 5,
      question: 'What is your current academic level?',
      type: QuestionType.singleSelect,
      options: [
        'High School',
        'Undergraduate (Bachelor\'s)',
        'Graduate (Master\'s)',
        'Doctoral (PhD)',
        'Professional/Continuing Education',
      ],
    ),
    OnboardingQuestion(
      id: 6,
      question: 'What are your primary learning goals?',
      type: QuestionType.multiSelect,
      options: [
        'Pass upcoming exams',
        'Understand concepts deeply',
        'Improve grades',
        'Prepare for competitive exams',
        'Learn for personal interest',
        'Build practical skills',
        'Research and advanced study',
      ],
      hint: 'Select all that apply',
    ),
    OnboardingQuestion(
      id: 7,
      question: 'How much time can you dedicate to studying daily?',
      type: QuestionType.singleSelect,
      options: [
        'Less than 1 hour',
        '1-2 hours',
        '2-4 hours',
        '4-6 hours',
        'More than 6 hours',
      ],
      hint: 'Be realistic about your daily availability',
    ),
    OnboardingQuestion(
      id: 8,
      question: 'What\'s your biggest challenge in studying?',
      type: QuestionType.singleSelect,
      options: [
        'Staying focused and avoiding distractions',
        'Understanding complex concepts',
        'Remembering information',
        'Managing time effectively',
        'Staying motivated',
        'Test anxiety',
        'Organizing study materials',
      ],
    ),
    OnboardingQuestion(
      id: 9,
      question: 'How do you prefer to review material?',
      type: QuestionType.singleSelect,
      options: [
        'Daily reviews',
        'Every few days',
        'Weekly summaries',
        'Before exams only',
        'I need help planning reviews',
      ],
    ),
    OnboardingQuestion(
      id: 10,
      question: 'What do you want AI to help you with most?',
      type: QuestionType.multiSelect,
      options: [
        'Explaining difficult concepts',
        'Creating study schedules',
        'Generating practice questions',
        'Tracking my progress',
        'Identifying weak areas',
        'Providing motivation',
        'Summarizing study materials',
        'Grading and feedback',
      ],
      hint: 'Select your top priorities',
    ),
  ];

  /// Get current question
  OnboardingQuestion get currentQuestion => questions[_currentQuestionIndex];

  /// Save answer for current question
  void saveAnswer(dynamic answer) {
    if (answer == null) return;

    // Validate answer based on question type
    final question = currentQuestion;
    bool isValid = false;

    switch (question.type) {
      case QuestionType.multiSelect:
        isValid = answer is List && answer.isNotEmpty;
        break;
      case QuestionType.singleSelect:
        isValid = answer is String && answer.isNotEmpty;
        break;
      case QuestionType.slider:
      case QuestionType.duration:
        isValid = answer is double || answer is int;
        break;
      case QuestionType.text:
        isValid = answer is String && answer.trim().isNotEmpty;
        break;
      case QuestionType.timeOfDay:
        isValid = answer is String && answer.isNotEmpty;
        break;
    }

    if (isValid) {
      _answers[question.id] = answer;
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// Get answer for specific question
  dynamic getAnswer(int questionId) {
    return _answers[questionId];
  }

  /// Navigate to next question
  void nextQuestion() {
    if (_currentQuestionIndex < questions.length - 1) {
      _currentQuestionIndex++;
      notifyListeners();
    }
  }

  /// Navigate to previous question
  void previousQuestion() {
    if (_currentQuestionIndex > 0) {
      _currentQuestionIndex--;
      notifyListeners();
    }
  }

  /// Submit onboarding and create learning profile
  Future<bool> submitOnboarding(String userId) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      // Validate all questions are answered
      if (_answers.length < questions.length) {
        _errorMessage = 'Please answer all questions before submitting';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      Map<String, dynamic> profileData;

      try {
        // Try to send to Claude for analysis (with timeout)
        print('🤖 Sending responses to Claude for analysis...');
        profileData =
            await _claudeService.analyzeOnboardingResponses(_answers).timeout(
          const Duration(seconds: 30),
          onTimeout: () {
            print('⏱️ Claude analysis timed out after 30 seconds');
            throw TimeoutException('AI analysis timed out');
          },
        );
        print('✅ Claude analysis completed successfully');
      } catch (e) {
        // If Claude fails, create profile from answers directly
        print('⚠️ Claude analysis failed, creating profile from answers: $e');
        profileData = _createProfileFromAnswers();
        print('✅ Fallback profile created successfully');
      }

      // Create learning profile
      print('🔨 Creating LearningProfile from data...');
      _profile = LearningProfile.fromJson({
        ...profileData,
        'createdAt': DateTime.now().toIso8601String(),
      });
      print('✅ LearningProfile created successfully');

      // Save to Firestore
      print('💾 Saving profile to Firestore...');
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('profile')
          .doc('learning_profile')
          .set(_profile!.toJson());
      print('✅ Profile saved to Firestore successfully');

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e, stackTrace) {
      print('❌ Error in submitOnboarding: $e');
      print('📋 Stack trace: $stackTrace');
      _errorMessage = 'Failed to create learning profile: ${e.toString()}';
      _isLoading = false;
      ErrorHandler.handleError(e, stackTrace);
      notifyListeners();
      return false;
    }
  }

  /// Create profile directly from answers if AI fails
  Map<String, dynamic> _createProfileFromAnswers() {
    try {
      print('📝 Creating profile from answers...');
      print('📊 Total answers: ${_answers.length}');

      // Extract answers with safe type conversion
      final subjectsRaw = _answers[1];
      final subjects = subjectsRaw is List
          ? subjectsRaw.map((e) => e.toString()).toList()
          : <String>[];
      print('✅ Subjects: $subjects');

      final focusDurationRaw = _answers[2];
      final focusDuration =
          (focusDurationRaw is num) ? focusDurationRaw.toDouble() : 60.0;
      print('✅ Focus duration: $focusDuration');

      final learningStyle =
          (_answers[3] as String?) ?? 'Mixed (combination of styles)';
      print('✅ Learning style: $learningStyle');

      final studyTime = (_answers[4] as String?) ?? 'Afternoon (12 PM - 5 PM)';
      print('✅ Study time: $studyTime');

      final academicLevel =
          (_answers[5] as String?) ?? 'Undergraduate (Bachelor\'s)';
      print('✅ Academic level: $academicLevel');

      final goalsRaw = _answers[6];
      final goals = goalsRaw is List
          ? goalsRaw.map((e) => e.toString()).toList()
          : <String>[];
      print('✅ Goals: $goals');

      final challenge = (_answers[8] as String?) ??
          'Staying focused and avoiding distractions';
      print('✅ Challenge: $challenge');

      final reviewPreference = (_answers[9] as String?) ?? 'Daily reviews';
      print('✅ Review preference: $reviewPreference');

      final aiHelpRaw = _answers[10];
      final aiHelp = aiHelpRaw is List
          ? aiHelpRaw.map((e) => e.toString()).toList()
          : <String>[];
      print('✅ AI help: $aiHelp');

      // Map learning style
      String mappedLearningStyle = 'mixed';
      if (learningStyle.contains('Visual')) {
        mappedLearningStyle = 'visual';
      } else if (learningStyle.contains('Auditory')) {
        mappedLearningStyle = 'auditory';
      } else if (learningStyle.contains('Reading')) {
        mappedLearningStyle = 'reading';
      } else if (learningStyle.contains('Kinesthetic')) {
        mappedLearningStyle = 'kinesthetic';
      }

      // Map study time
      String mappedStudyTime = 'afternoon';
      if (studyTime.contains('Early Morning')) {
        mappedStudyTime = 'morning';
      } else if (studyTime.contains('Evening')) {
        mappedStudyTime = 'evening';
      } else if (studyTime.contains('Late Night')) {
        mappedStudyTime = 'night';
      }

      // Map academic level
      String mappedAcademicLevel = 'undergraduate';
      if (academicLevel.contains('High School')) {
        mappedAcademicLevel = 'high_school';
      } else if (academicLevel.contains('Graduate')) {
        mappedAcademicLevel = 'graduate';
      } else if (academicLevel.contains('Doctoral')) {
        mappedAcademicLevel = 'doctoral';
      } else if (academicLevel.contains('Professional')) {
        mappedAcademicLevel = 'professional';
      }

      // Map review preference to reminder frequency
      String reminderFrequency = 'daily';
      if (reviewPreference.contains('few days')) {
        reminderFrequency = 'every_2_days';
      } else if (reviewPreference.contains('Weekly')) {
        reminderFrequency = 'weekly';
      } else if (reviewPreference.contains('exam')) {
        reminderFrequency = 'exam_only';
      } else if (reviewPreference.contains('help')) {
        reminderFrequency = 'daily';
      }

      final profile = {
        'focusDuration': focusDuration.toInt(),
        'learningStyle': mappedLearningStyle,
        'preferredStudyTime': mappedStudyTime,
        'academicLevel': mappedAcademicLevel,
        'goals': goals,
        'studyPreferences': {
          'studyMode': 'mixed',
          'reminderFrequency': reminderFrequency,
          'difficultyHandling': challenge,
          'motivations': aiHelp,
        },
        'optimalSessionLength': (focusDuration * 0.9).toInt(),
        'subjects': subjects,
      };

      print('✅ Profile created successfully: $profile');
      return profile;
    } catch (e, stackTrace) {
      print('❌ Error creating profile from answers: $e');
      print('📋 Stack trace: $stackTrace');
      // Return a minimal valid profile
      return {
        'focusDuration': 60,
        'learningStyle': 'mixed',
        'preferredStudyTime': 'afternoon',
        'academicLevel': 'undergraduate',
        'goals': <String>['Improve grades'],
        'studyPreferences': {
          'studyMode': 'mixed',
          'reminderFrequency': 'daily',
          'difficultyHandling': 'Break down into smaller parts',
          'motivations': <String>['Track progress'],
        },
        'optimalSessionLength': 50,
        'subjects': <String>['General Studies'],
      };
    }
  }

  /// Reset onboarding
  void reset() {
    _currentQuestionIndex = 0;
    _answers.clear();
    _isLoading = false;
    _errorMessage = null;
    _profile = null;
    notifyListeners();
  }
}
