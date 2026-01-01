import 'dart:async';
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'rag_script_generation_service.dart';

/// Enterprise-grade Enhanced TTS Service with SSML and Prosody
///
/// Features:
/// - SSML (Speech Synthesis Markup Language) generation
/// - Prosody control (pitch, rate, volume)
/// - Emphasis detection and tagging
/// - Strategic pause insertion (300-500ms)
/// - VoiceProfile system with personality-based voices
/// - Emotion detection and tagging
/// - Natural speech patterns
/// - Break tag optimization
/// - Comprehensive error handling
class EnhancedTTSService {
  // Gemini model for SSML enhancement
  late final GenerativeModel _model;

  // API key
  final String _apiKey;

  // Configuration
  static const int maxRetries = 3;
  static const Duration retryDelay = Duration(seconds: 2);

  EnhancedTTSService({String? apiKey})
      : _apiKey = apiKey ?? dotenv.env['GEMINI_API_KEY']! {
    _model = GenerativeModel(
      model: 'gemini-1.5-flash', // ✅ FIX: Use stable model
      apiKey: _apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.3, // Lower temperature for consistent SSML
        topP: 0.95,
        topK: 40,
        maxOutputTokens: 8192,
      ),
    );
  }

  /// Convert plain script to SSML-enhanced script
  ///
  /// Takes a PodcastScript and enhances each exchange with:
  /// - SSML tags for prosody control
  /// - Strategic pauses at sentence boundaries
  /// - Emphasis on key terms
  /// - Voice-specific adjustments per host
  Future<SSMLScript> enhanceScriptWithSSML({
    required PodcastScript script,
    required VoiceProfile hostAProfile,
    required VoiceProfile hostBProfile,
    Function(double, String)? onProgress,
  }) async {
    onProgress?.call(0.0, 'Starting SSML enhancement...');

    final enhancedExchanges = <SSMLExchange>[];
    int totalExchanges = script.exchanges.length;

    for (int i = 0; i < totalExchanges; i++) {
      final exchange = script.exchanges[i];
      final profile = exchange.host == 'A' ? hostAProfile : hostBProfile;

      onProgress?.call(
        (i + 1) / totalExchanges * 0.8,
        'Enhancing exchange ${i + 1}/$totalExchanges...',
      );

      final ssmlExchange = await _enhanceExchangeWithSSML(
        exchange: exchange,
        profile: profile,
        style: script.style,
      );

      enhancedExchanges.add(ssmlExchange);
    }

    onProgress?.call(0.9, 'Optimizing breaks and pauses...');
    final optimized = _optimizeBreaks(enhancedExchanges);

    onProgress?.call(1.0, 'SSML enhancement complete');

    return SSMLScript(
      style: script.style,
      exchanges: optimized,
      targetDuration: script.targetDuration,
      estimatedDuration: script.estimatedDuration,
      hostAProfile: hostAProfile,
      hostBProfile: hostBProfile,
    );
  }

  /// Enhance a single exchange with SSML tags
  Future<SSMLExchange> _enhanceExchangeWithSSML({
    required ScriptExchange exchange,
    required VoiceProfile profile,
    required PodcastStyle style,
  }) async {
    // Retry logic
    int attempts = 0;
    Exception? lastError;

    while (attempts < maxRetries) {
      try {
        final prompt = _buildSSMLPrompt(
          text: exchange.text,
          profile: profile,
          style: style,
        );

        final response = await _model.generateContent([Content.text(prompt)]);
        final ssmlText = response.text?.trim() ?? '';

        if (ssmlText.isEmpty) {
          throw SSMLGenerationException('Empty SSML response from model');
        }

        // Parse SSML and validate
        final validated = _validateAndFixSSML(ssmlText);

        // Detect emotions for this exchange
        final emotions = await _detectEmotions(exchange.text);

        return SSMLExchange(
          host: exchange.host,
          text: exchange.text,
          ssmlText: validated,
          profile: profile,
          emotions: emotions,
        );
      } catch (e) {
        lastError = e is Exception ? e : Exception(e.toString());
        attempts++;

        if (attempts < maxRetries) {
          await Future.delayed(retryDelay * attempts);
        }
      }
    }

    // Fallback: Basic SSML wrapping
    print('⚠️ SSML generation failed after $maxRetries attempts: $lastError');
    return SSMLExchange(
      host: exchange.host,
      text: exchange.text,
      ssmlText: _generateBasicSSML(exchange.text, profile),
      profile: profile,
      emotions: [],
    );
  }

  /// Build prompt for SSML generation
  String _buildSSMLPrompt({
    required String text,
    required VoiceProfile profile,
    required PodcastStyle style,
  }) {
    return '''
You are an expert in Speech Synthesis Markup Language (SSML) for podcast production.

TASK: Convert the following podcast dialogue into SSML with natural prosody.

VOICE PROFILE:
- Name: ${profile.name}
- Base Pitch: ${profile.basePitch}
- Base Rate: ${profile.baseRate}
- Base Volume: ${profile.baseVolume}
- Personality: ${profile.personality}
- Emotion Range: ${profile.emotionRange.join(', ')}

PODCAST STYLE: ${style.name}

DIALOGUE:
$text

SSML GUIDELINES:
1. **Prosody Tags**: Use <prosody> for pitch, rate, and volume variations
   - Pitch: ${profile.basePitch} baseline, vary ±20% for emphasis
   - Rate: ${profile.baseRate} baseline, slow down for important points
   - Volume: ${profile.baseVolume} baseline, increase for emphasis

2. **Emphasis**: Use <emphasis level="strong"> for key terms, concepts, numbers
   - Strong: Technical terms, important names, critical numbers
   - Moderate: Supporting details, secondary concepts

3. **Breaks/Pauses**: Use <break time="Xms"/> strategically
   - 300ms: After major statements, before transitions
   - 500ms: After questions, before answers
   - 200ms: Natural sentence boundaries
   - 400ms: Before/after citations

4. **Say-as**: Use <say-as> for numbers, dates, acronyms
   - Numbers: <say-as interpret-as="cardinal">
   - Dates: <say-as interpret-as="date">
   - Acronyms: <say-as interpret-as="characters"> (for abbreviations)

5. **Natural Flow**:
   - Add slight pitch rise for questions (pitch="+10%")
   - Lower pitch for serious/thoughtful moments (pitch="-10%")
   - Speed up slightly for excitement (rate="110%")
   - Slow down for complex explanations (rate="90%")

6. **Citations**: Add brief pause before citations
   - <break time="300ms"/> [Source: ...]

IMPORTANT:
- Wrap ENTIRE output in <speak> tags
- Keep original text intact, only add SSML tags
- Preserve all citations exactly as written
- Don't add any explanations, just return SSML
- Make it sound natural and conversational

Return ONLY the SSML-enhanced text, starting with <speak> and ending with </speak>.
''';
  }

  /// Detect emotions in dialogue text
  Future<List<Emotion>> _detectEmotions(String text) async {
    try {
      final prompt = '''
Analyze the emotional tone of this podcast dialogue and identify the PRIMARY emotion(s).

DIALOGUE:
$text

AVAILABLE EMOTIONS:
- excitement (enthusiasm, energy, passion)
- curiosity (interest, wonder, inquisitiveness)
- skepticism (doubt, questioning, critical)
- concern (worry, caution, careful consideration)
- confidence (certainty, assurance, conviction)
- empathy (understanding, compassion, connection)
- humor (lightheartedness, wit, playfulness)
- seriousness (gravity, importance, weight)

Return ONLY a JSON array of emotions with confidence scores (0.0-1.0).
Only include emotions with confidence >= 0.6.

Format:
[
  {"emotion": "excitement", "confidence": 0.85},
  {"emotion": "curiosity", "confidence": 0.72}
]

Return ONLY the JSON array, no explanations.
''';

      final response = await _model.generateContent([Content.text(prompt)]);
      final jsonText = response.text?.trim() ?? '[]';

      // Extract JSON from markdown if present
      final jsonMatch =
          RegExp(r'```(?:json)?\s*(\[[\s\S]*?\])\s*```').firstMatch(jsonText);
      final cleanJson = jsonMatch?.group(1) ?? jsonText;

      final List<dynamic> emotionList = json.decode(cleanJson);

      return emotionList.map((e) {
        return Emotion(
          type: EmotionType.values.firstWhere(
            (et) => et.name == e['emotion'],
            orElse: () => EmotionType.confidence,
          ),
          confidence: (e['confidence'] as num).toDouble(),
        );
      }).toList();
    } catch (e) {
      print('⚠️ Emotion detection failed: $e');
      return [];
    }
  }

  /// Generate basic SSML as fallback
  String _generateBasicSSML(String text, VoiceProfile profile) {
    final buffer = StringBuffer();
    buffer.writeln('<speak>');
    buffer.write('<prosody ');
    buffer.write('pitch="${profile.basePitch}" ');
    buffer.write('rate="${profile.baseRate}" ');
    buffer.write('volume="${profile.baseVolume}">');

    // Add basic pauses at sentence boundaries
    final withPauses = text
        .replaceAll('. ', '.<break time="300ms"/> ')
        .replaceAll('? ', '?<break time="500ms"/> ')
        .replaceAll('! ', '!<break time="300ms"/> ');

    buffer.write(withPauses);
    buffer.write('</prosody>');
    buffer.writeln('\n</speak>');

    return buffer.toString();
  }

  /// Validate and fix SSML syntax
  String _validateAndFixSSML(String ssml) {
    var fixed = ssml.trim();

    // Ensure <speak> wrapper
    if (!fixed.startsWith('<speak>')) {
      fixed = '<speak>\n$fixed';
    }
    if (!fixed.endsWith('</speak>')) {
      fixed = '$fixed\n</speak>';
    }

    // Fix common errors
    fixed = fixed
        // Fix unclosed prosody tags
        .replaceAllMapped(
          RegExp(r'<prosody([^>]*)>(?![^<]*</prosody>)([^<]+)(?=<(?!prosody))'),
          (m) => '<prosody${m.group(1)}>${m.group(2)}</prosody>',
        )
        // Fix break tag format (should be self-closing)
        .replaceAll(RegExp(r'<break([^>]*)></break>'), '<break\\1/>')
        // Fix emphasis tags
        .replaceAllMapped(
          RegExp(
              r'<emphasis([^>]*)>(?![^<]*</emphasis>)([^<]+)(?=<(?!emphasis))'),
          (m) => '<emphasis${m.group(1)}>${m.group(2)}</emphasis>',
        )
        // Fix say-as tags
        .replaceAllMapped(
          RegExp(r'<say-as([^>]*)>(?![^<]*</say-as>)([^<]+)(?=<(?!say-as))'),
          (m) => '<say-as${m.group(1)}>${m.group(2)}</say-as>',
        )
        // Remove invalid characters in attribute values
        .replaceAll(RegExp(r'time="(\d+)ms?"'), 'time="\\1ms"');

    return fixed;
  }

  /// Optimize breaks and pauses across exchanges
  List<SSMLExchange> _optimizeBreaks(List<SSMLExchange> exchanges) {
    final optimized = <SSMLExchange>[];

    for (int i = 0; i < exchanges.length; i++) {
      var ssmlText = exchanges[i].ssmlText;

      // Add longer break between exchanges (speaker transition)
      if (i > 0 && exchanges[i].host != exchanges[i - 1].host) {
        // Insert break after opening prosody tag
        ssmlText = ssmlText.replaceFirst(
          RegExp(r'(<prosody[^>]*>)'),
          '\\1<break time="600ms"/>',
        );
      }

      // Add break before citations
      ssmlText = ssmlText.replaceAllMapped(
        RegExp(r'(\[Source:[^\]]+\])'),
        (m) => '<break time="300ms"/>${m.group(1)}<break time="300ms"/>',
      );

      optimized.add(SSMLExchange(
        host: exchanges[i].host,
        text: exchanges[i].text,
        ssmlText: ssmlText,
        profile: exchanges[i].profile,
        emotions: exchanges[i].emotions,
      ));
    }

    return optimized;
  }

  /// Export SSML script to file format
  String exportToSSML(SSMLScript script) {
    final buffer = StringBuffer();

    // SSML document header
    buffer.writeln('<?xml version="1.0" encoding="UTF-8"?>');
    buffer.writeln('<speak version="1.1"');
    buffer.writeln('  xmlns="http://www.w3.org/2001/10/synthesis"');
    buffer.writeln('  xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"');
    buffer.writeln(
        '  xsi:schemaLocation="http://www.w3.org/2001/10/synthesis http://www.w3.org/TR/speech-synthesis11/synthesis.xsd"');
    buffer.writeln('  xml:lang="en-US">');
    buffer.writeln();

    // Metadata comment
    buffer.writeln('<!-- Podcast Style: ${script.style.name} -->');
    buffer.writeln(
        '<!-- Target Duration: ${script.targetDuration.inMinutes} minutes -->');
    buffer.writeln(
        '<!-- Host A: ${script.hostAProfile.name} (${script.hostAProfile.personality}) -->');
    buffer.writeln(
        '<!-- Host B: ${script.hostBProfile.name} (${script.hostBProfile.personality}) -->');
    buffer.writeln();

    // Exchanges
    for (var exchange in script.exchanges) {
      buffer
          .writeln('<!-- Host ${exchange.host}: ${exchange.profile.name} -->');

      if (exchange.emotions.isNotEmpty) {
        final emotionsList = exchange.emotions
            .map((e) => '${e.type.name}(${e.confidence.toStringAsFixed(2)})')
            .join(', ');
        buffer.writeln('<!-- Emotions: $emotionsList -->');
      }

      // Extract just the inner SSML (remove outer <speak> tags)
      var innerSSML = exchange.ssmlText
          .replaceFirst(RegExp(r'^<speak>\s*'), '')
          .replaceFirst(RegExp(r'\s*</speak>$'), '');

      buffer.writeln(innerSSML);
      buffer.writeln();
    }

    buffer.writeln('</speak>');

    return buffer.toString();
  }

  /// Generate voice profiles for different host personalities
  static VoiceProfile createVoiceProfile({
    required String name,
    required HostPersonality personality,
  }) {
    switch (personality) {
      case HostPersonality.technicalExpert:
        return VoiceProfile(
          name: name,
          personality: 'Technical Expert - Patient Teacher',
          basePitch: 'medium',
          baseRate: '95%',
          baseVolume: 'medium',
          emotionRange: [
            EmotionType.confidence,
            EmotionType.empathy,
            EmotionType.seriousness
          ],
        );

      case HostPersonality.curiousQuestioner:
        return VoiceProfile(
          name: name,
          personality: 'Curious Questioner - Engaged Learner',
          basePitch: '+5%',
          baseRate: '100%',
          baseVolume: 'medium',
          emotionRange: [
            EmotionType.curiosity,
            EmotionType.excitement,
            EmotionType.empathy
          ],
        );

      case HostPersonality.clearCommunicator:
        return VoiceProfile(
          name: name,
          personality: 'Clear Communicator - Efficient Synthesizer',
          basePitch: 'medium',
          baseRate: '105%',
          baseVolume: 'medium',
          emotionRange: [
            EmotionType.confidence,
            EmotionType.clarity,
            EmotionType.empathy
          ],
        );

      case HostPersonality.criticalThinker:
        return VoiceProfile(
          name: name,
          personality: 'Critical Thinker - Devil\'s Advocate',
          basePitch: '-5%',
          baseRate: '95%',
          baseVolume: 'medium',
          emotionRange: [
            EmotionType.skepticism,
            EmotionType.curiosity,
            EmotionType.seriousness
          ],
        );

      case HostPersonality.objectivePresenter:
        return VoiceProfile(
          name: name,
          personality: 'Objective Presenter - Research Focused',
          basePitch: 'medium',
          baseRate: '95%',
          baseVolume: 'medium',
          emotionRange: [
            EmotionType.confidence,
            EmotionType.seriousness,
            EmotionType.clarity
          ],
        );

      case HostPersonality.passionateAdvocate:
        return VoiceProfile(
          name: name,
          personality: 'Passionate Advocate - Strong Conviction',
          basePitch: '+5%',
          baseRate: '105%',
          baseVolume: '+3dB',
          emotionRange: [
            EmotionType.confidence,
            EmotionType.excitement,
            EmotionType.conviction
          ],
        );

      case HostPersonality.thoughtfulDebater:
        return VoiceProfile(
          name: name,
          personality: 'Thoughtful Debater - Respectful Challenger',
          basePitch: 'medium',
          baseRate: '95%',
          baseVolume: 'medium',
          emotionRange: [
            EmotionType.empathy,
            EmotionType.curiosity,
            EmotionType.conviction
          ],
        );
    }
  }

  /// Resource cleanup
  void dispose() {
    // Cleanup if needed
  }
}

