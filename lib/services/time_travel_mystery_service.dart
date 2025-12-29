import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../config/environment_config.dart';
import '../utils/logger.dart';
import '../providers/gamification_provider.dart';

/// Time Travel & Mystery Location Service
/// Revolutionary educational features:
/// 1. TIME TRAVEL MODE - Experience locations in different historical periods
/// 2. MYSTERY LOCATION GAME - Progressive clue-based location guessing with XP rewards
class TimeTravelMysteryService {
  static final TimeTravelMysteryService _instance =
      TimeTravelMysteryService._internal();
  factory TimeTravelMysteryService() => _instance;
  TimeTravelMysteryService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  GenerativeModel? _model;

  // Active mystery game sessions (userId -> MysteryGameSession)
  final Map<String, MysteryGameSession> _activeMysteries = {};

  // User statistics for mysteries
  final Map<String, MysteryUserStats> _userStats = {};

  /// Initialize the service
  void initialize() {
    try {
      if (EnvironmentConfig.geminiApiKey.isEmpty) {
        Logger.warning(
            '⚠️ Gemini API key not configured for Time Travel service');
        return;
      }

      _model = GenerativeModel(
        model: 'gemini-2.0-flash-exp',
        apiKey: EnvironmentConfig.geminiApiKey,
      );

      Logger.info('✅ Time Travel & Mystery Service initialized');
    } catch (e) {
      Logger.error('❌ Failed to initialize Time Travel service: $e');
    }
  }

  // ==================== TIME TRAVEL MODE ====================

  /// Generate time travel context for a location at a specific year/era
  Future<TimeTravelContext> generateTimeTravelContext({
    required String location,
    required String timeQuery, // e.g., "1789", "medieval times", "100 BC"
    String subject = 'general',
  }) async {
    if (_model == null) {
      initialize();
      if (_model == null) {
        return _getFallbackTimeTravel(location, timeQuery);
      }
    }

    try {
      final prompt = _buildTimeTravelPrompt(
        location: location,
        timeQuery: timeQuery,
        subject: subject,
      );

      Logger.info(
          '🕰️ Generating time travel context: $location in $timeQuery');

      final response = await _model!.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      return _parseTimeTravelContext(text, location, timeQuery, subject);
    } catch (e) {
      Logger.error('❌ Error generating time travel context: $e');
      return _getFallbackTimeTravel(location, timeQuery);
    }
  }

  /// Build AI prompt for time travel
  String _buildTimeTravelPrompt({
    required String location,
    required String timeQuery,
    required String subject,
  }) {
    return '''
You are a TIME TRAVEL GUIDE helping students experience history firsthand.

LOCATION: $location
TIME PERIOD: $timeQuery
SUBJECT FOCUS: $subject

Generate a comprehensive time travel experience in JSON format:

{
  "era_name": "Clear name of this time period (e.g., 'French Revolution Era', 'Roman Empire')",
  "exact_date_range": "Specific dates (e.g., '1789-1799', '27 BC - 476 AD')",
  "immersive_description": "3-4 sentences describing what it looks/sounds/smells like AS IF you're there now",
  "what_you_see": [
    "First-person description of buildings/structures",
    "What people are wearing",
    "What's happening in the streets",
    "The atmosphere and mood",
    "Technology level and tools"
  ],
  "who_lived_here": [
    {
      "name": "Famous person's name",
      "role": "What they did",
      "significance": "Why they matter"
    }
  ],
  "major_events": [
    {
      "event": "What happened",
      "date": "When it happened",
      "impact": "Why it mattered"
    }
  ],
  "daily_life": {
    "social_classes": "Description of social hierarchy",
    "typical_day": "What an average day looked like",
    "food_drink": "What people ate and drank",
    "entertainment": "How people had fun",
    "dangers": "What threats existed"
  },
  "before_after": {
    "what_changed": "Major differences from previous era",
    "what_stayed_same": "Continuities with previous era",
    "legacy": "How this era influenced the future"
  },
  "time_travel_tips": [
    "Practical advice for surviving this era",
    "What to avoid doing",
    "How to blend in"
  ],
  "compare_to_today": [
    "Major differences from modern times",
    "Surprising similarities",
    "Technology gaps"
  ],
  "other_eras": [
    {
      "era": "Another interesting time period for this location",
      "year": "Approximate date",
      "why_visit": "What makes it interesting"
    }
  ],
  "quiz": [
    {
      "question": "Question about this time period",
      "options": ["A", "B", "C", "D"],
      "correct": 0,
      "explanation": "Why this is correct"
    }
  ]
}

IMPORTANT: 
- Be historically accurate
- Make it immersive and vivid
- Focus on $subject aspects when relevant
- Include sensory details (sights, sounds, smells)
- Return ONLY valid JSON, no markdown formatting
''';
  }

