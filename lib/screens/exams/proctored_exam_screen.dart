import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:provider/provider.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../../providers/exam_provider.dart';
import '../../models/exam.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';
import '../../utils/logger.dart';

class ProctoredExamScreen extends StatefulWidget {
  const ProctoredExamScreen({
    super.key,
    required this.exam,
  });
  final Exam exam;

  @override
  State<ProctoredExamScreen> createState() => _ProctoredExamScreenState();
}

class _ProctoredExamScreenState extends State<ProctoredExamScreen>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized = false;
  bool _isExamStarted = false;
  int _currentQuestionIndex = 0;
  final Map<int, String> _answers = {};
  Timer? _examTimer;
  Timer? _faceDetectionTimer;
  int _timeRemaining = 0;
  String _proctoringStatus = 'Initializing...';
  final List<Map<String, dynamic>> _suspiciousActivities = [];

  // Face detection
  FaceDetector? _faceDetector;
  int _noFaceDetectedCount = 0;
  int _multipleFacesCount = 0;
  int _lookingAwayCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timeRemaining = widget.exam.durationMinutes * 60;
    _initializeFaceDetector();
    _initializeCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    _examTimer?.cancel();
    _faceDetectionTimer?.cancel();
    _faceDetector?.close();
    super.dispose();
  }

  void _initializeFaceDetector() {
    final options = FaceDetectorOptions(
      enableContours: true,
      enableClassification: true,
      enableTracking: true,
      performanceMode: FaceDetectorMode.fast,
    );
    _faceDetector = FaceDetector(options: options);
    Logger.info('Face detector initialized');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _recordSuspiciousActivity(
        'App minimized or backgrounded during exam',
        severity: 'critical',
      );
    }
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras!.isNotEmpty) {
        _cameraController = CameraController(
          _cameras![0],
          ResolutionPreset.medium,
          enableAudio: false,
        );

        await _cameraController!.initialize();
        setState(() {
          _isCameraInitialized = true;
          _proctoringStatus = 'Camera ready';
        });
      } else {
        setState(() {
          _proctoringStatus = 'No camera available';
        });
      }
    } catch (e) {
      setState(() {
        _proctoringStatus = 'Camera error: $e';
      });
    }
  }

  void _startExam() {
    setState(() {
      _isExamStarted = true;
      _proctoringStatus = 'Exam in progress';
    });

    // Start exam timer
    _examTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeRemaining > 0) {
        setState(() {
          _timeRemaining--;
        });
      } else {
        _submitExam();
      }
    });

    // Start face detection every 2 seconds
    _faceDetectionTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      _performFaceDetection();
    });

    // Start proctoring
    context.read<ExamProvider>().startExam(examId: widget.exam.id);
  }

  void _submitAnswer(String answer) {
    setState(() {
      _answers[_currentQuestionIndex] = answer;
    });
  }

  void _nextQuestion() {
    if (_currentQuestionIndex < widget.exam.questions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
      });
    } else {
      _submitExam();
    }
  }

  void _previousQuestion() {
    if (_currentQuestionIndex > 0) {
      setState(() {
        _currentQuestionIndex--;
      });
    }
  }

  void _submitExam() {
    _examTimer?.cancel();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Submit Exam'),
        content: const Text(
            'Are you sure you want to submit your exam? You cannot change your answers after submission.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _resumeExam();
            },
            child: const Text('Continue'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _confirmSubmit();
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  void _resumeExam() {
    _examTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeRemaining > 0) {
        setState(() {
          _timeRemaining--;
        });
      } else {
        _submitExam();
      }
    });
  }

  void _confirmSubmit() {
    // Stop face detection
    _faceDetectionTimer?.cancel();

    // Prepare proctoring summary
    final proctoringData = {
      'suspiciousActivities': _suspiciousActivities,
      'totalSuspiciousCount': _suspiciousActivities.length,
      'noFaceDetections': _noFaceDetectedCount,
      'multipleFaceDetections': _multipleFacesCount,
      'lookingAwayDetections': _lookingAwayCount,
      'examDuration': widget.exam.durationMinutes * 60 - _timeRemaining,
    };

    Logger.info(
        'Exam submission with ${_suspiciousActivities.length} suspicious activities');

    // Submit exam with proctoring data
    context.read<ExamProvider>().submitExam(
          widget.exam.id,
          _answers.map((key, value) => MapEntry(key.toString(), value)),
          proctoringData: proctoringData,
        );

    // Show results
    Navigator.pop(context);
    _showExamResults();
  }

  void _showExamResults() {
    // This would show exam results
    // Implementation depends on your results screen
  }

  void _recordSuspiciousActivity(String activity,
      {String severity = 'medium'}) {
    final activityData = {
      'activity': activity,
      'timestamp': DateTime.now().toIso8601String(),
      'severity': severity, // low, medium, high, critical
      'questionNumber': _currentQuestionIndex + 1,
    };

    setState(() {
      _suspiciousActivities.add(activityData);
    });

    Logger.warning('Suspicious activity detected: $activity');

    // Show warning with color based on severity
    final color = severity == 'critical'
        ? Colors.red[900]!
        : severity == 'high'
            ? Colors.red
            : severity == 'medium'
                ? Colors.orange
                : Colors.yellow[700]!;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('⚠️ Warning: $activity'),
        backgroundColor: color,
        duration: Duration(seconds: severity == 'critical' ? 5 : 3),
      ),
    );
  }

  Future<void> _performFaceDetection() async {
    if (_cameraController == null ||
        !_cameraController!.value.isInitialized ||
        _faceDetector == null) {
      return;
    }

    try {
      // Capture image from camera
      final image = await _cameraController!.takePicture();
      final inputImage = InputImage.fromFilePath(image.path);

      // Detect faces
      final faces = await _faceDetector!.processImage(inputImage);

      // Analyze face detection results
      if (faces.isEmpty) {
        _noFaceDetectedCount++;
        if (_noFaceDetectedCount >= 3) {
          // 3 consecutive detections = 6 seconds
          _recordSuspiciousActivity(
            'No face detected for ${_noFaceDetectedCount * 2} seconds',
            severity: _noFaceDetectedCount >= 5 ? 'high' : 'medium',
          );
        }
        setState(() {
          _proctoringStatus = '⚠️ No face detected';
        });
      } else if (faces.length > 1) {
        _multipleFacesCount++;
        _recordSuspiciousActivity(
          'Multiple faces detected (${faces.length} faces)',
          severity: 'high',
        );
        setState(() {
          _proctoringStatus = '⚠️ Multiple faces detected';
        });
      } else {
        // Exactly one face detected - analyze head pose
        final face = faces.first;
        _noFaceDetectedCount = 0; // Reset counter

        // Check head rotation (looking away)
        // Yaw: horizontal rotation (left/right)
        // Pitch: vertical rotation (up/down)
        final yaw = face.headEulerAngleY ?? 0;
        final pitch = face.headEulerAngleX ?? 0;

        if (yaw.abs() > 30 || pitch.abs() > 20) {
          _lookingAwayCount++;
          if (_lookingAwayCount >= 2) {
            _recordSuspiciousActivity(
              'Looking away from screen (yaw: ${yaw.toStringAsFixed(1)}°, pitch: ${pitch.toStringAsFixed(1)}°)',
              severity: _lookingAwayCount >= 5 ? 'medium' : 'low',
            );
          }
          setState(() {
            _proctoringStatus = '⚠️ Please look at the screen';
          });
        } else {
          _lookingAwayCount = 0; // Reset counter
          setState(() {
            _proctoringStatus = '✓ Face detected';
          });
        }
      }
    } catch (e) {
      Logger.error('Face detection error: $e');
      // Don't penalize for technical errors
    }
  }

  String _formatTime(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final secs = seconds % 60;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    } else {
      return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    if (!_isCameraInitialized) {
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
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          decoration: BoxDecoration(
            gradient: gradientProvider.currentGradient,
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                const Text('Initializing camera...'),
                const SizedBox(height: 8),
                Text(
                  _proctoringStatus,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!_isExamStarted) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            'Proctored Exam',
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
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              // Camera preview
              Container(
                height: 200,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CameraPreview(_cameraController!),
                ),
              ),

              const SizedBox(height: 24),

              // Exam instructions
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Exam Instructions',
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                          '• Keep your face visible to the camera at all times'),
                      const Text(
                          '• Do not look away from the screen for extended periods'),
                      const Text(
                          '• Do not use any external devices or materials'),
                      const Text(
                          '• Do not minimize the app or switch to other applications'),
                      const Text(
                          '• Answer all questions within the time limit'),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Proctoring status
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.camera_alt, color: Colors.blue),
                    const SizedBox(width: 8),
                    Text('Proctoring Status: $_proctoringStatus'),
                  ],
                ),
              ),

              const Spacer(),

              // Start exam button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _startExam,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Start Exam'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Exam in progress
    final question = widget.exam.questions[_currentQuestionIndex];

    return Scaffold(
      appBar: AppBar(
        title: Text(
            'Question ${_currentQuestionIndex + 1} of ${widget.exam.questions.length}'),
        automaticallyImplyLeading: false,
        actions: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: _timeRemaining <= 300 ? Colors.red : Colors.blue,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _formatTime(_timeRemaining),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Row(
        children: [
          // Main exam content
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Question
                  Card(
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Question ${_currentQuestionIndex + 1}',
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            question.question,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                          if (question.topic.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .primaryContainer,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                question.topic,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onPrimaryContainer,
                                      fontWeight: FontWeight.w500,
                                    ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Answer options
                  if (question.type == 'multiple_choice') ...[
                    Expanded(
                      child: ListView.builder(
                        itemCount: question.options.length,
                        itemBuilder: (context, index) {
                          final option = question.options[index];
                          final isSelected =
                              _answers[_currentQuestionIndex] == option;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Card(
                              elevation: isSelected ? 8 : 2,
                              color: isSelected
                                  ? Theme.of(context)
                                      .colorScheme
                                      .primaryContainer
                                  : null,
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: isSelected
                                      ? Theme.of(context).colorScheme.primary
                                      : Colors.grey[300],
                                  child: Text(
                                    String.fromCharCode(
                                        65 + index), // A, B, C, D
                                    style: TextStyle(
                                      color: isSelected
                                          ? Colors.white
                                          : Colors.grey[600],
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                title: Text(option),
                                onTap: () => _submitAnswer(option),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ] else ...[
                    Expanded(
                      child: TextField(
                        decoration: const InputDecoration(
                          hintText: 'Enter your answer here...',
                          border: OutlineInputBorder(),
                        ),
                        maxLines: 10,
                        onChanged: (value) => _submitAnswer(value),
                      ),
                    ),
                  ],

                  // Navigation buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ElevatedButton(
                        onPressed: _currentQuestionIndex > 0
                            ? _previousQuestion
                            : null,
                        child: const Text('Previous'),
                      ),
                      ElevatedButton(
                        onPressed: _nextQuestion,
                        child: Text(_currentQuestionIndex <
                                widget.exam.questions.length - 1
                            ? 'Next'
                            : 'Submit Exam'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Proctoring panel
          Container(
            width: 200,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              border: Border(
                left: BorderSide(
                  color: Theme.of(context)
                      .colorScheme
                      .outline
                      .withValues(alpha: 0.2),
                ),
              ),
            ),
            child: Column(
              children: [
                // Camera preview
                Container(
                  height: 150,
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CameraPreview(_cameraController!),
                  ),
                ),

                // Proctoring status
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Proctoring Status',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _proctoringStatus,
                          style: const TextStyle(
                            color: Colors.green,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Suspicious activities
                if (_suspiciousActivities.isNotEmpty) ...[
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Warnings',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: ListView.builder(
                              itemCount: _suspiciousActivities.length,
                              itemBuilder: (context, index) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    '• ${_suspiciousActivities[index]}',
                                    style: const TextStyle(
                                      color: Colors.red,
                                      fontSize: 10,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
