# Model: EnhancedBattle (+ nested models)

Summary: Multiplayer quiz-battle domain including lobby, questions, participants with lifelines, settings/modifiers, results, and chat.

Core
- EnhancedBattle: id, name, type (quick|library), creatorId, subject, questionCount, difficulty, timePerQuestion, maxPlayers, access, battleCode?, status, questions[], participants[], settings, createdAt, startedAt?, completedAt?, currentQuestionIndex, results?

Nested Models
- BattleQuestion: id, question, options[], correctAnswer, explanation, difficulty, subject, timeLimit, points, hint?, metadata?
- BattleParticipant: userId, username, avatarUrl?, level, score, answers[], xpEarned, grade?, joinedAt, isReady, lifelinesUsed<Map<LifelineType,bool>>, answerTimes[], metadata?
- BattleSettings: enableGrading, modifiers[BattleModifier], allowLateJoins, enableHandicap, customSettings?
- BattleResult: battleId, participants[ParticipantResult], averageScore, averageGrade, completedAt, analytics?
- ParticipantResult: userId, username, rank, score, percentage, grade, xpEarned, correctAnswers, totalQuestions, xpBreakdown?, performance?
- BattleMessage: id, userId, username, message, timestamp, type (text|image|system), imageUrl?, metadata?

Enums
- BattleType, BattleStatus, BattleAccess, BattleDifficulty (+displayName), BattleModifier, MessageType, LifelineType

Key getters
- EnhancedBattle: isWaiting/Active/Completed/Cancelled, isFull/canJoin, creator, duration, currentQuestion, sortedParticipants
- Participant: correctAnswers, accuracy, averageAnswerTime, hasUsedAllLifelines, availableLifelines
- Settings: boolean flags for modifiers
- Result: winner, topThree, totalParticipants
- Message: isSystemMessage, isImageMessage, timeDisplay

Serialization
- String-based enum `.name` mapping; Timestamp fields normalized

Relationships/Usage
- Participants reference Users; subject string aligns to Subject.name
- Questions often sourced from `QuestionPool` (by subject/material linkage)
- Results feed into analytics/gamification (xp)

Notes
- Access control via BattleAccess; consider Firestore rules alignment
- Ensure subject string consistency across models