  /// Parse time travel JSON response
  TimeTravelContext _parseTimeTravelContext(
    String jsonText,
    String location,
    String timeQuery,
    String subject,
  ) {
    try {
      // Clean JSON
      jsonText =
          jsonText.replaceAll('```json', '').replaceAll('```', '').trim();

      final Map<String, dynamic> json = parseJson(jsonText);

      return TimeTravelContext(
        location: location,
        timeQuery: timeQuery,
        eraName: json['era_name'] ?? 'Unknown Era',
        exactDateRange: json['exact_date_range'] ?? timeQuery,
        immersiveDescription: json['immersive_description'] ?? '',
        whatYouSee: List<String>.from(json['what_you_see'] ?? []),
        whoLivedHere: (json['who_lived_here'] as List?)
                ?.map((p) => HistoricalPerson(
                      name: p['name'] ?? '',
                      role: p['role'] ?? '',
                      significance: p['significance'] ?? '',
                    ))
                .toList() ??
            [],
        majorEvents: (json['major_events'] as List?)
                ?.map((e) => HistoricalEvent(
                      event: e['event'] ?? '',
                      date: e['date'] ?? '',
                      impact: e['impact'] ?? '',
                    ))
                .toList() ??
            [],
        dailyLife: DailyLife(
          socialClasses: json['daily_life']?['social_classes'] ?? '',
          typicalDay: json['daily_life']?['typical_day'] ?? '',
          foodDrink: json['daily_life']?['food_drink'] ?? '',
          entertainment: json['daily_life']?['entertainment'] ?? '',
          dangers: json['daily_life']?['dangers'] ?? '',
        ),
        beforeAfter: BeforeAfter(
          whatChanged: json['before_after']?['what_changed'] ?? '',
          whatStayedSame: json['before_after']?['what_stayed_same'] ?? '',
          legacy: json['before_after']?['legacy'] ?? '',
        ),
        timeTravelTips: List<String>.from(json['time_travel_tips'] ?? []),
        compareToToday: List<String>.from(json['compare_to_today'] ?? []),
        otherEras: (json['other_eras'] as List?)
                ?.map((e) => OtherEra(
                      era: e['era'] ?? '',
                      year: e['year'] ?? '',
                      whyVisit: e['why_visit'] ?? '',
                    ))
                .toList() ??
            [],
        quiz: (json['quiz'] as List?)
                ?.map((q) => TimeTravelQuiz(
                      question: q['question'] ?? '',
                      options: List<String>.from(q['options'] ?? []),
                      correctIndex: q['correct'] ?? 0,
                      explanation: q['explanation'] ?? '',
                    ))
                .toList() ??
            [],
      );
    } catch (e) {
      Logger.error('❌ Error parsing time travel JSON: $e');
      return _getFallbackTimeTravel(location, timeQuery);
    }
  }