/// Voice profile for a podcast host
class VoiceProfile {
  /// Host name
  final String name;

  /// Personality description
  final String personality;

  /// Base pitch (e.g., "medium", "+10%", "-5%")
  final String basePitch;

  /// Base speaking rate (e.g., "100%", "95%")
  final String baseRate;

  /// Base volume (e.g., "medium", "+3dB", "-2dB")
  final String baseVolume;

  /// Range of emotions this host typically expresses
  final List<EmotionType> emotionRange;

  VoiceProfile({
    required this.name,
    required this.personality,
    required this.basePitch,
    required this.baseRate,
    required this.baseVolume,
    required this.emotionRange,
  });
}

/// Host personality types
enum HostPersonality {
  technicalExpert,
  curiousQuestioner,
  clearCommunicator,
  criticalThinker,
  objectivePresenter,
  passionateAdvocate,
  thoughtfulDebater,
}

/// SSML-enhanced podcast script
class SSMLScript {
  /// Podcast style
  final PodcastStyle style;

  /// SSML-enhanced exchanges
  final List<SSMLExchange> exchanges;

  /// Target duration
  final Duration targetDuration;

  /// Estimated duration
  final Duration estimatedDuration;

  /// Host A voice profile
  final VoiceProfile hostAProfile;

  /// Host B voice profile
  final VoiceProfile hostBProfile;

