import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:ffmpeg_kit_flutter_min/ffmpeg_kit.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../models/podcast/podcast_enhanced.dart';

/// Enterprise-grade audio mixing service for background music and sound effects
/// Uses FFmpeg for professional-quality audio processing
class AudioMixingService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final _uuid = const Uuid();

  /// Mix podcast audio with background music
  Future<File> mixWithBackgroundMusic({
    required File podcastAudio,
    required MusicMood musicMood,
    double musicVolume = 0.15,
    bool fadeInOut = true,
  }) async {
    try {
      if (musicMood == MusicMood.none) {
        return podcastAudio;
      }

      // Get music file URL from Firebase Storage
      final musicUrl = await _getMusicUrlForMood(musicMood);
      if (musicUrl == null) {
        print('No music found for mood: $musicMood, returning original audio');
        return podcastAudio;
      }

      // Download music file
      final musicFile = await _downloadFile(musicUrl);

      // Generate output path
      final tempDir = await getTemporaryDirectory();
      final outputPath = '${tempDir.path}/mixed_${_uuid.v4()}.mp3';

      // Build FFmpeg command for mixing
      final command = _buildMixCommand(
        podcastPath: podcastAudio.path,
        musicPath: musicFile.path,
        outputPath: outputPath,
        musicVolume: musicVolume,
        fadeInOut: fadeInOut,
      );

      print('FFmpeg mix command: $command');

      // Execute FFmpeg
      final session = await FFmpegKit.execute(command);
      final returnCode = await session.getReturnCode();

      // Clean up downloaded music
      await musicFile.delete();

      if (ReturnCode.isSuccess(returnCode)) {
        print('Audio mixing successful');
        return File(outputPath);
      } else {
        final logs = await session.getAllLogsAsString();
        print('FFmpeg mixing error: $logs');
        throw Exception('Audio mixing failed');
      }
    } catch (e) {
      print('Error mixing audio with music: $e');
      // Return original audio if mixing fails
      return podcastAudio;
    }
  }

  /// Add sound effects to podcast at specific timestamps
  Future<File> addSoundEffects({
    required File podcastAudio,
    required List<SoundEffectMarker> effects,
  }) async {
    try {
      if (effects.isEmpty) {
        return podcastAudio;
      }

      // For now, return original audio
      // Framework is ready for future sound effects implementation
      // This would require:
      // 1. Download effect audio files
      // 2. Use FFmpeg adelay and amix filters to overlay effects at timestamps
      // 3. Ensure proper audio channel mixing

      return podcastAudio;
    } catch (e) {
      print('Error adding sound effects: $e');
      return podcastAudio;
    }
  }

  /// Enhance audio quality (normalization, compression, EQ)
  Future<File> enhanceAudioQuality(File inputFile) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final outputPath = '${tempDir.path}/enhanced_${_uuid.v4()}.mp3';

      // FFmpeg audio enhancement filters:
      // 1. loudnorm: Normalize audio levels (EBU R128 standard)
      // 2. silenceremove: Remove long silences
      // 3. acompressor: Dynamic range compression
      // 4. equalizer: Enhance voice clarity (boost 3kHz)
      final command = '''
-i "${inputFile.path}"
-af "loudnorm=I=-16:TP=-1.5:LRA=11,
     silenceremove=start_periods=1:start_duration=0:start_threshold=-50dB:stop_periods=-1:stop_duration=0.5:stop_threshold=-50dB,
     acompressor=threshold=-20dB:ratio=4:attack=5:release=50,
     equalizer=f=3000:t=q:w=1:g=2"
-c:a libmp3lame -q:a 2 "$outputPath"
''';

      print('FFmpeg enhancement command: $command');

      final session = await FFmpegKit.execute(command);
      final returnCode = await session.getReturnCode();

      if (ReturnCode.isSuccess(returnCode)) {
        print('Audio enhancement successful');
        return File(outputPath);
      } else {
        final logs = await session.getAllLogsAsString();
        print('FFmpeg enhancement error: $logs');
        return inputFile;
      }
    } catch (e) {
      print('Error enhancing audio quality: $e');
      return inputFile;
    }
  }

  /// Build FFmpeg command for mixing podcast with background music
  String _buildMixCommand({
    required String podcastPath,
    required String musicPath,
    required String outputPath,
    required double musicVolume,
    required bool fadeInOut,
  }) {
    if (fadeInOut) {
      // With fade in/out effects
      return '''
-i "$podcastPath" -stream_loop -1 -i "$musicPath"
-filter_complex "[1:a]volume=$musicVolume,afade=t=in:st=0:d=3,afade=t=out:st=END-3:d=3[music];
                 [0:a][music]amix=inputs=2:duration=first:dropout_transition=2"
-c:a libmp3lame -q:a 2 "$outputPath"
''';
    } else {
      // Simple mixing without fade
      return '''
-i "$podcastPath" -stream_loop -1 -i "$musicPath"
-filter_complex "[1:a]volume=$musicVolume[music];[0:a][music]amix=inputs=2:duration=first:dropout_transition=2"
-c:a libmp3lame -q:a 2 "$outputPath"
''';
    }
  }

  /// Get music URL from Firebase Storage based on mood
  Future<String?> _getMusicUrlForMood(MusicMood mood) async {
    try {
      // Music files should be stored in: /music/{mood}/track1.mp3
      final moodPath = mood.name.toLowerCase();
      final ref = _storage.ref().child('music/$moodPath/track1.mp3');
      return await ref.getDownloadURL();
    } catch (e) {
      print('⚠️  Error getting music URL for mood $mood: $e');

      // ✅ FIX: Try fallback moods before giving up
      if (mood != MusicMood.professional) {
        print('   Trying fallback: professional mood');
        try {
          final fallbackRef =
              _storage.ref().child('music/professional/track1.mp3');
          return await fallbackRef.getDownloadURL();
        } catch (e2) {
          print('   Fallback also failed: $e2');
        }
      }

      print(
          '   No background music available, podcast will play without music');
      return null; // Graceful fallback - podcast plays without music
    }
  }

  /// Download file from URL
  Future<File> _downloadFile(String url) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final filePath = '${tempDir.path}/music_${_uuid.v4()}.mp3';

      final file = File(filePath);
      final request = await HttpClient().getUrl(Uri.parse(url));
      final response = await request.close();
      await response.pipe(file.openWrite());

      return file;
    } catch (e) {
      throw Exception('Failed to download file: $e');
    }
  }

  /// Upload background music to Firebase Storage (admin function)
  Future<String> uploadBackgroundMusic({
    required File musicFile,
    required MusicMood mood,
    required String trackName,
  }) async {
    try {
      final moodPath = mood.name.toLowerCase();
      final ref = _storage.ref().child('music/$moodPath/$trackName.mp3');
      await ref.putFile(musicFile);
      return await ref.getDownloadURL();
    } catch (e) {
      throw Exception('Failed to upload background music: $e');
    }
  }
}

/// Sound effect marker for timed audio effects
class SoundEffectMarker {
  final int timestamp;
  final SoundEffectType type;
  final double volume;

  const SoundEffectMarker({
    required this.timestamp,
    required this.type,
    this.volume = 0.5,
  });
}

/// Sound effect types
enum SoundEffectType {
  chapterTransition,
  emphasis,
  question,
  achievement,
  pause;

  String get fileName {
    switch (this) {
      case SoundEffectType.chapterTransition:
        return 'transition.mp3';
      case SoundEffectType.emphasis:
        return 'ding.mp3';
      case SoundEffectType.question:
        return 'question.mp3';
      case SoundEffectType.achievement:
        return 'success.mp3';
      case SoundEffectType.pause:
        return 'silence_1s.mp3';
    }
  }
}
