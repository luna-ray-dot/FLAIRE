enum LearningStyle {
  visual,
  auditory,
  kinesthetic,
  readingWriting,
  mixed,
}

extension LearningStyleExtension on LearningStyle {
  String get displayName {
    switch (this) {
      case LearningStyle.visual:
        return 'Visual';
      case LearningStyle.auditory:
        return 'Auditory';
      case LearningStyle.kinesthetic:
        return 'Kinesthetic';
      case LearningStyle.readingWriting:
        return 'Reading/Writing';
      case LearningStyle.mixed:
        return 'Mixed';
    }
  }

  String get description {
    switch (this) {
      case LearningStyle.visual:
        return 'Learn best through images, diagrams, and visual aids';
      case LearningStyle.auditory:
        return 'Learn best through listening and verbal instruction';
      case LearningStyle.kinesthetic:
        return 'Learn best through hands-on activities and movement';
      case LearningStyle.readingWriting:
        return 'Learn best through reading and writing activities';
      case LearningStyle.mixed:
        return 'Learn through a combination of different styles';
    }
  }

  List<String> get recommendedActivities {
    switch (this) {
      case LearningStyle.visual:
        return [
          'Use diagrams and charts',
          'Watch educational videos',
          'Create mind maps',
          'Use flashcards with images',
          'Color-code information',
        ];
      case LearningStyle.auditory:
        return [
          'Listen to lectures and podcasts',
          'Discuss topics with others',
          'Read aloud',
          'Use mnemonic devices',
          'Record yourself explaining concepts',
        ];
      case LearningStyle.kinesthetic:
        return [
          'Take frequent breaks',
          'Use hands-on activities',
          'Walk while studying',
          'Use physical objects to learn',
          'Practice with real examples',
        ];
      case LearningStyle.readingWriting:
        return [
          'Take detailed notes',
          'Rewrite information in your own words',
          'Create summaries',
          'Use lists and bullet points',
          'Write practice questions',
        ];
      case LearningStyle.mixed:
        return [
          'Combine visual and auditory methods',
          'Use interactive activities',
          'Switch between different approaches',
          'Adapt based on the content',
          'Use multiple study techniques',
        ];
    }
  }
}

