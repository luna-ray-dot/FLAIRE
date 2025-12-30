import '../../models/podcast/podcast_enhanced.dart';

/// V3 Alpha Voice IDs (2025 - Ultra-Realistic Human-Indistinguishable Voices)
/// These voices support audio tags ([pauses], [sighs], [laughs]) and natural human imperfections
/// Updated: December 30, 2025
///
/// All V3 Alpha voices use natural US English pronunciation
/// Users choose by personality/style (Natural, Professional, Sultry, etc.), not by accent
/// Voice IDs from https://elevenlabs.io/voice-library
const String _archerVoiceId = 'Fahco4VZzobUeiPqni1S'; // Archer - Natural & Calm
const String _jamesVoiceId =
    '8sZxD42zKDvoEXNxBTdX'; // James - Clear & Professional
const String _hopeVoiceId = 'uYXf8XasLslADfZ2MB4u'; // Hope - Sultry & Soft
const String _cassidyVoiceId =
    '56AoDkrOh6qfVPDXZ7Pt'; // Cassidy - Professional Podcaster
const String _markVoiceId =
    '3jR9BuQAOPMWUjWpi0ll'; // Mark - Natural Conversation

/// Enterprise-grade voice library with ElevenLabs V3 Alpha ultra-realistic AI voices
/// Provides 16 distinct voice profiles with 99% human-indistinguishable quality
///
/// ElevenLabs V3 Alpha (2025) features:
/// - 99% human-indistinguishable speech synthesis
/// - Natural vocal fry, pauses, and hesitations (human imperfections)
/// - Audio tags support ([pauses], [sighs], [laughs], [excited], [calmly])
/// - Rich emotional expression that bridges "AI" to "real human"
/// - Perfect for long-form podcasts, storytelling, and audiobooks
/// - 800ms average latency (100ms slower but 100× more realistic)
/// - Same cost as v2.5: $0.30 per 1K characters
class VoiceLibrary {
  /// Get all available voice profiles (ElevenLabs only)
  static List<VoiceProfile> getAllVoices() {
    return getElevenLabsVoices();
  }

