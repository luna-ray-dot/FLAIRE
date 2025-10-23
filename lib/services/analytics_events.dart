/// Centralized analytics event names
class AnalyticsEvents {
  // Onboarding
  static const onboardingComplete = 'onboarding_complete';
  static const onboardingSkipped = 'onboarding_skipped';

  // Study
  static const studySessionViewOpened = 'study_session_view_opened';
  static const studyAnswerSubmitted = 'study_answer_submitted';
  static const studyDeckCompleted = 'study_deck_completed';
  static const ttsQuestionSpoken = 'tts_question_spoken';
  static const ttsAnswerSpoken = 'tts_answer_spoken';
  static const aiExplainRequested = 'ai_explain_requested';
  static const aiMnemonicRequested = 'ai_mnemonic_requested';
  static const flashcardBookmarked = 'flashcard_bookmarked';

  // Universal deck
  static const flashcardDeckStarted = 'flashcard_deck_started';
  static const flashcardDeckCompleted = 'flashcard_deck_completed';
  static const flashcardCardFlipped = 'flashcard_card_flipped';

  // Presence
  static const presenceJoin = 'presence_join';
  static const presenceLeave = 'presence_leave';

  // Exams (examples)
  static const examQuestionAdded = 'exam_question_added';
  static const examQuestionEdited = 'exam_question_edited';
  static const examQuestionDeleted = 'exam_question_deleted';

  // Generation
  static const examQuestionGenerated = 'exam_question_generated';

  // Common flashcard navigation
  static const flashcardQuestionChanged = 'flashcard_question_changed';

  // Review
  static const flashcardAnswerSubmitted = 'flashcard_answer_submitted';
  static const reviewSessionCompleted = 'review_session_completed';

  // Practice
  static const practiceAnswerSubmitted = 'practice_answer_submitted';
  static const practiceSessionCompleted = 'practice_session_completed';

  // Exam Taking
  static const examAnswerSubmitted = 'exam_answer_submitted';
}