  /// Fallback time travel context
  TimeTravelContext _getFallbackTimeTravel(String location, String timeQuery) {
    return TimeTravelContext(
      location: location,
      timeQuery: timeQuery,
      eraName: 'Historical Period',
      exactDateRange: timeQuery,
      immersiveDescription:
          'Step back in time to experience $location during $timeQuery.',
      whatYouSee: [
        'The landscape and architecture of the era',
        'People going about their daily lives',
        'The technology and tools of the time',
      ],
      whoLivedHere: [],
      majorEvents: [],
      dailyLife: DailyLife(
        socialClasses: 'Various social classes existed during this time.',
        typicalDay: 'Daily life varied by social status and occupation.',
        foodDrink: 'Local food and drink were staples of daily life.',
        entertainment: 'Entertainment options reflected the era.',
        dangers: 'Various dangers and challenges existed.',
      ),
      beforeAfter: BeforeAfter(
        whatChanged: 'Many aspects of life were different from previous eras.',
        whatStayedSame: 'Some traditions and practices continued.',
        legacy: 'This period influenced future generations.',
      ),
      timeTravelTips: [
        'Learn about the customs and etiquette of the time',
        'Understand the political and social context',
        'Respect the historical significance',
      ],
      compareToToday: [
        'Technology was vastly different',
        'Social structures have evolved',
        'Daily life has transformed significantly',
      ],
      otherEras: [],
      quiz: [],
    );
  }

  // ==================== MYSTERY LOCATION GAME ====================

  /// Start a new mystery location game
  Future<MysteryGameSession> startMysteryGame({
    required String userId,
    MysteryDifficulty difficulty = MysteryDifficulty.medium,
    String? category, // history, geography, landmarks, nature
  }) async {
    if (_model == null) {
      initialize();
      if (_model == null) {
        throw Exception('AI model not initialized');
      }
    }

    try {
      // Generate mystery location
      final mystery = await _generateMysteryLocation(difficulty, category);

      // Create game session
      final session = MysteryGameSession(
        userId: userId,
        mystery: mystery,
        startTime: DateTime.now(),
        cluesRevealed: 0,
        guessesRemaining: _getMaxGuesses(difficulty),
        difficulty: difficulty,
        category: category,
      );

      // Store session
      _activeMysteries[userId] = session;

      // Load user stats
      await _loadUserStats(userId);

      Logger.info(
          '🕵️ Mystery game started for user $userId: ${mystery.location}');

      return session;
    } catch (e) {
      Logger.error('❌ Error starting mystery game: $e');
      rethrow;
    }
  }

  /// Generate a mystery location with progressive clues
  Future<MysteryLocation> _generateMysteryLocation(
    MysteryDifficulty difficulty,
    String? category,
  ) async {
    final prompt = _buildMysteryLocationPrompt(difficulty, category);

    Logger.info(
        '🎯 Generating mystery location (${difficulty.name}, $category)');

    final response = await _model!.generateContent([Content.text(prompt)]);
    final text = response.text ?? '';

    return _parseMysteryLocation(text, difficulty);
  }

  /// Build AI prompt for mystery location
  String _buildMysteryLocationPrompt(
    MysteryDifficulty difficulty,
    String? category,
  ) {
    final categoryStr =
        category != null ? 'Category: $category' : 'Any category';
    final difficultyDesc = {
      MysteryDifficulty.easy:
          'well-known, iconic locations (e.g., Eiffel Tower, Statue of Liberty)',
      MysteryDifficulty.medium: 'famous but less obvious locations',
      MysteryDifficulty.hard: 'obscure or challenging locations',
      MysteryDifficulty.expert: 'extremely difficult, lesser-known locations',
    }[difficulty];

    return '''
Generate a MYSTERY LOCATION game for students.
$categoryStr
Difficulty: ${difficulty.name} ($difficultyDesc)

Create PROGRESSIVE CLUES that get more specific:
- Clue 1: Vague, could be many places
- Clue 2: Narrows it down significantly
- Clue 3: Geographic or regional hint
- Clue 4: More specific details
- Clue 5: Very strong hint
- Clue 6: Almost gives it away
- Clue 7: Extremely obvious (for hints)

Return JSON:
{
  "location": "Exact name of the location",
  "clues": [
    "Clue 1 (most vague)",
    "Clue 2",
    "Clue 3",
    "Clue 4",
    "Clue 5",
    "Clue 6",
    "Clue 7 (most obvious)"
  ],
  "answer_variations": [
    "Correct answer",
    "Alternative correct name",
    "Common abbreviation"
  ],
  "category": "landmark/historical/natural/city",
  "continent": "Continent name",
  "country": "Country name",
  "fun_facts": [
    "Interesting fact 1",
    "Interesting fact 2",
    "Interesting fact 3"
  ],
  "educational_value": "Why learning about this location matters",
  "difficulty_rating": ${difficulty.index + 1}
}

IMPORTANT:
- Make clues educational and interesting
- Ensure progressive difficulty
- Include geographic and cultural clues
- Return ONLY valid JSON
''';
  }

