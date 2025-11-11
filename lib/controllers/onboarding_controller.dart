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

  /// 20 comprehensive onboarding questions for deep AI understanding of user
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
      question: 'How do you prefer to study?',
      type: QuestionType.singleSelect,
      options: [
        'Solo study sessions',
        'Group study with peers',
        'With a tutor/mentor',
        'Mix of solo and group',
      ],
    ),
    OnboardingQuestion(
      id: 8,
      question: 'How often do you want study reminders?',
      type: QuestionType.singleSelect,
      options: [
        'Daily reminders',
        'Every 2 days',
        'Weekly only',
        'Before exams only',
        'No reminders',
      ],
    ),
    OnboardingQuestion(
      id: 9,
      question: 'How do you handle difficult topics?',
      type: QuestionType.singleSelect,
      options: [
        'Break them into smaller parts',
        'Seek help immediately',
        'Practice more problems',
        'Watch videos/tutorials',
        'Read multiple sources',
      ],
    ),
    OnboardingQuestion(
      id: 10,
      question: 'What motivates you to study?',
      type: QuestionType.multiSelect,
      options: [
        'Achieving high grades',
        'Understanding the subject',
        'Competition with peers',
        'Personal satisfaction',
        'Career goals',
        'Parental/Family expectations',
        'Future opportunities',
      ],
      hint: 'Select all that motivate you',
    ),
    OnboardingQuestion(
      id: 11,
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
      id: 12,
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
      id: 13,
      question: 'How do you prefer to take notes?',
      type: QuestionType.singleSelect,
      options: [
        'Handwritten notes',
        'Digital typing',
        'Mind maps and diagrams',
        'Audio recordings',
        'Combination of methods',
        'I don\'t take notes',
      ],
    ),
    OnboardingQuestion(
      id: 14,
      question: 'How often do you review material you\'ve already studied?',
      type: QuestionType.singleSelect,
      options: [
        'Daily',
        'Every few days',
        'Weekly',
        'Before exams only',
        'Rarely or never',
      ],
    ),
    OnboardingQuestion(
      id: 15,
      question: 'What type of exam questions challenge you most?',
      type: QuestionType.multiSelect,
      options: [
        'Multiple choice questions',
        'True/False questions',
        'Short answer questions',
        'Essay questions',
        'Problem-solving/Calculations',
        'Case studies/Scenarios',
        'Practical demonstrations',
      ],
      hint: 'Select all that apply',
    ),
    OnboardingQuestion(
      id: 16,
      question: 'How do you feel about using AI for learning?',
      type: QuestionType.singleSelect,
      options: [
        'Very excited - I want AI help constantly',
        'Interested - I\'ll use it when needed',
        'Neutral - I\'ll try it out',
        'Cautious - I prefer traditional methods',
        'Uncertain - Need to see how it works',
      ],
    ),
    OnboardingQuestion(
      id: 17,
      question: 'What learning resources do you use most?',
      type: QuestionType.multiSelect,
      options: [
        'Textbooks and printed materials',
        'Online courses and videos',
        'Flashcards and study apps',
        'Study groups and tutoring',
        'Practice tests and quizzes',
        'Educational podcasts',
        'Interactive simulations',
      ],
      hint: 'Select all you regularly use',
    ),
    OnboardingQuestion(
      id: 18,
      question: 'How do you track your study progress?',
      type: QuestionType.singleSelect,
      options: [
        'Detailed planner/journal',
        'Digital apps and tools',
        'Simple to-do lists',
        'Mental tracking only',
        'I don\'t track my progress',
      ],
    ),
    OnboardingQuestion(
      id: 19,
      question: 'What\'s your approach to breaks during study sessions?',
      type: QuestionType.singleSelect,
      options: [
        'Scheduled breaks (e.g., Pomodoro)',
        'Take breaks when I feel tired',
        'Short breaks every hour',
        'Rarely take breaks',
        'I need help planning breaks',
      ],
    ),
    OnboardingQuestion(
      id: 20,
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

      // Send to Claude for analysis
      final profileData =
          await _claudeService.analyzeOnboardingResponses(_answers);

      // Create learning profile
      _profile = LearningProfile.fromJson({
        ...profileData,
        'createdAt': DateTime.now().toIso8601String(),
      });

      // Save to Firestore
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('profile')
          .doc('learning_profile')
          .set(_profile!.toJson());

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e, stackTrace) {
      _errorMessage = 'Failed to create learning profile. Please try again.';
      _isLoading = false;
      ErrorHandler.handleError(e, stackTrace);
      notifyListeners();
      return false;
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
