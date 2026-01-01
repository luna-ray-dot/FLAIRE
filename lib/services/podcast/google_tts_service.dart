import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Google Cloud Text-to-Speech Service
///
/// Premium alternative to ElevenLabs with:
/// - Neural2 voices (studio quality)
/// - 91% cost reduction ($0.24 vs $2.70 per 10min podcast)
/// - SSML support for prosody control
/// - 44.1kHz output
/// - Predictable billing
class GoogleCloudTTSService {
  // Support both GOOGLE_CLOUD_TTS_API_KEY and GOOGLE_CLOUD_API_KEY
  final String _apiKey = dotenv.env['GOOGLE_CLOUD_TTS_API_KEY'] ??
      dotenv.env['GOOGLE_CLOUD_API_KEY'] ??
      '';

  /// Check if Google TTS is available (has API key)
  bool _isServiceBlocked = false;

  /// Check if Google TTS is available (has API key and not known-blocked).
  ///
  /// Note: If the API returns `API_KEY_SERVICE_BLOCKED`, we mark the service as
  /// blocked for the remainder of the app session to prevent repeated 403s.
  bool get isAvailable => _apiKey.isNotEmpty && !_isServiceBlocked;
  final _uuid = const Uuid();

  static const String _baseUrl =
      'https://texttospeech.googleapis.com/v1/text:synthesize';

  // A+ STUDIO VOICES - Best humanlike quality from Google Cloud TTS
  // WaveNet voices for natural sound, Studio for highest quality
  static const Map<String, String> voiceLibrary = {
    // Primary conversation hosts - Studio quality (most humanlike)
    'host1_male': 'en-US-Studio-M', // Studio male - Ultra natural
    'host1_female': 'en-US-Studio-O', // Studio female - Warm, engaging
    'host2_male': 'en-US-Studio-Q', // Studio male 2 - Energetic, conversational
    'host2_female': 'en-US-Studio-O', // Studio female - Natural flow
    // WaveNet fallbacks - Also very high quality
    'narrator_male': 'en-US-Wavenet-D', // Deep, authoritative narrator
    'narrator_female': 'en-US-Wavenet-F', // Clear, professional narrator
    // Neural2 alternatives (faster, still good)
    'host1_male_fast': 'en-US-Neural2-D', // Deep, authoritative
    'host1_female_fast': 'en-US-Neural2-C', // Warm, friendly
    'host2_male_fast': 'en-US-Neural2-A', // Clear, energetic
    'host2_female_fast': 'en-US-Neural2-F', // Conversational, engaging
  };

