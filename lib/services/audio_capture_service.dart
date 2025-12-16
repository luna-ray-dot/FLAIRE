import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:record/record.dart';
import 'package:permission_handler/permission_handler.dart';
import '../utils/logger.dart';

/// Audio capture service for real-time microphone input
/// Optimized for Gemini Live API audio streaming (16kHz, 16-bit PCM, mono)
///
/// Features:
/// - Real-time PCM audio capture
/// - Audio level monitoring for visualization
/// - Permission handling (iOS/Android)
/// - Stream-based output for WebSocket transmission
/// - Configurable sample rate and format
/// - Desktop fallback mode for testing
class AudioCaptureService {
  final AudioRecorder _recorder = AudioRecorder();
  StreamController<Uint8List>? _audioStreamController;
  StreamSubscription<Uint8List>? _recordingSubscription;

  bool _isRecording = false;
  double _currentLevel = 0.0;
  Timer? _levelMonitorTimer;

  // Desktop mode detection
  static final bool _isDesktop =
      Platform.isLinux || Platform.isWindows || Platform.isMacOS;
  final Random _random = Random();

  // Audio configuration for Gemini Live API
  static const int defaultSampleRate = 16000; // 16kHz for Gemini Live API
  static const int defaultChannels = 1; // Mono
  static const int defaultBitDepth = 16; // 16-bit PCM
  static const int chunkDurationMs = 100; // 100ms chunks

  /// Check if currently recording
  bool get isRecording => _isRecording;

  /// Get current audio level (0.0 to 1.0)
  /// On desktop, returns simulated levels for UI testing
  double get currentLevel {
    if (_isDesktop && _isRecording) {
      // Simulate varying audio levels for desktop testing
      // This makes the waveform animate so you can see it's working
      return _currentLevel;
    }
    return _currentLevel;
  }

  /// Request microphone permission
  Future<bool> requestPermission() async {
    try {
      Logger.info('Requesting microphone permission...');

      // Desktop: Skip permission check, assume granted
      if (_isDesktop) {
        Logger.info('✅ Desktop mode - microphone permission assumed');
        return true;
      }

      final status = await Permission.microphone.request();

      if (status.isGranted) {
        Logger.info('✅ Microphone permission granted');
        return true;
      } else if (status.isDenied) {
        Logger.warning('⚠️ Microphone permission denied');
        return false;
      } else if (status.isPermanentlyDenied) {
        Logger.error('❌ Microphone permission permanently denied');
        // Open app settings for user to enable manually
        await openAppSettings();
        return false;
      }

      return false;
    } catch (e) {
      Logger.error('Error requesting microphone permission: $e');
      return false;
    }
  }

  /// Check if microphone permission is granted
  Future<bool> hasPermission() async {
    try {
      // Desktop: Assume permission granted
      if (_isDesktop) {
        return true;
      }
      final status = await Permission.microphone.status;
      return status.isGranted;
    } catch (e) {
      Logger.error('Error checking microphone permission: $e');
      // On desktop, return true to allow testing
      return _isDesktop;
    }
  }

