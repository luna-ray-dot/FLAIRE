import 'dart:async';
import 'dart:typed_data';
import 'package:just_audio/just_audio.dart';
import '../utils/logger.dart';

/// Audio playback service for streaming AI audio responses
/// Optimized for Gemini Live API audio output (24kHz, 16-bit PCM, mono)
///
/// Features:
/// - Stream-based audio playback
/// - Low-latency buffering
/// - Volume control
/// - Playback state monitoring
/// - Stop/pause/resume controls
class AudioPlaybackService {
  final AudioPlayer _player = AudioPlayer();
  StreamController<Uint8List>? _audioBufferController;

  bool _isPlaying = false;
  bool _isPaused = false;
  double _volume = 0.8;

  // Buffer management
  final List<Uint8List> _audioQueue = [];
  bool _isProcessingQueue = false;
  Timer? _queueProcessTimer;

  // Audio configuration (must match Gemini Live API output)
  static const int sampleRate = 24000; // 24kHz output from Gemini
  static const int channels = 1; // Mono
  static const int bitDepth = 16; // 16-bit PCM
  static const int bufferSizeMs = 200; // 200ms buffer for smooth playback

  /// Check if currently playing
  bool get isPlaying => _isPlaying;

  /// Check if paused
  bool get isPaused => _isPaused;

  /// Get current volume (0.0 to 1.0)
  double get volume => _volume;

  /// Initialize the audio playback service
  Future<void> initialize() async {
    try {
      Logger.info('Initializing audio playback service...');

      // Set initial volume
      await _player.setVolume(_volume);

      // Listen to player state changes
      _player.playerStateStream.listen((state) {
        _isPlaying = state.playing;

        if (state.processingState == ProcessingState.completed) {
          Logger.info('Playback completed');
          _isPlaying = false;
        }
      });

      Logger.info('✅ Audio playback service initialized');
    } catch (e) {
      Logger.error('Failed to initialize audio playback: $e');
      rethrow;
    }
  }

  /// Play a stream of PCM audio chunks
  ///
  /// Takes a stream of PCM audio data and plays it in real-time
  /// Audio format: 24kHz, 16-bit, mono PCM (Gemini Live API output)
  Future<void> playStream(Stream<Uint8List> audioStream) async {
    try {
      Logger.info('Starting audio playback from stream...');

      _isPlaying = true;
      _isPaused = false;
      _audioQueue.clear();

      // Create buffer controller
      _audioBufferController = StreamController<Uint8List>.broadcast();

      // Listen to incoming audio stream
      audioStream.listen(
        (audioChunk) {
          if (_audioBufferController != null &&
              !_audioBufferController!.isClosed) {
            _addToQueue(audioChunk);
          }
        },
        onError: (error) {
          Logger.error('Audio stream error: $error');
          stop();
        },
        onDone: () {
          Logger.info('Audio stream completed');
          _processRemainingQueue();
        },
        cancelOnError: false,
      );

      // Start processing queue
      _startQueueProcessing();

      Logger.info('✅ Audio playback started');
    } catch (e) {
      Logger.error('Failed to play audio stream: $e');
      _isPlaying = false;
      rethrow;
    }
  }

  /// Add audio chunk to playback queue
  void _addToQueue(Uint8List audioChunk) {
    _audioQueue.add(audioChunk);

    // Start processing if not already processing
    if (!_isProcessingQueue) {
      _processQueue();
    }
  }

  /// Process audio queue and play buffered chunks
  Future<void> _processQueue() async {
    if (_isProcessingQueue || _audioQueue.isEmpty) return;

    _isProcessingQueue = true;

    try {
      // Wait for minimum buffer size before starting playback
      if (_audioQueue.length < 3 && _isPlaying) {
        await Future.delayed(const Duration(milliseconds: 50));
      }

      // Process all queued chunks
      while (_audioQueue.isNotEmpty && !_isPaused) {
        final chunk = _audioQueue.removeAt(0);
        await _playChunk(chunk);
      }
    } catch (e) {
      Logger.error('Error processing audio queue: $e');
    } finally {
      _isProcessingQueue = false;
    }
  }

  /// Process remaining audio in queue
  Future<void> _processRemainingQueue() async {
    while (_audioQueue.isNotEmpty) {
      await _processQueue();
      await Future.delayed(const Duration(milliseconds: 100));
    }
  }

  /// Play a single audio chunk
  Future<void> _playChunk(Uint8List audioChunk) async {
    if (_isPaused || !_isPlaying) return;

    try {
      // Convert PCM to audio source
      final audioSource = _createPCMSource(audioChunk);

      // Set audio source and play
      await _player.setAudioSource(audioSource);
      await _player.play();

      // Wait for chunk to finish playing
      await _player.playerStateStream
          .firstWhere((state) =>
              state.processingState == ProcessingState.completed || !_isPlaying)
          .timeout(
            const Duration(seconds: 2),
            onTimeout: () => _player.playerState,
          );
    } catch (e) {
      Logger.error('Error playing audio chunk: $e');
    }
  }

  /// Create audio source from PCM data
  AudioSource _createPCMSource(Uint8List pcmData) {
    // Create a custom audio source from PCM bytes
    // Note: just_audio requires WAV format, so we wrap PCM in WAV header
    final wavData = _convertPCMToWAV(pcmData);
    return MyCustomSource(wavData);
  }