  SSMLScript({
    required this.style,
    required this.exchanges,
    required this.targetDuration,
    required this.estimatedDuration,
    required this.hostAProfile,
    required this.hostBProfile,
  });
}

/// Single exchange with SSML enhancements
class SSMLExchange {
  /// Host identifier ('A' or 'B')
  final String host;

  /// Original plain text
  final String text;

  /// SSML-enhanced text
  final String ssmlText;

  /// Voice profile for this host
  final VoiceProfile profile;

  /// Detected emotions in this exchange
  final List<Emotion> emotions;

  SSMLExchange({
    required this.host,
    required this.text,
    required this.ssmlText,
    required this.profile,
    required this.emotions,
  });

  /// Get dominant emotion (highest confidence)
  Emotion? get dominantEmotion {
    if (emotions.isEmpty) return null;
    return emotions.reduce((a, b) => a.confidence > b.confidence ? a : b);
  }
}

/// Emotion detected in dialogue
class Emotion {
  /// Type of emotion
  final EmotionType type;

  /// Confidence score (0.0-1.0)
  final double confidence;

  Emotion({
    required this.type,
    required this.confidence,
  });
}

/// Available emotion types
enum EmotionType {
  excitement,
  curiosity,
  skepticism,
  concern,
  confidence,
  empathy,
  humor,
  seriousness,
  clarity,
  conviction,
}

/// SSML generation exception
class SSMLGenerationException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;

  SSMLGenerationException(
    this.message, {
    this.code,
    this.originalError,
  });

  @override
  String toString() =>
      'SSMLGenerationException: $message${code != null ? ' (Code: $code)' : ''}${originalError != null ? '\nOriginal error: $originalError' : ''}';
}