  /// Parse mystery location JSON
  MysteryLocation _parseMysteryLocation(
      String jsonText, MysteryDifficulty difficulty) {
    try {
      jsonText =
          jsonText.replaceAll('```json', '').replaceAll('```', '').trim();

      final json = parseJson(jsonText);

      return MysteryLocation(
        location: json['location'] ?? 'Unknown Location',
        clues: List<String>.from(json['clues'] ?? []),
        answerVariations: List<String>.from(json['answer_variations'] ?? []),
        category: json['category'] ?? 'general',
        continent: json['continent'] ?? '',
        country: json['country'] ?? '',
        funFacts: List<String>.from(json['fun_facts'] ?? []),
        educationalValue: json['educational_value'] ?? '',
        difficultyRating: json['difficulty_rating'] ?? difficulty.index + 1,
      );
    } catch (e) {
      Logger.error('❌ Error parsing mystery location: $e');
      rethrow;
    }
  }

  /// Reveal next clue
  MysteryGameSession revealNextClue(String userId) {
    final session = _activeMysteries[userId];
    if (session == null) {
      throw Exception('No active mystery game for user');
    }

    if (session.cluesRevealed >= session.mystery.clues.length) {
      throw Exception('All clues already revealed');
    }

    session.cluesRevealed++;
    session.cluesRevealedAt.add(DateTime.now());

    Logger.info('🔍 Clue ${session.cluesRevealed} revealed for user $userId');

    return session;
  }

  /// Submit a guess
  Future<MysteryGuessResult> submitGuess({
    required String userId,
    required String guess,
  }) async {
    final session = _activeMysteries[userId];
    if (session == null) {
      throw Exception('No active mystery game for user');
    }

    if (session.isComplete) {
      throw Exception('Game already complete');
    }

    if (session.guessesRemaining <= 0) {
      throw Exception('No guesses remaining');
    }

    // Check if guess is correct
    final normalizedGuess = guess.toLowerCase().trim();
    final isCorrect = session.mystery.answerVariations.any(
      (answer) => answer.toLowerCase().trim() == normalizedGuess,
    );

    session.guessesRemaining--;
    session.guesses.add(guess);

    MysteryGuessResult result;

    if (isCorrect) {
      // CORRECT GUESS!
      session.isComplete = true;
      session.isCorrect = true;
      session.completedAt = DateTime.now();

      // Calculate XP reward
      final xpReward = _calculateMysteryXP(session);
      session.xpEarned = xpReward;

      // Award XP using gamification provider
      await _awardMysteryXP(userId, xpReward, session);

      // Update user stats
      await _updateUserStats(userId, session);

      result = MysteryGuessResult(
        isCorrect: true,
        isGameOver: true,
        correctAnswer: session.mystery.location,
        xpEarned: xpReward,
        cluesUsed: session.cluesRevealed,
        timeSpent: session.completedAt!.difference(session.startTime),
        streak: _userStats[userId]?.currentStreak ?? 0,
        message: _getSuccessMessage(session),
        funFacts: session.mystery.funFacts,
      );

      Logger.info('✅ Correct guess! User $userId earned $xpReward XP');
    } else {
      // Wrong guess
      final isGameOver = session.guessesRemaining <= 0;

      if (isGameOver) {
        session.isComplete = true;
        session.isCorrect = false;
        session.completedAt = DateTime.now();

        // Update stats (failed attempt)
        await _updateUserStats(userId, session);
      }

      result = MysteryGuessResult(
        isCorrect: false,
        isGameOver: isGameOver,
        correctAnswer: isGameOver ? session.mystery.location : null,
        guessesRemaining: session.guessesRemaining,
        hint: _getHint(session, guess),
        message: isGameOver
            ? '❌ Out of guesses! The answer was: ${session.mystery.location}'
            : '❌ Not quite! Try again.',
      );

      Logger.info('❌ Wrong guess from user $userId: $guess');
    }

    return result;
  }