  /// Convert raw PCM to WAV format
  Uint8List _convertPCMToWAV(Uint8List pcmData) {
    final dataSize = pcmData.length;
    final header = ByteData(44);

    // RIFF header
    header.setUint8(0, 0x52); // 'R'
    header.setUint8(1, 0x49); // 'I'
    header.setUint8(2, 0x46); // 'F'
    header.setUint8(3, 0x46); // 'F'
    header.setUint32(4, 36 + dataSize, Endian.little); // File size - 8

    // WAVE header
    header.setUint8(8, 0x57); // 'W'
    header.setUint8(9, 0x41); // 'A'
    header.setUint8(10, 0x56); // 'V'
    header.setUint8(11, 0x45); // 'E'

    // fmt chunk
    header.setUint8(12, 0x66); // 'f'
    header.setUint8(13, 0x6D); // 'm'
    header.setUint8(14, 0x74); // 't'
    header.setUint8(15, 0x20); // ' '
    header.setUint32(16, 16, Endian.little); // fmt chunk size
    header.setUint16(20, 1, Endian.little); // Audio format (1 = PCM)
    header.setUint16(22, channels, Endian.little); // Channels
    header.setUint32(24, sampleRate, Endian.little); // Sample rate
    header.setUint32(28, sampleRate * channels * (bitDepth ~/ 8),
        Endian.little); // Byte rate
    header.setUint16(
        32, channels * (bitDepth ~/ 8), Endian.little); // Block align
    header.setUint16(34, bitDepth, Endian.little); // Bits per sample

    // data chunk
    header.setUint8(36, 0x64); // 'd'
    header.setUint8(37, 0x61); // 'a'
    header.setUint8(38, 0x74); // 't'
    header.setUint8(39, 0x61); // 'a'
    header.setUint32(40, dataSize, Endian.little); // Data size

    // Combine header and PCM data
    final wavData = Uint8List(44 + dataSize);
    wavData.setRange(0, 44, header.buffer.asUint8List());
    wavData.setRange(44, 44 + dataSize, pcmData);

    return wavData;
  }

  /// Start queue processing timer
  void _startQueueProcessing() {
    _queueProcessTimer?.cancel();

    _queueProcessTimer = Timer.periodic(
      const Duration(milliseconds: 50),
      (_) {
        if (!_isProcessingQueue && _audioQueue.isNotEmpty) {
          _processQueue();
        }
      },
    );
  }

  /// Stop queue processing timer
  void _stopQueueProcessing() {
    _queueProcessTimer?.cancel();
    _queueProcessTimer = null;
  }

  /// Stop playback immediately
  Future<void> stop() async {
    try {
      Logger.info('Stopping audio playback...');

      _isPlaying = false;
      _isPaused = false;

      await _player.stop();

      _stopQueueProcessing();
      _audioQueue.clear();

      await _audioBufferController?.close();
      _audioBufferController = null;

      Logger.info('✅ Audio playback stopped');
    } catch (e) {
      Logger.error('Error stopping playback: $e');
    }
  }

  /// Pause playback
  Future<void> pause() async {
    if (!_isPlaying || _isPaused) return;

    try {
      await _player.pause();
      _isPaused = true;
      Logger.info('Audio playback paused');
    } catch (e) {
      Logger.error('Error pausing playback: $e');
    }
  }

  /// Resume playback
  Future<void> resume() async {
    if (!_isPlaying || !_isPaused) return;

    try {
      await _player.play();
      _isPaused = false;
      Logger.info('Audio playback resumed');
    } catch (e) {
      Logger.error('Error resuming playback: $e');
    }
  }

  /// Set playback volume (0.0 to 1.0)
  Future<void> setVolume(double volume) async {
    try {
      _volume = volume.clamp(0.0, 1.0);
      await _player.setVolume(_volume);
      Logger.info('Volume set to: ${(_volume * 100).toInt()}%');
    } catch (e) {
      Logger.error('Error setting volume: $e');
    }
  }

  /// Get current playback position
  Duration get position => _player.position;

  /// Get total duration (if known)
  Duration? get duration => _player.duration;

  /// Get playback state stream
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;

  /// Play MP3 audio bytes directly (for ElevenLabs TTS output)
  Future<void> playMp3Bytes(Uint8List mp3Bytes) async {
    try {
      Logger.info('Playing MP3 audio: ${mp3Bytes.length} bytes');

      _isPlaying = true;
      _isPaused = false;

      // Create MP3 audio source
      final audioSource = Mp3AudioSource(mp3Bytes);

      // Set and play
      await _player.setAudioSource(audioSource);
      await _player.play();

      // Wait for completion
      await _player.playerStateStream.firstWhere(
        (state) => state.processingState == ProcessingState.completed,
      );

      _isPlaying = false;
      Logger.info('✅ MP3 playback completed');
    } catch (e) {
      Logger.error('Error playing MP3: $e');
      _isPlaying = false;
      rethrow;
    }
  }

  /// Dispose service and clean up resources
  Future<void> dispose() async {
    await stop();
    await _player.dispose();
  }
}

/// Custom audio source for raw PCM/WAV data
class MyCustomSource extends StreamAudioSource {
  final Uint8List _audioData;

  MyCustomSource(this._audioData);

  @override
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    start ??= 0;
    end ??= _audioData.length;

    return StreamAudioResponse(
      sourceLength: _audioData.length,
      contentLength: end - start,
      offset: start,
      stream: Stream.value(_audioData.sublist(start, end)),
      contentType: 'audio/wav',
    );
  }
}

/// Custom audio source for MP3 data (ElevenLabs TTS output)
class Mp3AudioSource extends StreamAudioSource {
  final Uint8List _audioData;

  Mp3AudioSource(this._audioData);

  @override
  Future<StreamAudioResponse> request([int? start, int? end]) async {
    start ??= 0;
    end ??= _audioData.length;

    return StreamAudioResponse(
      sourceLength: _audioData.length,
      contentLength: end - start,
      offset: start,
      stream: Stream.value(_audioData.sublist(start, end)),
      contentType: 'audio/mpeg',
    );
  }
}
