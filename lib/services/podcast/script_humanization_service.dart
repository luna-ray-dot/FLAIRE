import 'dart:math';

/// Script Humanization Service - Add natural speech patterns
///
/// Transforms robotic AI scripts into natural, conversational dialogue by adding:
/// 1. Disfluencies ("um", "uh", "like")
/// 2. Reactions ("Oh wow!", "That's fascinating!")
/// 3. Thoughtful pauses
/// 4. Back-channel responses ("Right", "Yeah", "Mm-hmm")
/// 5. Natural interruptions
/// 6. Laughter cues
class ScriptHumanizationService {
  final Random _random = Random();

  // Disfluencies and filler words
  static const _fillerWords = [
    'um',
    'uh',
    'like',
    'you know',
    'I mean',
    'sort of',
    'kind of',
    'basically',
    'actually',
    'honestly',
    'literally'
  ];

  // Reactions
  static const _excitedReactions = [
    'Oh wow!',
    'That\'s fascinating!',
    'Really?',
    'No way!',
    'That\'s incredible!',
    'Amazing!',
    'Whoa!',
    'Get out!'
  ];

  static const _thoughtfulReactions = [
    'Hmm...',
    'Interesting...',
    'Let me think...',
    'Well...',
    'That\'s a good point...',
    'I see what you mean...'
  ];

  static const _agreementResponses = [
    'Right',
    'Yeah',
    'Exactly',
    'Absolutely',
    'For sure',
    'Mm-hmm',
    'Totally',
    'I agree',
    'That makes sense'
  ];

  // ignore: unused_field
  static const _disagreementResponses = [
    'Hmm, I\'m not sure about that...',
    'Well, actually...',
    'But wait...',
    'Hold on...',
    'I see it differently...'
  ];

  // Laughter cues
  static const _laughterCues = [
    '[laughs]',
    '[chuckles]',
    '[giggles]',
    '[soft laugh]'
  ];

  /// Humanize entire script with all enhancements
  Map<String, dynamic> humanizeScript(Map<String, dynamic> script) {
    final segments = List<Map<String, dynamic>>.from(script['segments'] ?? []);
    final humanizedSegments = <Map<String, dynamic>>[];

    for (var i = 0; i < segments.length; i++) {
      final segment = Map<String, dynamic>.from(segments[i]);
      final text = segment['text'] as String;
      final speaker = segment['speaker'] as String;
      final type = segment['type'] as String? ?? 'main';
      final emotion = segment['emotion'] as String? ?? 'neutral';

      // Apply humanization based on context
      String humanizedText = text;

      // 1. Add filler words (5% of sentences)
      if (_shouldAddEnhancement(0.05)) {
        humanizedText = _addFillerWords(humanizedText);
      }

      // 2. Add reactions based on emotion
      if (_shouldAddEnhancement(0.15)) {
        humanizedText = _addReactions(humanizedText, emotion);
      }

      // 3. Add thoughtful pauses
      if (_shouldAddEnhancement(0.10) && type != 'intro') {
        humanizedText = _addThoughtfulPauses(humanizedText);
      }

      // 4. Add back-channel responses (for second speaker)
      if (speaker == 'host2' && _shouldAddEnhancement(0.12)) {
        humanizedText = _addBackChannelResponses(humanizedText);
      }

      // 5. Add laughter cues for humorous content
      if (_shouldAddEnhancement(0.03)) {
        humanizedText = _addLaughterCues(humanizedText);
      }

      // 6. Add natural sentence breaks
      humanizedText = _addNaturalBreaks(humanizedText);

      segment['text'] = humanizedText;
      humanizedSegments.add(segment);

      // 7. Occasionally add interruption/quick response
      if (i < segments.length - 1 &&
          speaker != segments[i + 1]['speaker'] &&
          _shouldAddEnhancement(0.08)) {
        humanizedSegments.add(_createQuickResponse(
          segments[i + 1]['speaker'] as String,
          emotion,
        ));
      }
    }

    return {
      ...script,
      'segments': humanizedSegments,
    };
  }

  /// Add filler words strategically
  String _addFillerWords(String text) {
    final sentences = text.split('. ').where((s) => s.isNotEmpty).toList();
    if (sentences.isEmpty) return text;

    final targetIndex = _random.nextInt(sentences.length);
    final words = sentences[targetIndex].split(' ');

    if (words.length > 5) {
      final insertPos = _random.nextInt(words.length - 2) + 1;
      final filler = _fillerWords[_random.nextInt(_fillerWords.length)];
      words.insert(insertPos, filler);
      sentences[targetIndex] = words.join(' ');
    }

    return sentences.join('. ') + (text.endsWith('.') ? '' : '.');
  }