  /// Calculate XP reward for mystery game
  int _calculateMysteryXP(MysteryGameSession session) {
    // Base XP by difficulty
    final baseXP = {
      MysteryDifficulty.easy: 50,
      MysteryDifficulty.medium: 100,
      MysteryDifficulty.hard: 200,
      MysteryDifficulty.expert: 400,
    }[session.difficulty]!;

    // Clue bonus (fewer clues = more XP)
    final clueMultiplier = {
          1: 3.0, // 300%
          2: 2.5, // 250%
          3: 2.0, // 200%
          4: 1.5, // 150%
          5: 1.2, // 120%
          6: 1.0, // 100%
          7: 0.8, // 80%
        }[session.cluesRevealed] ??
        0.5;

    // Speed bonus (under 30 seconds per clue)
    final duration = session.completedAt!.difference(session.startTime);
    final avgTimePerClue = duration.inSeconds / session.cluesRevealed;
    final speedBonus = avgTimePerClue < 30 ? baseXP * 0.5 : 0;

    // First try bonus
    final firstTryBonus = session.guesses.length == 1 ? baseXP * 0.5 : 0;

    // Streak multiplier
    final streak = _userStats[session.userId]?.currentStreak ?? 0;
    final streakMultiplier =
        1.0 + (min(streak, 10) * 0.1); // Up to 2x at 10 streak

    final totalXP = ((baseXP * clueMultiplier) + speedBonus + firstTryBonus) *
        streakMultiplier;

    return totalXP.round();
  }

  /// Award XP for mystery game
  Future<void> _awardMysteryXP(
    String userId,
    int xpAmount,
    MysteryGameSession session,
  ) async {
    try {
      // Use gamification provider to award XP
      final gamificationProvider = GamificationProvider();
      await gamificationProvider.awardXP(
        userId,
        xpAmount,
        'Mystery Location Game: ${session.mystery.location} (${session.cluesRevealed} clues)',
      );

      // Store mystery game result in Firestore
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('mystery_games')
          .add({
        'location': session.mystery.location,
        'difficulty': session.difficulty.name,
        'cluesUsed': session.cluesRevealed,
        'guesses': session.guesses,
        'xpEarned': xpAmount,
        'completedAt': FieldValue.serverTimestamp(),
        'timeSpent':
            session.completedAt!.difference(session.startTime).inSeconds,
        'isCorrect': session.isCorrect,
      });

      Logger.info('💰 Awarded $xpAmount XP to user $userId for mystery game');
    } catch (e) {
      Logger.error('❌ Error awarding mystery XP: $e');
    }
  }

  /// Get success message based on performance
  String _getSuccessMessage(MysteryGameSession session) {
    if (session.cluesRevealed == 1) {
      return '🏆 LEGENDARY! You guessed it with just ONE clue!';
    } else if (session.cluesRevealed <= 2) {
      return '🌟 AMAZING! Brilliant detective work!';
    } else if (session.cluesRevealed <= 4) {
      return '🎯 GREAT JOB! You figured it out!';
    } else if (session.cluesRevealed <= 6) {
      return '✅ CORRECT! Well done!';
    } else {
      return '✅ You got it! Better luck with fewer clues next time!';
    }
  }

  /// Get hint based on wrong guess
  String _getHint(MysteryGameSession session, String guess) {
    final mystery = session.mystery;

    // Check continent
    if (guess.toLowerCase().contains(mystery.continent.toLowerCase())) {
      return '🌍 Correct continent! Try to be more specific.';
    }

    // Check country
    if (guess.toLowerCase().contains(mystery.country.toLowerCase())) {
      return '🎯 Right country! Now name the specific location.';
    }

    // Check category
    if (mystery.category == 'landmark' &&
        guess.toLowerCase().contains('tower')) {
      return '🗼 You\'re thinking of the right type of structure!';
    }

    // Generic hints
    if (session.cluesRevealed < 4) {
      return '💡 Reveal more clues for better hints!';
    } else if (session.cluesRevealed < 6) {
      return '🔍 You\'re getting closer! Pay attention to the details in the clues.';
    } else {
      return '📍 It\'s in ${mystery.country}. Think famous locations!';
    }
  }

