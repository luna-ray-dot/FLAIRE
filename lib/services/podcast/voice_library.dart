import '../../models/podcast/podcast_enhanced.dart';

/// Enterprise-grade voice library with comprehensive Google Cloud TTS voice options
/// Provides 15+ distinct voice profiles across different genders, ages, and characteristics
class VoiceLibrary {
  /// Get all available voice profiles
  static List<VoiceProfile> getAllVoices() {
    return [
      // Premium Neural2 Voices (High Quality)
      ...getPremiumVoices(),
      // Standard Voices (Good Quality)
      ...getStandardVoices(),
    ];
  }

  /// Get premium Neural2 voices (best quality)
  static List<VoiceProfile> getPremiumVoices() {
    return [
      // Female voices
      VoiceProfile(
        id: 'en-US-Neural2-C',
        name: 'Emma (Female - Warm & Friendly)',
        provider: 'google_cloud_tts',
        gender: VoiceGender.female,
        age: VoiceAge.young,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.friendly,
          VoiceCharacteristic.warm,
          VoiceCharacteristic.clear,
        ],
      ),
      VoiceProfile(
        id: 'en-US-Neural2-E',
        name: 'Rachel (Female - Professional)',
        provider: 'google_cloud_tts',
        gender: VoiceGender.female,
        age: VoiceAge.middleAged,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.professional,
          VoiceCharacteristic.authoritative,
          VoiceCharacteristic.clear,
        ],
      ),
      VoiceProfile(
        id: 'en-US-Neural2-F',
        name: 'Sarah (Female - Energetic)',
        provider: 'google_cloud_tts',
        gender: VoiceGender.female,
        age: VoiceAge.young,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.energetic,
          VoiceCharacteristic.friendly,
          VoiceCharacteristic.clear,
        ],
      ),
      VoiceProfile(
        id: 'en-US-Neural2-G',
        name: 'Jennifer (Female - Calm)',
        provider: 'google_cloud_tts',
        gender: VoiceGender.female,
        age: VoiceAge.middleAged,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.calm,
          VoiceCharacteristic.warm,
          VoiceCharacteristic.professional,
        ],
      ),
      VoiceProfile(
        id: 'en-US-Neural2-H',
        name: 'Michelle (Female - Mature)',
        provider: 'google_cloud_tts',
        gender: VoiceGender.female,
        age: VoiceAge.mature,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.authoritative,
          VoiceCharacteristic.professional,
          VoiceCharacteristic.clear,
        ],
      ),

      // Male voices
      VoiceProfile(
        id: 'en-US-Neural2-A',
        name: 'David (Male - Professional)',
        provider: 'google_cloud_tts',
        gender: VoiceGender.male,
        age: VoiceAge.middleAged,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.professional,
          VoiceCharacteristic.clear,
          VoiceCharacteristic.authoritative,
        ],
      ),
      VoiceProfile(
        id: 'en-US-Neural2-D',
        name: 'Michael (Male - Warm)',
        provider: 'google_cloud_tts',
        gender: VoiceGender.male,
        age: VoiceAge.middleAged,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.warm,
          VoiceCharacteristic.friendly,
          VoiceCharacteristic.clear,
        ],
      ),
      VoiceProfile(
        id: 'en-US-Neural2-I',
        name: 'James (Male - Deep)',
        provider: 'google_cloud_tts',
        gender: VoiceGender.male,
        age: VoiceAge.mature,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.deep,
          VoiceCharacteristic.authoritative,
          VoiceCharacteristic.calm,
        ],
      ),
      VoiceProfile(
        id: 'en-US-Neural2-J',
        name: 'Chris (Male - Energetic)',
        provider: 'google_cloud_tts',
        gender: VoiceGender.male,
        age: VoiceAge.young,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.energetic,
          VoiceCharacteristic.friendly,
          VoiceCharacteristic.clear,
        ],
      ),

      // British accent voices
      VoiceProfile(
        id: 'en-GB-Neural2-A',
        name: 'Oliver (Male - British)',
        provider: 'google_cloud_tts',
        gender: VoiceGender.male,
        age: VoiceAge.middleAged,
        accent: VoiceAccent.british,
        characteristics: [
          VoiceCharacteristic.professional,
          VoiceCharacteristic.clear,
          VoiceCharacteristic.authoritative,
        ],
      ),
      VoiceProfile(
        id: 'en-GB-Neural2-B',
        name: 'Emily (Female - British)',
        provider: 'google_cloud_tts',
        gender: VoiceGender.female,
        age: VoiceAge.young,
        accent: VoiceAccent.british,
        characteristics: [
          VoiceCharacteristic.friendly,
          VoiceCharacteristic.warm,
          VoiceCharacteristic.clear,
        ],
      ),
      VoiceProfile(
        id: 'en-GB-Neural2-C',
        name: 'Charlotte (Female - British Professional)',
        provider: 'google_cloud_tts',
        gender: VoiceGender.female,
        age: VoiceAge.middleAged,
        accent: VoiceAccent.british,
        characteristics: [
          VoiceCharacteristic.professional,
          VoiceCharacteristic.authoritative,
          VoiceCharacteristic.clear,
        ],
      ),

      // Australian accent voices
      VoiceProfile(
        id: 'en-AU-Neural2-A',
        name: 'Liam (Male - Australian)',
        provider: 'google_cloud_tts',
        gender: VoiceGender.male,
        age: VoiceAge.young,
        accent: VoiceAccent.australian,
        characteristics: [
          VoiceCharacteristic.friendly,
          VoiceCharacteristic.energetic,
          VoiceCharacteristic.clear,
        ],
      ),
      VoiceProfile(
        id: 'en-AU-Neural2-B',
        name: 'Sophie (Female - Australian)',
        provider: 'google_cloud_tts',
        gender: VoiceGender.female,
        age: VoiceAge.young,
        accent: VoiceAccent.australian,
        characteristics: [
          VoiceCharacteristic.friendly,
          VoiceCharacteristic.warm,
          VoiceCharacteristic.clear,
        ],
      ),
    ];
  }

  /// Get standard quality voices (good balance of quality and cost)
  static List<VoiceProfile> getStandardVoices() {
    return [
      VoiceProfile(
        id: 'en-US-Standard-A',
        name: 'Standard Male Voice',
        provider: 'google_cloud_tts',
        gender: VoiceGender.male,
        age: VoiceAge.middleAged,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.clear,
          VoiceCharacteristic.professional,
        ],
      ),
      VoiceProfile(
        id: 'en-US-Standard-C',
        name: 'Standard Female Voice',
        provider: 'google_cloud_tts',
        gender: VoiceGender.female,
        age: VoiceAge.middleAged,
        accent: VoiceAccent.american,
        characteristics: [
          VoiceCharacteristic.clear,
          VoiceCharacteristic.friendly,
        ],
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

  /// Get default voice pair for conversational podcasts (NotebookLM style)
  static (VoiceProfile, VoiceProfile) getDefaultConversationPair() {
    final voices = getPremiumVoices();

    // Default: Female (Emma) and Male (David) - warm and professional
    final host1 = voices.firstWhere(
      (v) => v.id == 'en-US-Neural2-C',
      orElse: () => voices.first,
    );

    final host2 = voices.firstWhere(
      (v) => v.id == 'en-US-Neural2-A',
      orElse: () => voices[1],
    );

    return (host1, host2);
  }

  /// Get recommended voice pairs for different tones
  static (VoiceProfile, VoiceProfile) getVoicePairForTone(PodcastTone tone) {
    final voices = getPremiumVoices();

    switch (tone) {
      case PodcastTone.casual:
        // Friendly female + warm male
        return (
          voices.firstWhere((v) => v.id == 'en-US-Neural2-C'),
          voices.firstWhere((v) => v.id == 'en-US-Neural2-D'),
        );

      case PodcastTone.professional:
        // Professional female + professional male
        return (
          voices.firstWhere((v) => v.id == 'en-US-Neural2-E'),
          voices.firstWhere((v) => v.id == 'en-US-Neural2-A'),
        );

      case PodcastTone.educational:
        // Clear female + authoritative male
        return (
          voices.firstWhere((v) => v.id == 'en-US-Neural2-F'),
          voices.firstWhere((v) => v.id == 'en-US-Neural2-I'),
        );

      case PodcastTone.storytelling:
        // Warm female + deep male
        return (
          voices.firstWhere((v) => v.id == 'en-US-Neural2-G'),
          voices.firstWhere((v) => v.id == 'en-US-Neural2-I'),
        );

      case PodcastTone.debate:
        // Energetic female + authoritative male
        return (
          voices.firstWhere((v) => v.id == 'en-US-Neural2-F'),
          voices.firstWhere((v) => v.id == 'en-US-Neural2-A'),
        );

      case PodcastTone.humorous:
        // Energetic voices
        return (
          voices.firstWhere((v) => v.id == 'en-US-Neural2-F'),
          voices.firstWhere((v) => v.id == 'en-US-Neural2-J'),
        );

      case PodcastTone.motivational:
        // Energetic female + energetic male
        return (
          voices.firstWhere((v) => v.id == 'en-US-Neural2-F'),
          voices.firstWhere((v) => v.id == 'en-US-Neural2-J'),
        );
    }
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
}
