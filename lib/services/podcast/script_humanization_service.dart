import 'dart:math';

/// Script Humanization Service - NotebookLM-Style Natural Speech Patterns
///
/// Transforms robotic AI scripts into ultra-natural, conversational dialogue by adding:
/// 1. Disfluencies ("um", "uh", "like", "uhh", "mmm")
/// 2. Reactions ("Oh wow!", "That's fascinating!", "Are you sure?")
/// 3. Thoughtful pauses and processing sounds
/// 4. Back-channel responses ("Right", "Yeah", "Mm-hmm", "I see")
/// 5. Natural interruptions and overlaps
/// 6. Laughter cues ([laughs], [chuckles], [giggles])
/// 7. Questioning phrases ("Are you sure?", "Really?", "Wait, what?")
/// 8. Thinking out loud ("Let me think...", "So what you're saying is...")
/// 9. Self-corrections ("Well, actually...", "Or rather...")
/// 10. Vocal variety (pitch changes, emphasis, speed variations)
///
/// Matches NotebookLM's authentic podcast feel with natural human imperfections
class ScriptHumanizationService {
  final Random _random = Random();

  // Disfluencies and filler words (NotebookLM style)
  static const _fillerWords = [
    'um',
    'uh',
    'uhh',
    'mmm',
    'like',
    'you know',
    'I mean',
    'sort of',
    'kind of',
    'basically',
    'actually',
    'honestly',
    'literally',
    'essentially',
    'pretty much',
    'I guess',
    'I think',
    'in a way',
    'to be honest',
  ];

  // Reactions (NotebookLM authentic style)
  static const _excitedReactions = [
    'Oh wow!',
    'That\'s fascinating!',
    'Really?',
    'No way!',
    'That\'s incredible!',
    'Amazing!',
    'Whoa!',
    'Get out!',
    'Are you serious?',
    'That\'s wild!',
    'I had no idea!',
    'That\'s so cool!',
    'Mind-blowing!',
  ];

  static const _thoughtfulReactions = [
    'Hmm...',
    'Interesting...',
    'Let me think...',
    'Well...',
    'That\'s a good point...',
    'I see what you mean...',
    'Hmm, okay...',
    'Let\'s see...',
    'So...',
    'Right, so...',
  ];

  static const _questioningPhrases = [
    'Are you sure?',
    'Really?',
    'Wait, what?',
    'Hold on...',
    'Can you explain that?',
    'What do you mean?',
    'I\'m not following...',
    'Could you clarify?',
    'Wait, seriously?',
    'Is that right?',
    'Are you certain?',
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
    'That makes sense',
    'Oh yeah',
    'Definitely',
    'True',
    'Fair enough',
    'I see',
    'Got it',
    'Yep',
    'Uh-huh',
  ];

  static const _disagreementResponses = [
    'Hmm, I\'m not sure about that...',
    'Well, actually...',
    'But wait...',
    'Hold on...',
    'I see it differently...',
    'Wait, though...',
    'Hmm, but...',
    'I don\'t know about that...',
    'Are you sure about that?',
    'That doesn\'t sound right...',
  ];

  // Thinking out loud phrases (NotebookLM style)
  static const _thinkingPhrases = [
    'So what you\'re saying is...',
    'In other words...',
    'If I understand correctly...',
    'Let me get this straight...',
    'So basically...',
    'What I\'m hearing is...',
    'To put it another way...',
    'From what I gather...',
  ];

  // Self-correction phrases
  static const _correctionPhrases = [
    'Well, actually...',
    'Or rather...',
    'I mean...',
    'What I meant to say is...',
    'Let me rephrase that...',
    'Sorry, I meant...',
    'To clarify...',
    'What I should say is...',
  ];

  // Laughter cues (NotebookLM authentic)
  static const _laughterCues = [
    '[laughs]',
    '[chuckles]',
    '[giggles]',
    '[soft laugh]',
    '[nervous laugh]',
    '[both laugh]',
    '[light chuckle]',
  ];

