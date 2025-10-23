// ignore_for_file: duplicate_import
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:provider/provider.dart';
import '../../providers/exam_provider.dart';
import '../../models/exam.dart';
import '../../widgets/universal/universal_flashcard_deck.dart';
import '../../widgets/ui/glass_card.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class ProctoredExamFlashcardScreen extends StatefulWidget {
  const ProctoredExamFlashcardScreen({
    super.key,
    required this.exam,
  });
  final Exam exam;

  @override
  State<ProctoredExamFlashcardScreen> createState() =>
      _ProctoredExamFlashcardScreenState();
}

class _ProctoredExamFlashcardScreenState
    extends State<ProctoredExamFlashcardScreen> with WidgetsBindingObserver {
  late CameraController _cameraController;
  bool _isCameraInitialized = false;
  bool _isExamStarted = false;
  bool _isExamCompleted = false;
  Timer? _proctoringTimer;
  Timer? _examTimer;
  Duration _timeRemaining = Duration.zero;
  final Map<int, String> _answers = {};
  // ignore: unused_field
  final int _currentQuestionIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
    _timeRemaining = Duration(minutes: widget.exam.durationMinutes);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController.dispose();
    _proctoringTimer?.cancel();
    _examTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      // Log suspicious activity
      _logSuspiciousActivity('App backgrounded during exam');
    }
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isNotEmpty) {
        _cameraController = CameraController(
          cameras.first,
          ResolutionPreset.medium,
          enableAudio: false,
        );
        await _cameraController.initialize();
        setState(() {
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      print('Error initializing camera: $e');
    }
  }

  void _startExam() {
    setState(() {
      _isExamStarted = true;
    });

    _startExamTimer();
    _startProctoring();
  }

  void _startExamTimer() {
    _examTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _timeRemaining = _timeRemaining - const Duration(seconds: 1);
          if (_timeRemaining.isNegative) {
            _timeRemaining = Duration.zero;
            _submitExam();
          }
        });
      }
    });
  }

  void _startProctoring() {
    _proctoringTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      // Take periodic screenshots for proctoring
      _takeProctoringScreenshot();
    });
  }

  void _takeProctoringScreenshot() {
    if (_isCameraInitialized && _cameraController.value.isInitialized) {
      _cameraController.takePicture().then((image) {
        // Process the image for proctoring analysis
        _analyzeProctoringImage(image);
      });
    }
  }

  void _analyzeProctoringImage(XFile image) {
    // Implement proctoring analysis logic
    // This would typically involve:
    // 1. Face detection
    // 2. Eye tracking
    // 3. Object detection
    // 4. Suspicious activity detection
  }

  void _logSuspiciousActivity(String activity) {
    // Log suspicious activity for review
    print('Suspicious activity detected: $activity');
  }

  void _submitAnswer(String answer, int index) {
    setState(() {
      _answers[index] = answer;
    });
  }

  void _submitExam() {
    setState(() {
      _isExamCompleted = true;
    });

    _proctoringTimer?.cancel();
    _examTimer?.cancel();

    // Submit exam results
    final examProvider = Provider.of<ExamProvider>(context, listen: false);
    examProvider.submitExam(
        widget.exam.id, _answers.map((k, v) => MapEntry(k.toString(), v)));

    // Navigate to results screen
    Navigator.pushReplacementNamed(
      context,
      '/exam-results',
      arguments: {
        'examId': widget.exam.id,
        'answers': _answers,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    if (!_isCameraInitialized) {
      return Scaffold(
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          decoration: BoxDecoration(
            gradient: gradientProvider.currentGradient,
          ),
          child: const Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    if (!_isExamStarted) {
      return _buildExamStartScreen();
    }

    if (_isExamCompleted) {
      return _buildExamCompletedScreen();
    }

    return _buildExamScreen();
  }

  Widget _buildExamStartScreen() {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Proctored Exam',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.security,
              size: 80,
              color: Colors.orange,
            ),
            const SizedBox(height: 24),
            const Text(
              'Proctored Exam',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.exam.title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'This exam is proctored and monitored. Please ensure:',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('• Your face is visible in the camera'),
                Text('• You are in a quiet, well-lit environment'),
                Text('• No other people are in the room'),
                Text('• No external devices or materials are used'),
                Text('• You maintain eye contact with the screen'),
              ],
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _startExam,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text(
                  'Start Proctored Exam',
                  style: TextStyle(fontSize: 18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExamScreen() {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.exam.title),
        automaticallyImplyLeading: false,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.timer, size: 16, color: Colors.red),
                const SizedBox(width: 4),
                Text(
                  '${_timeRemaining.inMinutes}:${(_timeRemaining.inSeconds % 60).toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Row(
        children: [
          // Main exam content
          Expanded(
            flex: 3,
            child: UniversalFlashcardDeck(
              questions: widget.exam.questions
                  .map((q) => <String, dynamic>{
                        'id': q.id,
                        'question': q.question,
                        'options': q.options,
                        'correctAnswer': q.correctAnswer,
                        'explanation': q.explanation,
                        'difficulty': q.difficulty,
                        'topic': q.topic,
                      })
                  .toList(),
              timePerQuestion: Duration(minutes: widget.exam.durationMinutes),
              onAnswerSubmitted: _submitAnswer,
              onDeckCompleted: _submitExam,
              showExplanations:
                  false, // Don't show explanations during proctored exam
              allowFlip: false, // Don't allow flipping during proctored exam
              mode: 'exam',
              autoAdvance: false, // Manual navigation for proctored exams
            ),
          ),

          // Proctoring camera
          Container(
            width: 200,
            decoration: BoxDecoration(
              color: Colors.black,
              border: Border.all(color: Colors.red, width: 2),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  color: Colors.red,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.videocam, color: Colors.white, size: 16),
                      SizedBox(width: 4),
                      Text(
                        'PROCTORING ACTIVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _isCameraInitialized
                      ? CameraPreview(_cameraController)
                      : const Center(
                          child: Text(
                            'Camera not available',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExamCompletedScreen() {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Exam Completed',
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        automaticallyImplyLeading: false,
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_circle,
              size: 80,
              color: Colors.green,
            ),
            SizedBox(height: 24),
            Text(
              'Exam Submitted Successfully',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Your exam has been submitted and is being reviewed.',
              style: TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}