  /// Add reactions based on emotion
  String _addReactions(String text, String emotion) {
    String reaction;

    switch (emotion) {
      case 'excited':
      case 'enthusiastic':
        reaction = _excitedReactions[_random.nextInt(_excitedReactions.length)];
        break;
      case 'thoughtful':
      case 'curious':
        reaction =
            _thoughtfulReactions[_random.nextInt(_thoughtfulReactions.length)];
        break;
      default:
        reaction = _random.nextBool()
            ? _excitedReactions[_random.nextInt(_excitedReactions.length)]
            : _thoughtfulReactions[
                _random.nextInt(_thoughtfulReactions.length)];
    }

    // Add at beginning or between sentences
    if (_random.nextBool() && text.contains('. ')) {
      final parts = text.split('. ');
      final insertAt = _random.nextInt(parts.length - 1);
      parts.insert(insertAt + 1, reaction);
      return parts.join('. ');
    } else {
      return '$reaction $text';
    }
  }

  /// Add thoughtful pauses
  String _addThoughtfulPauses(String text) {
    final pauses = ['...', '... '];
    final pause = pauses[_random.nextInt(pauses.length)];

    final sentences = text.split('. ').where((s) => s.isNotEmpty).toList();
    if (sentences.length > 1) {
      final insertAt = _random.nextInt(sentences.length - 1);
      sentences[insertAt] = sentences[insertAt] + pause;
      return sentences.join('. ') + (text.endsWith('.') ? '' : '.');
    }

    return text;
  }

  /// Add back-channel responses (agreement sounds)
  String _addBackChannelResponses(String text) {
    final response =
        _agreementResponses[_random.nextInt(_agreementResponses.length)];

    // Add at beginning with comma
    return '$response, $text';
  }

  /// Add laughter cues
  String _addLaughterCues(String text) {
    final laugh = _laughterCues[_random.nextInt(_laughterCues.length)];

    if (text.contains('. ')) {
      final sentences = text.split('. ');
      final insertAt = _random.nextInt(sentences.length);
      sentences[insertAt] = '${sentences[insertAt]} $laugh';
      return sentences.join('. ');
    }

    return '$text $laugh';
  }

  /// Add natural sentence breaks
  String _addNaturalBreaks(String text) {
    // Replace some commas with longer pauses
    if (text.contains(',') && _shouldAddEnhancement(0.2)) {
      final parts = text.split(',');
      final index = _random.nextInt(parts.length - 1);
      parts[index] = '${parts[index]}...';
      return parts.join(',');
    }
    return text;
  }

  /// Create quick interruption/response
  Map<String, dynamic> _createQuickResponse(String speaker, String emotion) {
    String response;

    if (emotion == 'excited' || emotion == 'enthusiastic') {
      response = _excitedReactions[_random.nextInt(_excitedReactions.length)];
    } else {
      response =
          _agreementResponses[_random.nextInt(_agreementResponses.length)];
    }

    return {
      'speaker': speaker,
      'role': speaker,
      'text': response,
      'type': 'agreement',
      'emotion': 'engaged',
      'order': -1, // Will be reordered
      'startTime': 0,
      'endTime': 2,
    };
  }

  /// Decide if enhancement should be applied based on probability
  bool _shouldAddEnhancement(double probability) {
    return _random.nextDouble() < probability;
  }

  /// Add conversational contractions
  String addContractions(String text) {
    final contractions = {
      'is not': 'isn\'t',
      'are not': 'aren\'t',
      'was not': 'wasn\'t',
      'were not': 'weren\'t',
      'have not': 'haven\'t',
      'has not': 'hasn\'t',
      'had not': 'hadn\'t',
      'will not': 'won\'t',
      'would not': 'wouldn\'t',
      'should not': 'shouldn\'t',
      'could not': 'couldn\'t',
      'do not': 'don\'t',
      'does not': 'doesn\'t',
      'did not': 'didn\'t',
      'cannot': 'can\'t',
      'I am': 'I\'m',
      'you are': 'you\'re',
      'we are': 'we\'re',
      'they are': 'they\'re',
      'I have': 'I\'ve',
      'you have': 'you\'ve',
      'we have': 'we\'ve',
      'they have': 'they\'ve',
      'I will': 'I\'ll',
      'you will': 'you\'ll',
      'we will': 'we\'ll',
      'they will': 'they\'ll',
      'it is': 'it\'s',
      'that is': 'that\'s',
      'what is': 'what\'s',
      'there is': 'there\'s',
    };

    String result = text;
    contractions.forEach((formal, casual) {
      result = result.replaceAll(formal, casual);
      // Also handle capitalized versions
      result = result.replaceAll(
        formal[0].toUpperCase() + formal.substring(1),
        casual[0].toUpperCase() + casual.substring(1),
      );
    });

    return result;
  }

  /// Add emphasis markers for TTS
  String addEmphasis(String text, List<String> emphasisWords) {
    String result = text;

    for (final word in emphasisWords) {
      // Add SSML-like emphasis (for TTS processing)
      result = result.replaceAllMapped(
        RegExp('\\b$word\\b', caseSensitive: false),
        (match) => '<emphasis>${match.group(0)}</emphasis>',
      );
    }

    return result;
  }
}