  /// Get ElevenLabs voices (ultra-realistic quality)
  static List<VoiceProfile> getElevenLabsVoices() {
    return [
      // ElevenLabs Female Voices
      const VoiceProfile(
        id: 'EXAVITQu4vr4xnSDxMaL', // Sarah - ElevenLabs
        name: 'Sarah (Natural V3 Turbo)',
        provider: 'elevenlabs',
        gender: VoiceGender.female,
        age: VoiceAge.young,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.friendly,
          VoiceCharacteristic.warm,
          VoiceCharacteristic.clear,
        ],
        sampleUrl:
            'https://api.elevenlabs.io/v1/voices/EXAVITQu4vr4xnSDxMaL/preview',
      ),
      const VoiceProfile(
        id: '21m00Tcm4TlvDq8ikWAM', // Rachel - ElevenLabs
        name: 'Rachel (Professional V3 Turbo)',
        provider: 'elevenlabs',
        gender: VoiceGender.female,
        age: VoiceAge.middleAged,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.professional,
          VoiceCharacteristic.authoritative,
          VoiceCharacteristic.clear,
        ],
        sampleUrl:
            'https://api.elevenlabs.io/v1/voices/21m00Tcm4TlvDq8ikWAM/preview',
      ),
      const VoiceProfile(
        id: 'ThT5KcBeYPX3keUQqHPh', // Dorothy - ElevenLabs
        name: 'Dorothy (Warm British V3 Turbo)',
        provider: 'elevenlabs',
        gender: VoiceGender.female,
        age: VoiceAge.mature,
        accent: VoiceAccent.british,
        characteristics: [
          VoiceCharacteristic.warm,
          VoiceCharacteristic.calm,
          VoiceCharacteristic.professional,
        ],
        sampleUrl:
            'https://api.elevenlabs.io/v1/voices/ThT5KcBeYPX3keUQqHPh/preview',
      ),
      const VoiceProfile(
        id: 'MF3mGyEYCl7XYWbV9V6O', // Elli - ElevenLabs
        name: 'Elli (ElevenLabs - Energetic)',
        provider: 'elevenlabs',
        gender: VoiceGender.female,
        age: VoiceAge.young,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.energetic,
          VoiceCharacteristic.friendly,
          VoiceCharacteristic.clear,
        ],
        sampleUrl:
            'https://api.elevenlabs.io/v1/voices/MF3mGyEYCl7XYWbV9V6O/preview',
      ),
      const VoiceProfile(
        id: 'jBpfuIE2acCO8z3wKNLl', // Gigi - ElevenLabs
        name: 'Gigi (ElevenLabs - Bright)',
        provider: 'elevenlabs',
        gender: VoiceGender.female,
        age: VoiceAge.young,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.energetic,
          VoiceCharacteristic.clear,
          VoiceCharacteristic.friendly,
        ],
        sampleUrl:
            'https://api.elevenlabs.io/v1/voices/jBpfuIE2acCO8z3wKNLl/preview',
      ),

      // ElevenLabs Male Voices
      const VoiceProfile(
        id: 'pNInz6obpgDQGcFmaJgB', // Adam - ElevenLabs
        name: 'Adam (Deep V3 Turbo)',
        provider: 'elevenlabs',
        gender: VoiceGender.male,
        age: VoiceAge.middleAged,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.deep,
          VoiceCharacteristic.professional,
          VoiceCharacteristic.authoritative,
        ],
        sampleUrl:
            'https://api.elevenlabs.io/v1/voices/pNInz6obpgDQGcFmaJgB/preview',
      ),
      const VoiceProfile(
        id: 'TxGEqnHWrfWFTfGW9XjX', // Josh - ElevenLabs
        name: 'Josh (Warm V3 Turbo)',
        provider: 'elevenlabs',
        gender: VoiceGender.male,
        age: VoiceAge.middleAged,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.warm,
          VoiceCharacteristic.friendly,
          VoiceCharacteristic.clear,
        ],
        sampleUrl:
            'https://api.elevenlabs.io/v1/voices/TxGEqnHWrfWFTfGW9XjX/preview',
      ),
      const VoiceProfile(
        id: 'VR6AewLTigWG4xSOukaG', // Arnold - ElevenLabs
        name: 'Arnold (ElevenLabs - Authoritative)',
        provider: 'elevenlabs',
        gender: VoiceGender.male,
        age: VoiceAge.mature,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.authoritative,
          VoiceCharacteristic.deep,
          VoiceCharacteristic.professional,
        ],
        sampleUrl:
            'https://api.elevenlabs.io/v1/voices/VR6AewLTigWG4xSOukaG/preview',
      ),
      const VoiceProfile(
        id: 'yoZ06aMxZJJ28mfd3POQ', // Sam - ElevenLabs
        name: 'Sam (ElevenLabs - Friendly)',
        provider: 'elevenlabs',
        gender: VoiceGender.male,
        age: VoiceAge.young,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.friendly,
          VoiceCharacteristic.energetic,
          VoiceCharacteristic.clear,
        ],
        sampleUrl:
            'https://api.elevenlabs.io/v1/voices/yoZ06aMxZJJ28mfd3POQ/preview',
      ),
      const VoiceProfile(
        id: 'IKne3meq5aSn9XLyUdCD', // Charlie - ElevenLabs
        name: 'Charlie (British V3 Turbo)',
        provider: 'elevenlabs',
        gender: VoiceGender.male,
        age: VoiceAge.middleAged,
        accent: VoiceAccent.british,
        characteristics: [
          VoiceCharacteristic.professional,
          VoiceCharacteristic.warm,
          VoiceCharacteristic.clear,
        ],
        sampleUrl:
            'https://api.elevenlabs.io/v1/voices/IKne3meq5aSn9XLyUdCD/preview',
      ),
      const VoiceProfile(
        id: 'ODq5zmih8GrVes37Dizd', // Patrick - ElevenLabs
        name: 'Patrick (ElevenLabs - Calm)',
        provider: 'elevenlabs',
        gender: VoiceGender.male,
        age: VoiceAge.middleAged,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.calm,
          VoiceCharacteristic.professional,
          VoiceCharacteristic.clear,
        ],
        sampleUrl:
            'https://api.elevenlabs.io/v1/voices/ODq5zmih8GrVes37Dizd/preview',
      ),

      // ============================================================
      // V3 ALPHA VOICES (2025) - ULTRA-REALISTIC 🔥
      // 99% Human-Indistinguishable Quality
      // All voices use natural US English pronunciation
      // Users choose by personality/style, not accent
      // ============================================================

      // Archer - Natural, calm, conversational male
      // Perfect for storytelling and relaxed podcast conversations
      const VoiceProfile(
        id: _archerVoiceId,
        name: 'Archer (V3 Alpha - Natural & Calm) ⭐',
        provider: 'elevenlabs',
        gender: VoiceGender.male,
        age: VoiceAge.young,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.calm,
          VoiceCharacteristic.friendly,
          VoiceCharacteristic.warm,
          VoiceCharacteristic.clear,
        ],
        sampleUrl:
            'https://api.elevenlabs.io/v1/voices/$_archerVoiceId/preview',
      ),

      // Hope - Sultry female with natural vocal fry
      // Best choice for engaging content and "late-night" style podcasts
      const VoiceProfile(
        id: _hopeVoiceId,
        name: 'Hope (V3 Alpha - Sultry & Soft) ⭐',
        provider: 'elevenlabs',
        gender: VoiceGender.female,
        age: VoiceAge.young,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.warm,
          VoiceCharacteristic.calm,
          VoiceCharacteristic.friendly,
        ],
        sampleUrl: 'https://api.elevenlabs.io/v1/voices/$_hopeVoiceId/preview',
      ),

      // Cassidy - Professional podcaster
      // Specifically designed for podcasting and professional content
      const VoiceProfile(
        id: _cassidyVoiceId,
        name: 'Cassidy (V3 Alpha - Professional Podcaster) ⭐',
        provider: 'elevenlabs',
        gender: VoiceGender.female,
        age: VoiceAge.middleAged,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.professional,
          VoiceCharacteristic.authoritative,
          VoiceCharacteristic.clear,
          VoiceCharacteristic.warm,
        ],
        sampleUrl:
            'https://api.elevenlabs.io/v1/voices/$_cassidyVoiceId/preview',
      ),

      // James - Clear, authoritative, professional male
      // Excellent for educational content and formal presentations
      const VoiceProfile(
        id: _jamesVoiceId,
        name: 'James (V3 Alpha - Clear & Professional) ⭐',
        provider: 'elevenlabs',
        gender: VoiceGender.male,
        age: VoiceAge.middleAged,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.professional,
          VoiceCharacteristic.authoritative,
          VoiceCharacteristic.clear,
          VoiceCharacteristic.warm,
        ],
        sampleUrl: 'https://api.elevenlabs.io/v1/voices/$_jamesVoiceId/preview',
      ),

      // Mark - Natural Conversation
      // Casual young-adult male voice for friendly, approachable content
      const VoiceProfile(
        id: _markVoiceId,
        name: 'Mark (V3 Alpha - Natural Conversation) ⭐',
        provider: 'elevenlabs',
        gender: VoiceGender.male,
        age: VoiceAge.young,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.friendly,
          VoiceCharacteristic.energetic,
          VoiceCharacteristic.warm,
          VoiceCharacteristic.clear,
        ],
        sampleUrl: 'https://api.elevenlabs.io/v1/voices/$_markVoiceId/preview',
      ),
    ];
  }

  /// Get voices suitable for specific podcast styles
  static List<VoiceProfile> getVoicesForStyle(PodcastVoiceStyle style) {
    final allVoices = getAllVoices();

    switch (style) {
      case PodcastVoiceStyle.singleNarrator:
        // Return professional, authoritative voices
        return allVoices
            .where((v) =>
                v.characteristics.contains(VoiceCharacteristic.professional) ||
                v.characteristics.contains(VoiceCharacteristic.authoritative))
            .toList();

      case PodcastVoiceStyle.dualConversation:
        // Return friendly, warm voices for conversation
        return allVoices
            .where((v) =>
                v.characteristics.contains(VoiceCharacteristic.friendly) ||
                v.characteristics.contains(VoiceCharacteristic.warm))
            .toList();

      case PodcastVoiceStyle.panelDiscussion:
        // Return diverse voices
        return allVoices;

      case PodcastVoiceStyle.interview:
        // Return contrasting voices (professional + friendly)
        return allVoices;
    }
  }

  /// Get default voice pair for conversational podcasts
  static (VoiceProfile, VoiceProfile) getDefaultConversationPair() {
    return getDefaultElevenLabsConversationPair();
  }

  /// Get recommended voice pairs for different tones
  static (VoiceProfile, VoiceProfile) getVoicePairForTone(PodcastTone tone) {
    return getElevenLabsVoicePairForTone(tone);
  }

  /// Filter voices by characteristics
  static List<VoiceProfile> filterByCharacteristics(
      List<VoiceCharacteristic> requiredCharacteristics) {
    return getAllVoices().where((voice) {
      return requiredCharacteristics.every(
        (char) => voice.characteristics.contains(char),
      );
    }).toList();
  }

  /// Filter voices by gender
  static List<VoiceProfile> filterByGender(VoiceGender gender) {
    return getAllVoices().where((v) => v.gender == gender).toList();
  }

  /// Filter voices by accent
  static List<VoiceProfile> filterByAccent(VoiceAccent accent) {
    return getAllVoices().where((v) => v.accent == accent).toList();
  }

  /// Get voice by ID
  static VoiceProfile? getVoiceById(String id) {
    try {
      return getAllVoices().firstWhere((v) => v.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Get complementary voice (different gender/characteristics)
  static VoiceProfile? getComplementaryVoice(VoiceProfile voice) {
    final allVoices = getAllVoices();

    // Find voice with different gender and compatible accent
    final candidates = allVoices.where((v) =>
        v.gender != voice.gender &&
        v.accent == voice.accent &&
        v.id != voice.id);

    if (candidates.isEmpty) return null;

    // Prefer voices with complementary characteristics
    final complementary = candidates.firstWhere(
      (v) =>
          (voice.characteristics.contains(VoiceCharacteristic.professional) &&
              v.characteristics.contains(VoiceCharacteristic.friendly)) ||
          (voice.characteristics.contains(VoiceCharacteristic.energetic) &&
              v.characteristics.contains(VoiceCharacteristic.calm)),
      orElse: () => candidates.first,
    );

    return complementary;
  }

  /// Validate voice pair (ensure they're distinct enough)
  static bool isValidVoicePair(VoiceProfile? voice1, VoiceProfile? voice2) {
    if (voice1 == null || voice2 == null) return false;
    if (voice1.id == voice2.id) return false;

    // Should have different genders OR different ages OR different accents
    return voice1.gender != voice2.gender ||
        voice1.age != voice2.age ||
        voice1.accent != voice2.accent;
  }

  /// Get default ElevenLabs voice pair for conversational podcasts
  /// V3 ALPHA ULTRA-REALISTIC: Archer (Natural Male) + Hope (Sultry Female)
  /// These are the most human-indistinguishable voices (99% realistic)
  /// Support audio tags for natural pauses, sighs, and emotional expression
  static (VoiceProfile, VoiceProfile) getDefaultElevenLabsConversationPair() {
    final voices = getElevenLabsVoices();

    // V3 ALPHA BEST: Archer (male natural & calm) + Hope (female sultry & soft)
    // Archer: Natural, calm voice perfect for storytelling and conversations
    // Hope: Natural vocal fry, soft delivery, perfect for intimate podcasts
    final host1 = voices.firstWhere(
      (v) => v.id == _archerVoiceId, // Archer ⭐ V3 ALPHA BEST MALE
      orElse: () => voices.firstWhere(
        (v) => v.id == 'pNInz6obpgDQGcFmaJgB', // Fallback: Adam
        orElse: () => voices.first,
      ),
    );

    final host2 = voices.firstWhere(
      (v) => v.id == _hopeVoiceId, // Hope ⭐ V3 ALPHA BEST FEMALE
      orElse: () => voices.firstWhere(
        (v) => v.id == '21m00Tcm4TlvDq8ikWAM', // Fallback: Rachel
        orElse: () => voices.where((v) => v.gender == VoiceGender.female).first,
      ),
    );

    return (host1, host2);
  }

  /// Get ElevenLabs voice pair for specific tone
  static (VoiceProfile, VoiceProfile) getElevenLabsVoicePairForTone(
      PodcastTone tone) {
    final voices = getElevenLabsVoices();

    switch (tone) {
      case PodcastTone.casual:
        // Sarah (friendly) + Josh (warm)
        return (
          voices.firstWhere((v) => v.id == 'EXAVITQu4vr4xnSDxMaL',
              orElse: () => voices.first),
          voices.firstWhere((v) => v.id == 'TxGEqnHWrfWFTfGW9XjX',
              orElse: () => voices[1]),
        );

      case PodcastTone.professional:
        // Rachel (professional) + Adam (deep)
        return (
          voices.firstWhere((v) => v.id == '21m00Tcm4TlvDq8ikWAM',
              orElse: () => voices.first),
          voices.firstWhere((v) => v.id == 'pNInz6obpgDQGcFmaJgB',
              orElse: () => voices[1]),
        );

      case PodcastTone.educational:
        // Rachel (professional) + Arnold (authoritative)
        return (
          voices.firstWhere((v) => v.id == '21m00Tcm4TlvDq8ikWAM',
              orElse: () => voices.first),
          voices.firstWhere((v) => v.id == 'VR6AewLTigWG4xSOukaG',
              orElse: () => voices[1]),
        );

      case PodcastTone.storytelling:
        // Dorothy (warm) + Patrick (calm)
        return (
          voices.firstWhere((v) => v.id == 'ThT5KcBeYPX3keUQqHPh',
              orElse: () => voices.first),
          voices.firstWhere((v) => v.id == 'ODq5zmih8GrVes37Dizd',
              orElse: () => voices[1]),
        );

      case PodcastTone.debate:
        // Elli (energetic) + Adam (authoritative)
        return (
          voices.firstWhere((v) => v.id == 'MF3mGyEYCl7XYWbV9V6O',
              orElse: () => voices.first),
          voices.firstWhere((v) => v.id == 'pNInz6obpgDQGcFmaJgB',
              orElse: () => voices[1]),
        );

      case PodcastTone.humorous:
        // Gigi (bright) + Sam (friendly)
        return (
          voices.firstWhere((v) => v.id == 'jBpfuIE2acCO8z3wKNLl',
              orElse: () => voices.first),
          voices.firstWhere((v) => v.id == 'yoZ06aMxZJJ28mfd3POQ',
              orElse: () => voices[1]),
        );

      case PodcastTone.motivational:
        // Elli (energetic) + Sam (friendly energetic)
        return (
          voices.firstWhere((v) => v.id == 'MF3mGyEYCl7XYWbV9V6O',
              orElse: () => voices.first),
          voices.firstWhere((v) => v.id == 'yoZ06aMxZJJ28mfd3POQ',
              orElse: () => voices[1]),
        );
    }
  }

  /// Check if a voice is an ElevenLabs voice (always true now)
  static bool isElevenLabsVoice(String voiceId) {
    return getElevenLabsVoices().any((v) => v.id == voiceId);
  }
}