  /// Update user statistics
  Future<void> _updateUserStats(
      String userId, MysteryGameSession session) async {
    try {
      var stats = _userStats[userId] ?? MysteryUserStats(userId: userId);

      if (session.isCorrect) {
        stats.totalSolved++;
        stats.currentStreak++;
        stats.bestStreak = max(stats.bestStreak, stats.currentStreak);
        stats.totalXPEarned += session.xpEarned;

        // Update difficulty stats
        switch (session.difficulty) {
          case MysteryDifficulty.easy:
            stats.easySolved++;
            break;
          case MysteryDifficulty.medium:
            stats.mediumSolved++;
            break;
          case MysteryDifficulty.hard:
            stats.hardSolved++;
            break;
          case MysteryDifficulty.expert:
            stats.expertSolved++;
            break;
        }

        // Update best clues used
        if (stats.bestCluesUsed == 0 ||
            session.cluesRevealed < stats.bestCluesUsed) {
          stats.bestCluesUsed = session.cluesRevealed;
        }
      } else {
        stats.totalAttempted++;
        stats.currentStreak = 0; // Reset streak on failure
      }

      stats.lastPlayed = DateTime.now();

      // Save to cache and Firestore
      _userStats[userId] = stats;
      await _saveMysteryStats(stats);

      Logger.info('📊 Updated mystery stats for user $userId');
    } catch (e) {
      Logger.error('❌ Error updating user stats: $e');
    }
  }

  /// Load user statistics
  Future<void> _loadUserStats(String userId) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('game_stats')
          .doc('mystery_location')
          .get();

