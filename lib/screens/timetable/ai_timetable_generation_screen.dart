import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../providers/exam_provider.dart';
import '../../core/services/service_registry.dart';
import '../../services/ai_timetable_service.dart';
import '../../models/exam.dart';
import '../../models/flashcard.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/loading/loading_widgets.dart';
import '../../config/responsive_typography.dart';
import '../../utils/logger.dart';
import '../../theme/app_theme.dart';
import '../marketplace/publish_screen.dart';

/// AI Timetable Generation Screen
///
/// Allows users to generate an AI-powered study timetable based on:
/// - Upcoming exam schedule
/// - Uploaded study materials
/// - Available study hours per day
/// - Personal learning preferences
///
/// Uses Claude Sonnet 4.5 to create personalized daily lessons
class AITimetableGenerationScreen extends StatefulWidget {
  const AITimetableGenerationScreen({super.key});

  @override
  State<AITimetableGenerationScreen> createState() =>
      _AITimetableGenerationScreenState();
}

class _AITimetableGenerationScreenState
    extends State<AITimetableGenerationScreen> {
  bool _isLoading = false;
  bool _isGenerating = false;
  String? _error;

  // Exam-based mode
  List<Exam> _allExams = [];
  List<Exam> _selectedExams = [];
  int _studyHoursPerDay = 4;
  DateTime _startDate = DateTime.now();

  // Document-based mode
  List<Map<String, dynamic>> _userDocuments = [];
  List<String> _selectedDocumentIds = [];
  int _weeklyStudyHours = 15;
  int _durationWeeks = 4;

  @override
  void initState() {
    super.initState();
    _loadUpcomingExams();
    _loadUserDocuments();
  }

  Future<void> _loadUpcomingExams() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final examProvider = Provider.of<ExamProvider>(context, listen: false);
      await examProvider.loadUpcomingExams();

      // Convert exam maps to Exam objects
      final exams = examProvider.upcomingExams
          .map((examData) {
            try {
              return Exam.fromMap(examData);
            } catch (e) {
              Logger.error('Error converting exam data: $e');
              return null;
            }
          })
          .where((exam) => exam != null)
          .cast<Exam>()
          .toList();

      if (!mounted) return;
      setState(() {
        _allExams = exams;
        _selectedExams = exams; // Select all by default
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _generateTimetable() async {
    if (_selectedExams.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one exam'),
        ),
      );
      return;
    }

    setState(() {
      _isGenerating = true;
      _error = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id;

      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Get AI Timetable Service
      final aiTimetableService = ServiceRegistry().get<AITimetableService>();

      // Generate timetable
      final timetable = await aiTimetableService.generateTimetableFromExams(
        userId: userId,
        exams: _selectedExams,
        studyHoursPerDay: _studyHoursPerDay,
        startDate: _startDate,
      );

      if (!mounted) return;

      setState(() {
        _isGenerating = false;
      });

      // Show success dialog
      _showSuccessDialog(timetable);
    } catch (e, stackTrace) {
      Logger.error('Error generating AI timetable: $e\n$stackTrace');

      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _isGenerating = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _loadUserDocuments() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id;

      if (userId == null) return;

      // Fetch user's uploaded documents from Firestore
      final snapshot = await FirebaseFirestore.instance
          .collection('documents')
          .where('userId', isEqualTo: userId)
          .where('processingComplete', isEqualTo: true)
          .get();

      setState(() {
        _userDocuments = snapshot.docs.map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'fileName': data['fileName'] ?? 'Unknown',
            'subjectName': data['subjectName'] ?? 'Unknown',
            'uploadedAt': data['uploadedAt'],
            'structure': data['structure'],
          };
        }).toList();
      });

      Logger.info('Loaded ${_userDocuments.length} documents');
    } catch (e) {
      Logger.error('Error loading documents: $e');
    }
  }

  Future<void> _generateDocumentBasedTimetable() async {
    if (_selectedDocumentIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one document'),
        ),
      );
      return;
    }

    setState(() {
      _isGenerating = true;
      _error = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id;

      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Get AI Timetable Service
      final aiTimetableService = ServiceRegistry().get<AITimetableService>();

      // Generate timetable from documents
      final result = await aiTimetableService.generateTimetableFromDocuments(
        userId: userId,
        documentIds: _selectedDocumentIds,
        weeklyStudyHours: _weeklyStudyHours,
        startDate: _startDate,
        durationWeeks: _durationWeeks,
      );

      if (!mounted) return;

      setState(() {
        _isGenerating = false;
      });

      if (result['success'] == true) {
        // Show success dialog
        _showDocumentTimetableSuccessDialog(result);
      } else {
        throw Exception(result['error'] ?? 'Unknown error');
      }
    } catch (e, stackTrace) {
      Logger.error('Error generating document timetable: $e\n$stackTrace');

      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _isGenerating = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showDocumentTimetableSuccessDialog(Map<String, dynamic> result) {
    final totalWeeks = result['totalWeeks'] as int? ?? 0;
    final totalLessons = result['totalLessons'] as int? ?? 0;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 8),
            Text('Study Plan Created!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '✨ Your AI-powered study plan from documents is ready!',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            _buildInfoRow('Duration:', '$totalWeeks weeks'),
            _buildInfoRow('Total Lessons:', '$totalLessons lessons'),
            _buildInfoRow('Weekly Hours:', '$_weeklyStudyHours hours'),
            _buildInfoRow('Documents:', '${_selectedDocumentIds.length} files'),
            _buildInfoRow('AI Engine:', 'Claude Sonnet 4.5'),
            const SizedBox(height: 16),
            const Text(
              'Each lesson includes: detailed content, key points, examples, questions, and AI-generated images.',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop(); // Go back to timetable screen
            },
            child: const Text('View Timetable'),
          ),
        ],
      ),
    );
  }

  void _showSuccessDialog(Map<String, dynamic> timetable) {
    final dailyLessons = timetable['dailyLessons'] as List<dynamic>? ?? [];
    final totalDays = timetable['totalDays'] as int? ?? 0;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 8),
            Text('Timetable Generated!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '✨ Your AI-powered study timetable is ready!',
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            _buildInfoRow('Total Days:', '$totalDays days'),
            _buildInfoRow('Daily Lessons:', '${dailyLessons.length} lessons'),
            _buildInfoRow('Study Hours:', '$_studyHoursPerDay hours/day'),
            _buildInfoRow('AI Engine:', 'Claude Sonnet 4.5'),
            const SizedBox(height: 16),
            const Text(
              'Your timetable has been saved and is now available in the Timetable screen.',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();

              // Show marketplace suggestion
              await _showMarketplaceSuggestion(timetable);

              if (mounted) {
                Navigator.of(context).pop(); // Go back to timetable screen
              }
            },
            child: const Text('View Timetable'),
          ),
        ],
      ),
    );
  }

  /// Show dialog suggesting marketplace publishing for AI-generated timetable
  Future<void> _showMarketplaceSuggestion(
      Map<String, dynamic> timetable) async {
    final dailyLessons = timetable['dailyLessons'] as List<dynamic>? ?? [];
    final userId = Provider.of<AuthProvider>(context, listen: false).user?.id;

    if (userId == null || dailyLessons.isEmpty) return;

    // Extract subjects from exams
    final subjects = _selectedExams.map((e) => e.subject).toSet().join(', ');
    final timetableTitle = _selectedExams.length == 1
        ? '${_selectedExams.first.subject} Study Plan'
        : 'Multi-Subject Study Plan';

    if (!mounted) return;

    final shouldPublish = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: AppTheme.primaryColor,
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'AI Timetable Created!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '🎉 ${dailyLessons.length} AI-generated lessons created successfully!',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryColor.withValues(alpha: 0.1),
                    AppTheme.accentColor.withValues(alpha: 0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.primaryColor.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.store,
                        color: AppTheme.primaryColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Publish Study Deck to Marketplace',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Create flashcards from your AI timetable\n'
                    '• Share your optimized study plan\n'
                    '• Earn Learning Points (LP) from sales\n'
                    '• Help others prepare for exams\n'
                    '• Build your creator profile',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Would you like to create a study deck from "$timetableTitle" and publish it to the marketplace?',
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Maybe Later',
              style: TextStyle(
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.publish),
            label: const Text('Create & Publish Deck'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );

    if (shouldPublish == true && mounted) {
      // Generate flashcards from timetable lessons
      final flashcards = await _generateFlashcardsFromTimetable(
        timetable,
        userId,
      );

      if (flashcards.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to generate flashcards from timetable'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
        return;
      }

      final totalDays = timetable['totalDays'] as int? ?? 0;

      // Navigate to PublishScreen with pre-filled deck data
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PublishScreen(
            userId: userId,
            initialDeckCards: flashcards,
            initialTitle: timetableTitle,
            initialSubject: _selectedExams.first.subject,
            initialDescription:
                'AI-generated study deck from $totalDays-day timetable covering $subjects. '
                'Includes ${dailyLessons.length} lessons with key concepts and learning objectives.',
          ),
        ),
      );
    }
  }

  /// Generate flashcards from AI timetable lessons
  Future<List<Flashcard>> _generateFlashcardsFromTimetable(
    Map<String, dynamic> timetable,
    String userId,
  ) async {
    final flashcards = <Flashcard>[];
    final dailyLessons = timetable['dailyLessons'] as List<dynamic>? ?? [];

    // Extract flashcard-worthy content from lessons
    for (var dayData in dailyLessons) {
      final lessons = dayData['lessons'] as List<dynamic>? ?? [];

      for (var lesson in lessons) {
        final lessonMap = lesson as Map<String, dynamic>;
        final title = lessonMap['title'] as String? ?? '';
        final subject = lessonMap['subject'] as String? ?? '';
        final topic = lessonMap['topic'] as String? ?? '';
        final learningObjectives =
            lessonMap['learningObjectives'] as List<dynamic>? ?? [];

        // Create flashcard from lesson title and objectives
        if (title.isNotEmpty && learningObjectives.isNotEmpty) {
          final front = 'What are the key concepts in: $title?';
          final back = learningObjectives.take(3).join('\n• ');

          flashcards.add(Flashcard(
            id: '',
            userId: userId,
            subjectId: _selectedExams
                .firstWhere(
                  (e) => e.subject == subject,
                  orElse: () => _selectedExams.first,
                )
                .id,
            documentId: '',
            deckId: '',
            front: front,
            back: '• $back',
            topic: topic.isNotEmpty ? topic : subject,
            tags: [subject, 'AI-generated', 'timetable'],
            difficulty: 3,
            createdAt: DateTime.now(),
            nextReviewDate: DateTime.now().add(const Duration(days: 1)),
            reviewCount: 0,
            easeFactor: 2.5,
            lastRating: CardRating.good,
            interval: 1,
            repetition: 0,
            totalReviews: 0,
            correctReviews: 0,
            consecutiveCorrect: 0,
          ));
        }
      }

      // Limit to reasonable deck size
      if (flashcards.length >= 30) break;
    }

    return flashcards;
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(value),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Stack(
        children: [
          // Gradient background matching onboarding
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                  Theme.of(context)
                      .colorScheme
                      .secondary
                      .withValues(alpha: 0.1),
                  Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
                ],
              ),
            ),
          ),
          Scaffold(
            backgroundColor: Colors.transparent,
            appBar: AppBar(
              title: const Text('Generate AI Timetable'),
              elevation: 0,
              backgroundColor: Colors.transparent,
              flexibleSpace: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Theme.of(context)
                          .colorScheme
                          .primary
                          .withValues(alpha: 0.3),
                      Theme.of(context)
                          .colorScheme
                          .secondary
                          .withValues(alpha: 0.3),
                    ],
                  ),
                ),
              ),
              bottom: const TabBar(
                tabs: [
                  Tab(
                    icon: Icon(Icons.event_note),
                    text: 'From Exams',
                  ),
                  Tab(
                    icon: Icon(Icons.description),
                    text: 'From Documents',
                  ),
                ],
              ),
            ),
            body: _isLoading
                ? Center(
                    child: LoadingWidgets.mainLoader(context: context),
                  )
                : TabBarView(
                    children: [
                      // Tab 1: Exam-Based Generation
                      _buildExamBasedTab(),
                      // Tab 2: Document-Based Generation
                      _buildDocumentBasedTab(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildExamBasedTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          AnimatedCard(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).primaryColor,
                    Theme.of(context).primaryColor.withValues(alpha: 0.7),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.event_note,
                        color: Colors.white,
                        size: 32,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Exam-Based Study Plan',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Generate a timetable based on your upcoming exams',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ).animate().fadeIn().slideY(begin: -0.2),

          const SizedBox(height: 24),

          // Exam Selection
          Text(
            'Select Exams',
            style: ResponsiveTypography.headline2(context),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose the exams you want to prepare for',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),

          if (_selectedExams.isEmpty)
            AnimatedCard(
              child: Container(
                padding: const EdgeInsets.all(20),
                child: const Column(
                  children: [
                    Icon(Icons.event_busy, size: 48, color: Colors.grey),
                    SizedBox(height: 12),
                    Text(
                      'No upcoming exams found',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Add exams to your schedule first',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ..._allExams.map((exam) => AnimatedCard(
                  child: CheckboxListTile(
                    title: Text(exam.title),
                    subtitle: Text(
                      '${exam.subject} • ${exam.startTime?.toString().split(' ')[0] ?? 'TBD'}',
                    ),
                    value: _selectedExams.contains(exam),
                    onChanged: (value) {
                      setState(() {
                        if (value == true) {
                          _selectedExams.add(exam);
                        } else {
                          _selectedExams.remove(exam);
                        }
                      });
                    },
                    secondary: const Icon(Icons.school),
                  ),
                )),

          const SizedBox(height: 24),

          // Study Hours Per Day
          Text(
            'Daily Study Hours',
            style: ResponsiveTypography.headline2(context),
          ),
          const SizedBox(height: 16),

          AnimatedCard(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Hours per day:',
                        style: TextStyle(fontSize: 16),
                      ),
                      Text(
                        '$_studyHoursPerDay hours',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _studyHoursPerDay.toDouble(),
                    min: 1,
                    max: 12,
                    divisions: 11,
                    label: '$_studyHoursPerDay hours',
                    onChanged: (value) {
                      setState(() {
                        _studyHoursPerDay = value.round();
                      });
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Start Date
          Text(
            'Start Date',
            style: ResponsiveTypography.headline2(context),
          ),
          const SizedBox(height: 16),

          AnimatedCard(
            child: ListTile(
              leading: const Icon(Icons.calendar_today),
              title: const Text('Study plan start date'),
              subtitle: Text(
                _startDate.toString().split(' ')[0],
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _startDate,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (picked != null) {
                  setState(() {
                    _startDate = picked;
                  });
                }
              },
            ),
          ),

          const SizedBox(height: 32),

          // Error Message
          if (_error != null)
            AnimatedCard(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error, color: Colors.red),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 16),

          // Generate Button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isGenerating ? null : _generateTimetable,
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isGenerating
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        Text('Generating with Claude...'),
                      ],
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.auto_awesome),
                        SizedBox(width: 8),
                        Text(
                          'Generate AI Timetable',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
            ),
          ),

          const SizedBox(height: 16),

          // Info Card
          AnimatedCard(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.blue.withValues(alpha: 0.3),
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info, color: Colors.blue),
                      SizedBox(width: 8),
                      Text(
                        'How it works',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  Text(
                    '1. Claude analyzes your exam schedule and priorities\n'
                    '2. Fetches your uploaded study materials\n'
                    '3. Generates personalized daily lesson plans\n'
                    '4. Creates a complete study timetable\n'
                    '5. Adapts to your available study time',
                    style: TextStyle(fontSize: 14, height: 1.5),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildDocumentBasedTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          AnimatedCard(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.purple,
                    Colors.purple.withValues(alpha: 0.7),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.description,
                        color: Colors.white,
                        size: 32,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Document-Based Study Plan',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Generate a comprehensive study schedule from your uploaded documents',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ).animate().fadeIn().slideY(begin: -0.2),

          const SizedBox(height: 24),

          // Select Documents
          Text(
            'Select Documents',
            style: ResponsiveTypography.headline2(context),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose the documents you want to study',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 16),

          if (_userDocuments.isEmpty)
            AnimatedCard(
              child: Container(
                padding: const EdgeInsets.all(20),
                child: const Column(
                  children: [
                    Icon(Icons.description_outlined,
                        size: 48, color: Colors.grey),
                    SizedBox(height: 12),
                    Text(
                      'No documents found',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Upload documents from the upload screen',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            )
          else
            ..._userDocuments.map((doc) {
              final isSelected = _selectedDocumentIds.contains(doc['id']);
              return AnimatedCard(
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: isSelected
                          ? Colors.purple
                          : Colors.grey.withValues(alpha: 0.3),
                      width: isSelected ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: CheckboxListTile(
                    value: isSelected,
                    onChanged: (value) {
                      setState(() {
                        if (value == true) {
                          _selectedDocumentIds.add(doc['id']);
                        } else {
                          _selectedDocumentIds.remove(doc['id']);
                        }
                      });
                    },
                    title: Text(doc['fileName']),
                    subtitle: Text(
                      '${doc['subjectName']} • ${(doc['structure']?['chapters'] as List?)?.length ?? 0} chapters',
                    ),
                    secondary:
                        const Icon(Icons.description, color: Colors.purple),
                  ),
                ),
              );
            }),

          const SizedBox(height: 24),

          // Study Parameters
          Text(
            'Study Parameters',
            style: ResponsiveTypography.headline2(context),
          ),
          const SizedBox(height: 16),

          // Weekly Study Hours
          AnimatedCard(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Weekly Study Hours',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '$_weeklyStudyHours hours',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Slider(
                    value: _weeklyStudyHours.toDouble(),
                    min: 5,
                    max: 40,
                    divisions: 35,
                    label: '$_weeklyStudyHours hours/week',
                    activeColor: Colors.purple,
                    onChanged: (value) {
                      setState(() {
                        _weeklyStudyHours = value.toInt();
                      });
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Duration in Weeks
          AnimatedCard(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Study Duration',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '$_durationWeeks weeks',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Slider(
                    value: _durationWeeks.toDouble(),
                    min: 1,
                    max: 12,
                    divisions: 11,
                    label: '$_durationWeeks weeks',
                    activeColor: Colors.purple,
                    onChanged: (value) {
                      setState(() {
                        _durationWeeks = value.toInt();
                      });
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Generate Button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isGenerating ? null : _generateDocumentBasedTimetable,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isGenerating
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        Text('Generating with Claude...'),
                      ],
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.auto_awesome),
                        SizedBox(width: 8),
                        Text(
                          'Generate Study Plan',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
            ),
          ),

          const SizedBox(height: 16),

          // Info Card
          AnimatedCard(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.purple.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.purple.withValues(alpha: 0.3),
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.lightbulb, color: Colors.purple),
                      SizedBox(width: 8),
                      Text(
                        'What you get',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  Text(
                    '• AI-extracted chapter/topic structure\n'
                    '• Weekly lessons with learning goals\n'
                    '• Detailed content for each lesson\n'
                    '• Key points and practical examples\n'
                    '• Educational images (AI-generated)\n'
                    '• Assessment questions (MC, fill-in, short answer)\n'
                    '• Personalized to your learning style',
                    style: TextStyle(fontSize: 14, height: 1.5),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