  /// Synthesize speech with Google Cloud TTS
  Future<String> synthesize({
    required String text,
    required String voiceName,
    double speakingRate = 1.0,
    double pitch = 0.0,
    String emotion = 'neutral',
    bool useSSML = false,
  }) async {
    try {
      if (_apiKey.isEmpty) {
        throw Exception(
            'Google Cloud TTS API key not found. Please set GOOGLE_CLOUD_API_KEY or GOOGLE_CLOUD_TTS_API_KEY in your .env file');
      }

      if (_isServiceBlocked) {
        throw Exception(
            'Google Cloud TTS is currently blocked for this app session (previous API_KEY_SERVICE_BLOCKED).');
      }

      // Build SSML if needed
      final input = useSSML
          ? _buildSSML(text,
              speakingRate: speakingRate, pitch: pitch, emotion: emotion)
          : text;

      // Prepare request body
      final requestBody = {
        useSSML ? 'ssml' : 'text': input,
        'voice': {
          'languageCode': 'en-US',
          'name': voiceName,
        },
        'audioConfig': {
          'audioEncoding': 'MP3',
          'speakingRate': speakingRate,
          'pitch': pitch,
          'sampleRateHertz': 44100, // CD quality
          'effectsProfileId': [
            'headphone-class-device'
          ], // Optimize for headphones
        },
      };

      // Make API request
      final response = await http.post(
        Uri.parse('$_baseUrl?key=$_apiKey'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      if (response.statusCode != 200) {
        // Common production failure when TTS API isn't enabled/allowed for the key.
        // Prevent spamming the API and logs by marking as blocked for this session.
        if (response.statusCode == 403 &&
            response.body.contains('API_KEY_SERVICE_BLOCKED')) {
          _isServiceBlocked = true;
        }
        throw Exception(
            'Google TTS error: ${response.statusCode} - ${response.body}');
      }

      // Parse response
      final responseData = jsonDecode(response.body) as Map<String, dynamic>;
      final audioContent = responseData['audioContent'] as String;
      final audioBytes = base64Decode(audioContent);

      // Save to temporary file
      final tempDir = await getTemporaryDirectory();
      final audioPath = '${tempDir.path}/${_uuid.v4()}.mp3';
      await File(audioPath).writeAsBytes(audioBytes);

      return audioPath;
    } catch (error) {
      print('Error synthesizing with Google Cloud TTS: $error');
      rethrow;
    }
  }

  /// Build SSML with prosody controls
  String _buildSSML(
    String text, {
    required double speakingRate,
    required double pitch,
    required String emotion,
  }) {
    String ssml = '<speak>';

    // Add prosody wrapper
    ssml += '<prosody ';
    ssml += 'rate="${_formatRate(speakingRate)}" ';
    ssml += 'pitch="${_formatPitch(pitch, emotion)}" ';
    ssml += 'volume="${_getVolume(emotion)}">';

    // Process text with enhancements
    String processedText = text;

    // Add pauses at sentence boundaries
    processedText = processedText.replaceAll(
        '. ', '.<break time="500ms" strength="medium"/>');
    processedText = processedText.replaceAll(
        '! ', '!<break time="400ms" strength="medium"/>');
    processedText = processedText.replaceAll(
        '? ', '?<break time="600ms" strength="strong"/>');

    // Handle ellipsis
    processedText = processedText.replaceAll(
        '...', '<break time="800ms" strength="strong"/>');

    // Add emphasis for capitalized words
    final words = processedText.split(' ');
    for (var i = 0; i < words.length; i++) {
      if (words[i].length > 2 && words[i] == words[i].toUpperCase()) {
        words[i] = '<emphasis level="strong">${words[i]}</emphasis>';
      }
    }
    processedText = words.join(' ');

    ssml += processedText;
    ssml += '</prosody></speak>';

    return ssml;
  }

  /// Format speaking rate for SSML
  String _formatRate(double rate) {
    if (rate == 1.0) return 'medium';
    if (rate < 0.8) return 'slow';
    if (rate < 1.0) return 'medium';
    if (rate > 1.2) return 'fast';
    return '${(rate * 100).toInt()}%';
  }

  /// Format pitch for SSML with emotion
  String _formatPitch(double pitch, String emotion) {
    double adjustedPitch = pitch;

    // Adjust pitch based on emotion
    switch (emotion) {
      case 'excited':
        adjustedPitch += 5.0;
        break;
      case 'thoughtful':
        adjustedPitch -= 2.0;
        break;
      case 'surprised':
        adjustedPitch += 7.0;
        break;
      case 'calm':
        adjustedPitch -= 1.0;
        break;
    }

    if (adjustedPitch == 0) return 'medium';
    if (adjustedPitch < -5) return 'x-low';
    if (adjustedPitch < 0) return 'low';
    if (adjustedPitch > 5) return 'x-high';
    if (adjustedPitch > 0) return 'high';
    return '${adjustedPitch > 0 ? '+' : ''}${adjustedPitch.toInt()}%';
  }

  /// Get volume based on emotion
  String _getVolume(String emotion) {
    switch (emotion) {
      case 'excited':
        return 'loud';
      case 'thoughtful':
      case 'calm':
        return 'medium';
      case 'surprised':
        return 'loud';
      default:
        return 'medium';
    }
  }

  /// Get recommended voice pair for conversation
  static (String, String) getVoicePairForTone(String tone) {
    switch (tone.toLowerCase()) {
      case 'professional':
        return ('en-US-Neural2-D', 'en-US-Neural2-C');
      case 'casual':
        return ('en-US-Neural2-A', 'en-US-Neural2-F');
      case 'educational':
        return ('en-US-Neural2-J', 'en-US-Neural2-H');
      default:
        return ('en-US-Neural2-A', 'en-US-Neural2-C');
    }
  }

  /// Calculate cost for text (for UI display)
  static double estimateCost(int characterCount) {
    // Neural2 pricing: $16 per 1M characters
    return (characterCount / 1000000) * 16.0;
  }
}