  /// Humanize entire script with all enhancements (NotebookLM style)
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

      // 1. Add contractions first (sounds more natural)
      humanizedText = addContractions(humanizedText);

      // 2. Add filler words (10% of sentences - NotebookLM frequency)
      if (_shouldAddEnhancement(0.10)) {
        humanizedText = _addFillerWords(humanizedText);
      }

      // 3. Add reactions based on emotion (20% - more frequent)
      if (_shouldAddEnhancement(0.20)) {
        humanizedText = _addReactions(humanizedText, emotion);
      }

      // 4. Add questioning phrases (15% - NotebookLM does this a lot)
      if (_shouldAddEnhancement(0.15) && speaker != segments[0]['speaker']) {
        humanizedText = _addQuestioningPhrases(humanizedText);
      }

      // 5. Add thoughtful pauses
      if (_shouldAddEnhancement(0.12) && type != 'intro') {
        humanizedText = _addThoughtfulPauses(humanizedText);
      }

      // 6. Add thinking out loud phrases (8%)
      if (_shouldAddEnhancement(0.08)) {
        humanizedText = _addThinkingOutLoud(humanizedText);
      }

      // 7. Add self-corrections (5% - very natural)
      if (_shouldAddEnhancement(0.05)) {
        humanizedText = _addSelfCorrections(humanizedText);
      }

      // 8. Add back-channel responses (for second speaker)
      if (speaker != segments[0]['speaker'] && _shouldAddEnhancement(0.15)) {
        humanizedText = _addBackChannelResponses(humanizedText);
      }

      // 9. Add laughter cues for humorous content (5%)
      if (_shouldAddEnhancement(0.05)) {
        humanizedText = _addLaughterCues(humanizedText);
      }

      // 10. Add natural sentence breaks
      humanizedText = _addNaturalBreaks(humanizedText);

      segment['text'] = humanizedText;
      humanizedSegments.add(segment);

      // 11. Occasionally add interruption/quick response (12% - NotebookLM style)
      if (i < segments.length - 1 &&
          speaker != segments[i + 1]['speaker'] &&
          _shouldAddEnhancement(0.12)) {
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

    // Choose response type based on emotion and random chance
    if (emotion == 'excited' || emotion == 'enthusiastic') {
      response = _excitedReactions[_random.nextInt(_excitedReactions.length)];
    } else if (_random.nextDouble() < 0.2) {
      // 20% chance of disagreement for natural debate
      response = _disagreementResponses[
          _random.nextInt(_disagreementResponses.length)];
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

  /// Add questioning phrases (NotebookLM style - "Are you sure?", "Really?")
  String _addQuestioningPhrases(String text) {
    final question =
        _questioningPhrases[_random.nextInt(_questioningPhrases.length)];

    // 60% chance at end, 40% at start
    if (_random.nextDouble() < 0.6) {
      return '$text $question';
    } else {
      return '$question $text';
    }
  }

  /// Add thinking out loud phrases (NotebookLM style - "So what you're saying is...")
  String _addThinkingOutLoud(String text) {
    final thinking = _thinkingPhrases[_random.nextInt(_thinkingPhrases.length)];
    // Always prepend thinking phrases for natural flow
    return '$thinking $text';
  }

  /// Add self-corrections mid-sentence (NotebookLM style - "Well, actually...")
  String _addSelfCorrections(String text) {
    // Only correct if text has multiple sentences
    if (!text.contains('. ')) return text;

    final sentences = text.split('. ');
    if (sentences.length < 2) return text;

    final correction =
        _correctionPhrases[_random.nextInt(_correctionPhrases.length)];

    // Insert correction between first and second sentence
    final firstSentence = sentences[0];
    final rest = sentences.sublist(1).join('. ');

    return '$firstSentence. $correction $rest';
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
