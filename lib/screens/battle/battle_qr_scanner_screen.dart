import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/enhanced_battle_service.dart';
import 'waiting_room_screen.dart';

/// QR Code Scanner for joining battles
class BattleQrScannerScreen extends StatefulWidget {
  const BattleQrScannerScreen({super.key});

  @override
  State<BattleQrScannerScreen> createState() => _BattleQrScannerScreenState();
}

class _BattleQrScannerScreenState extends State<BattleQrScannerScreen> {
  CameraController? _cameraController;
  final BarcodeScanner _barcodeScanner = BarcodeScanner(
    formats: [BarcodeFormat.qrCode],
  );
  bool _isProcessing = false;
  bool _hasScanned = false;
  String? _errorMessage;
  bool _isCameraInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _errorMessage = 'No camera available on this device';
        });
        return;
      }

      // Use the back camera
      final backCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );

      await _cameraController!.initialize();

      if (!mounted) return;

      setState(() {
        _isCameraInitialized = true;
      });

      // Start image stream for barcode detection
      _cameraController!.startImageStream(_processImage);
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to initialize camera: $e';
      });
    }
  }

  Future<void> _processImage(CameraImage image) async {
    if (_isProcessing || _hasScanned || !mounted) return;
    _isProcessing = true;

    try {
      final inputImage = _convertCameraImage(image);
      if (inputImage == null) {
        _isProcessing = false;
        return;
      }

      final barcodes = await _barcodeScanner.processImage(inputImage);

      for (final barcode in barcodes) {
        final value = barcode.rawValue;
        if (value != null && value.isNotEmpty) {
          // Check if it's a battle code (format: BATTLE_XXXXXX or just XXXXXX)
          String battleCode = value;
          if (value.startsWith('BATTLE_')) {
            battleCode = value.substring(7);
          }

          // Validate battle code format (alphanumeric, 6 chars)
          if (RegExp(r'^[A-Z0-9]{6}$').hasMatch(battleCode.toUpperCase())) {
            _hasScanned = true;
            await _cameraController?.stopImageStream();
            _joinBattle(battleCode.toUpperCase());
            return;
          }
        }
      }
    } catch (e) {
      // Silently ignore processing errors
    } finally {
      _isProcessing = false;
    }
  }

  InputImage? _convertCameraImage(CameraImage image) {
    try {
      final camera = _cameraController?.description;
      if (camera == null) return null;

      final rotation = InputImageRotationValue.fromRawValue(
        camera.sensorOrientation,
      );
      if (rotation == null) return null;

      final format = InputImageFormatValue.fromRawValue(image.format.raw);
      if (format == null) return null;

      final plane = image.planes.first;

      return InputImage.fromBytes(
        bytes: plane.bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: format,
          bytesPerRow: plane.bytesPerRow,
        ),
      );
    } catch (e) {
      return null;
    }
  }

  Future<void> _joinBattle(String code) async {
    if (!mounted) return;

    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Joining battle...',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );

    try {
      final battleService = EnhancedBattleService();
      final errorMessage = await battleService.joinBattleWithCode(code);

      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog

      if (errorMessage == null) {
        // Success - get battle ID from code and navigate to waiting room
        final battleId = await _getBattleIdFromCode(code);
        if (battleId != null && mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => WaitingRoomScreen(battleId: battleId),
            ),
          );
        } else {
          _showError('Failed to get battle details');
          _resetScanner();
        }
      } else {
        _showError(errorMessage);
        _resetScanner();
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // Close loading dialog
      _showError('Failed to join battle: $e');
      _resetScanner();
    }
  }

  Future<String?> _getBattleIdFromCode(String code) async {
    try {
      final codeDoc = await FirebaseFirestore.instance
          .collection('battle_codes')
          .where('code', isEqualTo: code.toUpperCase())
          .limit(1)
          .get();

      if (codeDoc.docs.isNotEmpty) {
        return codeDoc.docs.first.data()['battleId'] as String?;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  void _resetScanner() {
    setState(() {
      _hasScanned = false;
    });
    _cameraController?.startImageStream(_processImage);
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        action: SnackBarAction(
          label: 'Retry',
          textColor: Colors.white,
          onPressed: () {
            setState(() {
              _hasScanned = false;
            });
            _cameraController?.startImageStream(_processImage);
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _barcodeScanner.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
              ],
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: Text(
              'Scan Battle QR Code',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: IconThemeData(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          body: _buildBody(),
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    if (!_isCameraInitialized) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Initializing camera...',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Camera preview
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: CameraPreview(_cameraController!),
                ),
              ),
              // Scanning overlay
              Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary,
                    width: 3,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Stack(
                  children: [
                    // Corner indicators
                    Positioned(
                      top: 0,
                      left: 0,
                      child: _buildCorner(Alignment.topLeft),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: _buildCorner(Alignment.topRight),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      child: _buildCorner(Alignment.bottomLeft),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: _buildCorner(Alignment.bottomRight),
                    ),
                  ],
                ),
              ),
              // Scanning animation
              if (!_hasScanned)
                Positioned(
                  child: Container(
                    width: 250,
                    height: 2,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          Theme.of(context).colorScheme.primary,
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        // Instructions
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .surface
                      .withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Point your camera at a battle QR code to join instantly',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: Icon(
                  Icons.keyboard,
                  color: Theme.of(context).colorScheme.primary,
                ),
                label: Text(
                  'Enter code manually instead',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCorner(Alignment alignment) {
    final isTop =
        alignment == Alignment.topLeft || alignment == Alignment.topRight;
    final isLeft =
        alignment == Alignment.topLeft || alignment == Alignment.bottomLeft;

    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        border: Border(
          top: isTop
              ? BorderSide(
                  color: Theme.of(context).colorScheme.primary,
                  width: 4,
                )
              : BorderSide.none,
          bottom: !isTop
              ? BorderSide(
                  color: Theme.of(context).colorScheme.primary,
                  width: 4,
                )
              : BorderSide.none,
          left: isLeft
              ? BorderSide(
                  color: Theme.of(context).colorScheme.primary,
                  width: 4,
                )
              : BorderSide.none,
          right: !isLeft
              ? BorderSide(
                  color: Theme.of(context).colorScheme.primary,
                  width: 4,
                )
              : BorderSide.none,
        ),
      ),
    );
  }
}
