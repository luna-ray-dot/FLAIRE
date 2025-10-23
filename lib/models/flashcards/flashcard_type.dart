/// Enum for all supported flashcard types
enum FlashcardType {
  /// Traditional front/back card
  basic,

  /// Fill-in-the-blank with {{cloze}} deletions
  cloze,

  /// Image with masked regions to reveal
  imageOcclusion,

  /// Audio-based question and answer
  audio,

  /// Multiple choice with 2-6 options
  multipleChoice,

  /// Match terms with definitions
  matching,

  /// Order items in correct sequence
  sequencing,

  /// Type the correct answer (with fuzzy matching)
  typing,

  /// Draw or sketch the answer
  drawing,

  /// Code snippet with syntax highlighting
  code,
}

extension FlashcardTypeExtension on FlashcardType {
  String get displayName {
    switch (this) {
      case FlashcardType.basic:
        return 'Basic';
      case FlashcardType.cloze:
        return 'Cloze Deletion';
      case FlashcardType.imageOcclusion:
        return 'Image Occlusion';
      case FlashcardType.audio:
        return 'Audio';
      case FlashcardType.multipleChoice:
        return 'Multiple Choice';
      case FlashcardType.matching:
        return 'Matching';
      case FlashcardType.sequencing:
        return 'Sequencing';
      case FlashcardType.typing:
        return 'Typing';
      case FlashcardType.drawing:
        return 'Drawing';
      case FlashcardType.code:
        return 'Code';
    }
  }

  String get description {
    switch (this) {
      case FlashcardType.basic:
        return 'Front and back with text and images';
      case FlashcardType.cloze:
        return 'Fill in the blanks in context';
      case FlashcardType.imageOcclusion:
        return 'Hide parts of an image';
      case FlashcardType.audio:
        return 'Listen and recall';
      case FlashcardType.multipleChoice:
        return 'Choose from multiple options';
      case FlashcardType.matching:
        return 'Match related items';
      case FlashcardType.sequencing:
        return 'Put items in order';
      case FlashcardType.typing:
        return 'Type the correct answer';
      case FlashcardType.drawing:
        return 'Draw or sketch';
      case FlashcardType.code:
        return 'Code snippets and programming';
    }
  }

  String get iconName {
    switch (this) {
      case FlashcardType.basic:
        return 'layers';
      case FlashcardType.cloze:
        return 'text_fields';
      case FlashcardType.imageOcclusion:
        return 'image';
      case FlashcardType.audio:
        return 'audiotrack';
      case FlashcardType.multipleChoice:
        return 'radio_button_checked';
      case FlashcardType.matching:
        return 'compare_arrows';
      case FlashcardType.sequencing:
        return 'format_list_numbered';
      case FlashcardType.typing:
        return 'keyboard';
      case FlashcardType.drawing:
        return 'brush';
      case FlashcardType.code:
        return 'code';
    }
  }
}
