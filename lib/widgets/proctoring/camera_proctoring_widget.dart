import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:flaire/services/proctoring_service.dart';
import 'package:flaire/models/proctoring_setting.dart';

/// Camera widget for ML Kit-based proctoring during exams
/// Monitors face detection, gaze, and multiple person detection
class CameraProctoringWidget extends StatefulWidget {
  final String examId;
  final String examSubmissionId;
  final ProctoringSetting settings;
  final VoidCallback? onViolationDetected;

  const CameraProctoringWidget({
    super.key,
    required this.examId,
    required this.examSubmissionId,
    required this.settings,
    this.onViolationDetected,
  });

  @override
  State<CameraProctoringWidget> createState() => _CameraProctoringWidgetState();
}

class _CameraProctoringWidgetState extends State<CameraProctoringWidget> {
  CameraController? _cameraController;
  final ProctoringService _proctoringService = ProctoringService();

  // ML Kit face detector
  late FaceDetector _faceDetector;

  // State
  bool _isProcessing = false;
  bool _cameraInitialized = false;
  int _faceCount = 0;
  bool _facePresent = false;
  double? _headYaw;
  double? _headPitch;
  String? _statusMessage;
  Color _statusColor = Colors.green;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _initializeFaceDetector();
  }

  Future<void> _initializeCamera() async {
    try {
      // Get available cameras
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _statusMessage = 'No camera available';
          _statusColor = Colors.red;
        });
        return;
      }

      // Use front camera for proctoring
      final frontCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      // Initialize camera controller
      _cameraController = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await _cameraController!.initialize();

      if (!mounted) return;

      setState(() {
        _cameraInitialized = true;
        _statusMessage = 'Camera ready';
        _statusColor = Colors.green;
      });

      // Start face detection monitoring
      _startFaceDetectionMonitoring();
    } catch (e) {
      setState(() {
        _statusMessage = 'Camera error: $e';
        _statusColor = Colors.red;
      });
    }
  }

  void _initializeFaceDetector() {
    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        performanceMode: FaceDetectorMode.fast,
        enableContours: false,
        enableClassification: true,
        enableLandmarks: true,
        enableTracking: true,
      ),
    );
  }

  void _startFaceDetectionMonitoring() {
    if (!widget.settings.requireFaceDetection) return;

    // Start periodic face detection
    Future.doWhile(() async {
      if (!mounted || !_cameraInitialized) return false;

      await Future.delayed(
        Duration(seconds: widget.settings.faceDetectionIntervalSeconds),
      );

      if (!_isProcessing && mounted) {
        await _detectFaces();
      }

      return mounted;
    });
  }

  Future<void> _detectFaces() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      // Capture image from camera
      final image = await _cameraController!.takePicture();

      // Create InputImage for ML Kit
      final inputImage = InputImage.fromFilePath(image.path);

      // Detect faces
      final faces = await _faceDetector.processImage(inputImage);

      if (!mounted) return;

      setState(() {
        _faceCount = faces.length;
        _facePresent = faces.isNotEmpty;
      });

      // Handle violations
      if (faces.isEmpty) {
        // No face detected
        await _handleNoFace();
      } else if (faces.length > 1) {
        // Multiple faces detected
        await _handleMultipleFaces(faces.length);
      } else {
        // Single face - check gaze/head pose
        final face = faces.first;
        _headYaw = face.headEulerAngleY;
        _headPitch = face.headEulerAngleX;

        setState(() {
          _statusMessage = 'Face detected';
          _statusColor = Colors.green;
        });

        // Check if looking away
        if (_headYaw != null && _headPitch != null) {
          final lookingAway = _headYaw!.abs() > 30 || _headPitch!.abs() > 30;
          if (lookingAway) {
            await _handleLookingAway();
          }
        }

        // Face state is automatically tracked by the violation handlers
      }
    } catch (e) {
      debugPrint('Face detection error: $e');
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  Future<void> _handleNoFace() async {
    setState(() {
      _statusMessage = '⚠️ No face detected';
      _statusColor = Colors.orange;
    });

    await _proctoringService.handleNoFaceDetected(
      examId: widget.examId,
      examSubmissionId: widget.examSubmissionId,
    );

    widget.onViolationDetected?.call();
  }

  Future<void> _handleMultipleFaces(int count) async {
    setState(() {
      _statusMessage = '🚫 Multiple faces detected ($count)';
      _statusColor = Colors.red;
    });

    await _proctoringService.handleMultipleFacesDetected(
      examId: widget.examId,
      examSubmissionId: widget.examSubmissionId,
      faceCount: count,
      settings: widget.settings,
    );

    widget.onViolationDetected?.call();
  }

  Future<void> _handleLookingAway() async {
    setState(() {
      _statusMessage = '⚠️ Looking away detected';
      _statusColor = Colors.orange;
    });

    // Log looking away as a low severity event
    await _proctoringService.logEvent(
      examId: widget.examId,
      studentId: '', // Will be filled by service from FirebaseAuth
      examSubmissionId: widget.examSubmissionId,
      type: ProctoringEventType.lookingAway,
      description: 'Student looking away (yaw: $_headYaw, pitch: $_headPitch)',
      severity: ProctoringEventSeverity.low,
    );

    widget.onViolationDetected?.call();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _faceDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_cameraInitialized) {
      return _buildLoadingView();
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1D1E33),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _statusColor, width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Camera preview
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            child: AspectRatio(
              aspectRatio: _cameraController!.value.aspectRatio,
              child: CameraPreview(_cameraController!),
            ),
          ),

          // Status bar
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _statusColor.withOpacity(0.1),
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(14)),
            ),
            child: Row(
              children: [
                Icon(
                  _facePresent ? Icons.face : Icons.face_outlined,
                  color: _statusColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _statusMessage ?? 'Monitoring...',
                    style: TextStyle(
                      color: _statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (_faceCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _faceCount == 1 ? Colors.green : Colors.red,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$_faceCount ${_faceCount == 1 ? 'face' : 'faces'}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Debug info (optional)
          if (_headYaw != null && _headPitch != null)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Text(
                'Yaw: ${_headYaw!.toStringAsFixed(1)}° | Pitch: ${_headPitch!.toStringAsFixed(1)}°',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 10,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLoadingView() {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: const Color(0xFF1D1E33),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              color: Color(0xFFEB1555),
            ),
            const SizedBox(height: 16),
            Text(
              _statusMessage ?? 'Initializing camera...',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