      if (doc.exists) {
        final data = doc.data()!;
        _userStats[userId] = MysteryUserStats(
          userId: userId,
          totalSolved: data['totalSolved'] ?? 0,
          totalAttempted: data['totalAttempted'] ?? 0,
          currentStreak: data['currentStreak'] ?? 0,
          bestStreak: data['bestStreak'] ?? 0,
          totalXPEarned: data['totalXPEarned'] ?? 0,
          easySolved: data['easySolved'] ?? 0,
          mediumSolved: data['mediumSolved'] ?? 0,
          hardSolved: data['hardSolved'] ?? 0,
          expertSolved: data['expertSolved'] ?? 0,
          bestCluesUsed: data['bestCluesUsed'] ?? 0,
          lastPlayed: (data['lastPlayed'] as Timestamp?)?.toDate(),
        );
      } else {
        _userStats[userId] = MysteryUserStats(userId: userId);
      }
    } catch (e) {
      Logger.error('❌ Error loading mystery stats: $e');
      _userStats[userId] = MysteryUserStats(userId: userId);
    }
  }

  /// Save mystery statistics
  Future<void> _saveMysteryStats(MysteryUserStats stats) async {
    try {
      await _firestore
          .collection('users')
          .doc(stats.userId)
          .collection('game_stats')
          .doc('mystery_location')
          .set({
        'totalSolved': stats.totalSolved,
        'totalAttempted': stats.totalAttempted,
        'currentStreak': stats.currentStreak,
        'bestStreak': stats.bestStreak,
        'totalXPEarned': stats.totalXPEarned,
        'easySolved': stats.easySolved,
        'mediumSolved': stats.mediumSolved,
        'hardSolved': stats.hardSolved,
        'expertSolved': stats.expertSolved,
        'bestCluesUsed': stats.bestCluesUsed,
        'lastPlayed': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      Logger.error('❌ Error saving mystery stats: $e');
    }
  }

  /// Get current mystery session
  MysteryGameSession? getCurrentMystery(String userId) {
    return _activeMysteries[userId];
  }

  /// Get user statistics
  Future<MysteryUserStats> getUserStats(String userId) async {
    if (!_userStats.containsKey(userId)) {
      await _loadUserStats(userId);
    }
    return _userStats[userId]!;
  }

  /// Get max guesses for difficulty
  int _getMaxGuesses(MysteryDifficulty difficulty) {
    return {
      MysteryDifficulty.easy: 5,
      MysteryDifficulty.medium: 4,
      MysteryDifficulty.hard: 3,
      MysteryDifficulty.expert: 2,
    }[difficulty]!;
  }

  /// Get leaderboard
  Future<List<MysteryLeaderboardEntry>> getLeaderboard({
    String period = 'allTime', // allTime, monthly, weekly
    int limit = 10,
  }) async {
    try {
      Query query = _firestore
          .collectionGroup('game_stats')
          .where('__name__', isEqualTo: 'mystery_location')
          .orderBy('totalXPEarned', descending: true)
          .limit(limit);

      if (period == 'monthly') {
        final monthAgo = DateTime.now().subtract(const Duration(days: 30));
        query = query.where('lastPlayed',
            isGreaterThan: Timestamp.fromDate(monthAgo));
      } else if (period == 'weekly') {
        final weekAgo = DateTime.now().subtract(const Duration(days: 7));
        query = query.where('lastPlayed',
            isGreaterThan: Timestamp.fromDate(weekAgo));
      }

      final snapshot = await query.get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return MysteryLeaderboardEntry(
          userId: doc.reference.parent.parent!.id,
          rank: 0, // Will be set after sorting
          totalXP: data['totalXPEarned'] ?? 0,
          totalSolved: data['totalSolved'] ?? 0,
          bestStreak: data['bestStreak'] ?? 0,
          expertSolved: data['expertSolved'] ?? 0,
        );
      }).toList();
    } catch (e) {
      Logger.error('❌ Error fetching leaderboard: $e');
      return [];
    }
  }

  /// Helper: Parse JSON safely
  Map<String, dynamic> parseJson(String text) {
    try {
      // Try direct parse
      return Map<String, dynamic>.from(
        (const JsonDecoder().convert(text)) as Map,
      );
    } catch (e) {
      // Fallback: extract JSON from response
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(text);
      if (jsonMatch != null) {
        return Map<String, dynamic>.from(
          (const JsonDecoder().convert(jsonMatch.group(0)!)) as Map,
        );
      }
      throw Exception('Failed to parse JSON: $e');
    }
  }
}

// ==================== DATA MODELS ====================

/// Time Travel Context
class TimeTravelContext {
  final String location;
  final String timeQuery;
  final String eraName;
  final String exactDateRange;
  final String immersiveDescription;
  final List<String> whatYouSee;
  final List<HistoricalPerson> whoLivedHere;
  final List<HistoricalEvent> majorEvents;
  final DailyLife dailyLife;
  final BeforeAfter beforeAfter;
  final List<String> timeTravelTips;
  final List<String> compareToToday;
  final List<OtherEra> otherEras;
  final List<TimeTravelQuiz> quiz;

  TimeTravelContext({
    required this.location,
    required this.timeQuery,
    required this.eraName,
    required this.exactDateRange,
    required this.immersiveDescription,
    required this.whatYouSee,
    required this.whoLivedHere,
    required this.majorEvents,
    required this.dailyLife,
    required this.beforeAfter,
    required this.timeTravelTips,
    required this.compareToToday,
    required this.otherEras,
    required this.quiz,
  });
}

class HistoricalPerson {
  final String name;
  final String role;
  final String significance;

  HistoricalPerson({
    required this.name,
    required this.role,
    required this.significance,
  });
}

class HistoricalEvent {
  final String event;
  final String date;
  final String impact;

  HistoricalEvent({
    required this.event,
    required this.date,
    required this.impact,
  });
}

class DailyLife {
  final String socialClasses;
  final String typicalDay;
  final String foodDrink;
  final String entertainment;
  final String dangers;

  DailyLife({
    required this.socialClasses,
    required this.typicalDay,
    required this.foodDrink,
    required this.entertainment,
    required this.dangers,
  });
}

