import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

/// Voice Preferences Service
///
/// Handles saving and loading voice preferences for:
/// - Podcast voices (Host 1 & Host 2)
/// - AI Tutor voice
///
/// Uses SharedPreferences for local persistence.
class VoicePreferencesService {
  static const String _podcastHost1VoiceKey = 'podcast_host1_voice_id';
  static const String _podcastHost2VoiceKey = 'podcast_host2_voice_id';
  static const String _aiTutorVoiceKey = 'ai_tutor_voice_id';
  static const String _lastUsedVoiceStyleKey = 'podcast_voice_style';

  /// Save podcast voice preferences
  ///
  /// Saves both host voice IDs for podcast generation.
  /// Call this whenever user selects voices in podcast generator.
  static Future<bool> savePodcastVoices({
    required String host1VoiceId,
    String? host2VoiceId,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_podcastHost1VoiceKey, host1VoiceId);

      if (host2VoiceId != null) {
        await prefs.setString(_podcastHost2VoiceKey, host2VoiceId);
      }

      debugPrint(
          '✅ Saved podcast voices: Host1=$host1VoiceId, Host2=$host2VoiceId');
      return true;
    } catch (e) {
      debugPrint('❌ Error saving podcast voices: $e');
      return false;
    }
  }

  /// Load podcast voice preferences
  ///
  /// Returns (host1VoiceId, host2VoiceId) tuple.
  /// Returns (null, null) if no preferences saved.
  static Future<(String?, String?)> loadPodcastVoices() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final host1 = prefs.getString(_podcastHost1VoiceKey);
      final host2 = prefs.getString(_podcastHost2VoiceKey);

      debugPrint('📖 Loaded podcast voices: Host1=$host1, Host2=$host2');
      return (host1, host2);
    } catch (e) {
      debugPrint('❌ Error loading podcast voices: $e');
      return (null, null);
    }
  }

  /// Save AI Tutor voice preference
  ///
  /// Saves the selected voice ID for AI Tutor TTS.
  /// Call this whenever user changes voice in AI Tutor settings.
  static Future<bool> saveAITutorVoice(String voiceId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_aiTutorVoiceKey, voiceId);

      debugPrint('✅ Saved AI Tutor voice: $voiceId');
      return true;
    } catch (e) {
      debugPrint('❌ Error saving AI Tutor voice: $e');
      return false;
    }
  }

  /// Load AI Tutor voice preference
  ///
  /// Returns the saved voice ID, or null if none saved.
  static Future<String?> loadAITutorVoice() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final voiceId = prefs.getString(_aiTutorVoiceKey);

      debugPrint('📖 Loaded AI Tutor voice: $voiceId');
      return voiceId;
    } catch (e) {
      debugPrint('❌ Error loading AI Tutor voice: $e');
      return null;
    }
  }

  /// Save last used podcast voice style
  ///
  /// Saves whether user last selected single narrator or dual conversation.
  static Future<bool> saveVoiceStyle(String voiceStyle) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastUsedVoiceStyleKey, voiceStyle);

      debugPrint('✅ Saved voice style: $voiceStyle');
      return true;
    } catch (e) {
      debugPrint('❌ Error saving voice style: $e');
      return false;
    }
  }

  /// Load last used podcast voice style
  ///
  /// Returns the saved voice style, or null if none saved.
  static Future<String?> loadVoiceStyle() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final voiceStyle = prefs.getString(_lastUsedVoiceStyleKey);

      debugPrint('📖 Loaded voice style: $voiceStyle');
      return voiceStyle;
    } catch (e) {
      debugPrint('❌ Error loading voice style: $e');
      return null;
    }
  }

  /// Clear all voice preferences
  ///
  /// Useful for reset/logout functionality.
  static Future<bool> clearAllVoicePreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_podcastHost1VoiceKey);
      await prefs.remove(_podcastHost2VoiceKey);
      await prefs.remove(_aiTutorVoiceKey);
      await prefs.remove(_lastUsedVoiceStyleKey);

      debugPrint('✅ Cleared all voice preferences');
      return true;
    } catch (e) {
      debugPrint('❌ Error clearing voice preferences: $e');
      return false;
    }
  }

  /// Check if podcast voices are saved
  static Future<bool> hasSavedPodcastVoices() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.containsKey(_podcastHost1VoiceKey);
    } catch (e) {
      return false;
    }
  }

  /// Check if AI Tutor voice is saved
  static Future<bool> hasSavedAITutorVoice() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.containsKey(_aiTutorVoiceKey);
    } catch (e) {
      return false;
    }
  }

  /// Get all voice preferences as a map
  ///
  /// Useful for debugging or analytics.
  static Future<Map<String, String?>> getAllVoicePreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return {
        'podcast_host1': prefs.getString(_podcastHost1VoiceKey),
        'podcast_host2': prefs.getString(_podcastHost2VoiceKey),
        'ai_tutor': prefs.getString(_aiTutorVoiceKey),
        'voice_style': prefs.getString(_lastUsedVoiceStyleKey),
      };
    } catch (e) {
      debugPrint('❌ Error getting all voice preferences: $e');
      return {};
    }
  }
}