  /// Start capturing audio from microphone
  ///
  /// Returns a stream of PCM audio chunks (Uint8List)
  /// Each chunk is approximately [chunkDurationMs] milliseconds of audio
  ///
  /// Audio format: 16kHz, 16-bit, mono PCM (Gemini Live API requirement)
  Future<Stream<Uint8List>> startCapture({
    int sampleRate = defaultSampleRate,
    int channels = defaultChannels,
    int bitDepth = defaultBitDepth,
  }) async {
    if (_isRecording) {
      Logger.warning('Already recording');
      return _audioStreamController!.stream;
    }

    try {
      // Check permission first
      final hasPermission = await this.hasPermission();
      if (!hasPermission) {
        final granted = await requestPermission();
        if (!granted) {
          throw Exception('Microphone permission not granted');
        }
      }

      // Check if recorder is available
      final isAvailable = await _recorder.hasPermission();
      if (!isAvailable) {
        throw Exception('Audio recorder not available');
      }

      Logger.info('Starting audio capture...');
      Logger.info(
          'Config: ${sampleRate}Hz, $bitDepth-bit, $channels channel(s)');

      // Create stream controller
      _audioStreamController = StreamController<Uint8List>.broadcast();

      // Configure recording settings for Gemini Live API (16kHz)
      const config = RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: defaultSampleRate, // 16kHz for Gemini
        numChannels: defaultChannels,
        bitRate: 256000, // 16kHz * 16-bit = 256 kbps
        autoGain: true, // Enable automatic gain control
        echoCancel: true, // Enable echo cancellation
        noiseSuppress: true, // Enable noise suppression
      );

      // Start recording to stream
      final stream = await _recorder.startStream(config);

      // Listen to audio stream and forward to controller
      _recordingSubscription = stream.listen(
        (data) {
          if (_audioStreamController != null &&
              !_audioStreamController!.isClosed) {
            _audioStreamController!.add(Uint8List.fromList(data));
          }
        },
        onError: (error) {
          Logger.error('Recording stream error: $error');
          _audioStreamController?.addError(error);
        },
        onDone: () {
          Logger.info('Recording stream completed');
          _audioStreamController?.close();
        },
      );

      _isRecording = true;

      // Start audio level monitoring
      _startLevelMonitoring();

      Logger.info('✅ Audio capture started');

      return _audioStreamController!.stream;
    } catch (e) {
      Logger.error('Failed to start audio capture: $e');
      _isRecording = false;
      await _audioStreamController?.close();
      _audioStreamController = null;
      rethrow;
    }
  }

  /// Stop capturing audio
  Future<void> stopCapture() async {
    if (!_isRecording) {
      Logger.warning('Not currently recording');
      return;
    }

    try {
      Logger.info('Stopping audio capture...');

      // Stop level monitoring
      _levelMonitorTimer?.cancel();
      _levelMonitorTimer = null;

      // Cancel recording subscription
      await _recordingSubscription?.cancel();
      _recordingSubscription = null;

      // Stop recorder
      await _recorder.stop();

      // Close stream controller
      await _audioStreamController?.close();
      _audioStreamController = null;

      _isRecording = false;
      _currentLevel = 0.0;

      Logger.info('✅ Audio capture stopped');
    } catch (e) {
      Logger.error('Error stopping audio capture: $e');
      _isRecording = false;
    }
  }

  /// Pause audio capture (keeps stream open)
  Future<void> pauseCapture() async {
    if (!_isRecording) return;

    try {
      await _recorder.pause();
      Logger.info('Audio capture paused');
    } catch (e) {
      Logger.error('Error pausing audio capture: $e');
    }
  }

  /// Resume audio capture
  Future<void> resumeCapture() async {
    if (!_isRecording) return;

    try {
      await _recorder.resume();
      Logger.info('Audio capture resumed');
    } catch (e) {
      Logger.error('Error resuming audio capture: $e');
    }
  }

  /// Start monitoring audio levels for visualization
  void _startLevelMonitoring() {
    _levelMonitorTimer?.cancel();

    _levelMonitorTimer = Timer.periodic(
      const Duration(milliseconds: 50), // Update level 20 times per second
      (_) async {
        try {
          // Desktop mode: Simulate audio levels for UI testing
          if (_isDesktop) {
            // Generate smooth varying levels to simulate speech patterns
            final baseLevel = 0.1 + _random.nextDouble() * 0.4;
            // Add some random spikes to simulate talking
            final spike =
                _random.nextDouble() > 0.7 ? _random.nextDouble() * 0.3 : 0.0;
            _currentLevel = (baseLevel + spike).clamp(0.0, 1.0);
            return;
          }

          final amplitude = await _recorder.getAmplitude();

          // Normalize amplitude to 0.0-1.0 range
          // Amplitude is in dB, typically -160dB (silence) to 0dB (max)
          final normalizedLevel = (amplitude.current + 160) / 160;
          _currentLevel = normalizedLevel.clamp(0.0, 1.0);
        } catch (e) {
          // Silently ignore errors during level monitoring
          _currentLevel = 0.0;
        }
      },
    );
  }

  /// Get current audio level (0.0 to 1.0)
  /// Useful for real-time waveform visualization
  Future<double> getAudioLevel() async {
    if (!_isRecording) return 0.0;

    try {
      final amplitude = await _recorder.getAmplitude();
      final normalizedLevel = (amplitude.current + 160) / 160;
      return normalizedLevel.clamp(0.0, 1.0);
    } catch (e) {
      return 0.0;
    }
  }

  /// Check if audio recorder is available on this device
  Future<bool> isAvailable() async {
    try {
      return await _recorder.hasPermission();
    } catch (e) {
      Logger.error('Error checking recorder availability: $e');
      return false;
    }
  }

  /// Get list of available audio input devices
  Future<List<InputDevice>> listInputDevices() async {
    try {
      final devices = await _recorder.listInputDevices();
      return devices;
    } catch (e) {
      Logger.error('Error listing input devices: $e');
      return [];
    }
  }

  /// Dispose service and clean up resources
  Future<void> dispose() async {
    await stopCapture();
    await _recorder.dispose();
  }
}

/// Audio input device model
class AudioInputDevice {
  final String id;
  final String name;
  final bool isDefault;

  AudioInputDevice({
    required this.id,
    required this.name,
    this.isDefault = false,
  });

  @override
  String toString() =>
      'AudioInputDevice(id: $id, name: $name, isDefault: $isDefault)';
}