class BeforeAfter {
  final String whatChanged;
  final String whatStayedSame;
  final String legacy;

  BeforeAfter({
    required this.whatChanged,
    required this.whatStayedSame,
    required this.legacy,
  });
}

class OtherEra {
  final String era;
  final String year;
  final String whyVisit;

  OtherEra({
    required this.era,
    required this.year,
    required this.whyVisit,
  });
}

class TimeTravelQuiz {
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  TimeTravelQuiz({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });
}

/// Mystery Location
class MysteryLocation {
  final String location;
  final List<String> clues;
  final List<String> answerVariations;
  final String category;
  final String continent;
  final String country;
  final List<String> funFacts;
  final String educationalValue;
  final int difficultyRating;

  MysteryLocation({
    required this.location,
    required this.clues,
    required this.answerVariations,
    required this.category,
    required this.continent,
    required this.country,
    required this.funFacts,
    required this.educationalValue,
    required this.difficultyRating,
  });
}

/// Mystery Game Session
class MysteryGameSession {
  final String userId;
  final MysteryLocation mystery;
  final DateTime startTime;
  final MysteryDifficulty difficulty;
  final String? category;

  int cluesRevealed;
  int guessesRemaining;
  List<String> guesses;
  List<DateTime> cluesRevealedAt;
  bool isComplete;
  bool isCorrect;
  DateTime? completedAt;
  int xpEarned;

  MysteryGameSession({
    required this.userId,
    required this.mystery,
    required this.startTime,
    required this.difficulty,
    this.category,
    this.cluesRevealed = 0,
    this.guessesRemaining = 3,
    this.guesses = const [],
    this.cluesRevealedAt = const [],
    this.isComplete = false,
    this.isCorrect = false,
    this.completedAt,
    this.xpEarned = 0,
  }) {
    guesses = [];
    cluesRevealedAt = [];
  }
}

/// Mystery Guess Result
class MysteryGuessResult {
  final bool isCorrect;
  final bool isGameOver;
  final String? correctAnswer;
  final int? xpEarned;
  final int? cluesUsed;
  final Duration? timeSpent;
  final int? streak;
  final int? guessesRemaining;
  final String? hint;
  final String message;
  final List<String>? funFacts;

  MysteryGuessResult({
    required this.isCorrect,
    required this.isGameOver,
    this.correctAnswer,
    this.xpEarned,
    this.cluesUsed,
    this.timeSpent,
    this.streak,
    this.guessesRemaining,
    this.hint,
    required this.message,
    this.funFacts,
  });
}

/// Mystery Difficulty
enum MysteryDifficulty {
  easy,
  medium,
  hard,
  expert,
}

/// Mystery User Statistics
class MysteryUserStats {
  final String userId;
  int totalSolved;
  int totalAttempted;
  int currentStreak;
  int bestStreak;
  int totalXPEarned;
  int easySolved;
  int mediumSolved;
  int hardSolved;
  int expertSolved;
  int bestCluesUsed;
  DateTime? lastPlayed;

  MysteryUserStats({
    required this.userId,
    this.totalSolved = 0,
    this.totalAttempted = 0,
    this.currentStreak = 0,
    this.bestStreak = 0,
    this.totalXPEarned = 0,
    this.easySolved = 0,
    this.mediumSolved = 0,
    this.hardSolved = 0,
    this.expertSolved = 0,
    this.bestCluesUsed = 0,
    this.lastPlayed,
  });

  double get successRate =>
      totalAttempted > 0 ? (totalSolved / totalAttempted) * 100 : 0;

  int get totalDifficultySolved =>
      easySolved + mediumSolved + hardSolved + expertSolved;
}

/// Mystery Leaderboard Entry
class MysteryLeaderboardEntry {
  final String userId;
  int rank;
  final int totalXP;
  final int totalSolved;
  final int bestStreak;
  final int expertSolved;

  MysteryLeaderboardEntry({
    required this.userId,
    this.rank = 0,
    required this.totalXP,
    required this.totalSolved,
    required this.bestStreak,
    required this.expertSolved,
  });
}
