# 🚀 RAPID IMPLEMENTATION GUIDE - FLAIRE Advanced Features

## Quick Reference for Implementing Remaining Features

### 📁 FILE STRUCTURE TO CREATE

```
lib/
├── models/
│   ├── flashcards/
│   │   ├── base_flashcard.dart
│   │   ├── basic_flashcard.dart
│   │   ├── cloze_flashcard.dart
│   │   ├── multiple_choice_flashcard.dart
│   │   └── spaced_repetition.dart (SM-2+ algorithm)
│   ├── analytics/
│   │   ├── study_metrics.dart
│   │   ├── performance_metrics.dart
│   │   └── ai_insight.dart
│   └── gamification/
│       ├── achievement.dart
│       ├── level_system.dart
│       └── leaderboard_entry.dart
│
├── providers/
│   ├── flashcard_provider.dart
│   ├── analytics_provider_advanced.dart
│   └── gamification_provider.dart
│
├── services/
│   ├── ai/
│   │   ├── flashcard_generator_service.dart
│   │   └── insight_generator_service.dart
│   ├── analytics/
│   │   └── data_collector_service.dart
│   └── gamification/
│       └── leaderboard_service.dart
│
├── screens/
│   ├── flashcards/
│   │   ├── flashcard_deck_screen.dart
│   │   ├── study_session_screen.dart
│   │   └── flashcard_creator_screen.dart
│   ├── analytics/
│   │   └── analytics_dashboard_screen.dart
│   └── gamification/
│       └── leaderboard_screen.dart
│
└── widgets/
    ├── flashcards/
    │   ├── flashcard_flip_widget.dart
    │   ├── rating_buttons.dart
    │   └── progress_indicator.dart
    ├── analytics/
    │   ├── metric_card.dart
    │   ├── trend_chart.dart
    │   └── insight_card.dart
    └── gamification/
        ├── achievement_card.dart
        ├── level_badge.dart
        └── leaderboard_tile.dart
```

---

## 🎯 PRIORITY 1: BASIC FLASHCARD SYSTEM (4-6 hours)

### Step 1: Create Spaced Repetition Model (30 min)

```dart
// lib/models/flashcards/spaced_repetition.dart

class SpacedRepetitionData {
  double easeFactor; // 1.3 - 2.5
  int repetitions;
  int intervalDays;
  DateTime nextReview;
  DateTime lastReview;
  int totalReviews;
  int correctStreak;

  SpacedRepetitionData({
    this.easeFactor = 2.5,
    this.repetitions = 0,
    this.intervalDays = 0,
    DateTime? nextReview,
    DateTime? lastReview,
    this.totalReviews = 0,
    this.correctStreak = 0,
  }) : nextReview = nextReview ?? DateTime.now(),
       lastReview = lastReview ?? DateTime.now();

  // SM-2+ Algorithm
  void updateOnReview(int quality) {
    // quality: 0-5
    // 0: Total blackout
    // 1: Incorrect, but recognized
    // 2: Incorrect, but familiar
    // 3: Correct with hesitation
    // 4: Correct easily
    // 5: Perfect recall

    if (quality >= 3) {
      if (repetitions == 0) {
        intervalDays = 1;
      } else if (repetitions == 1) {
        intervalDays = 6;
      } else {
        intervalDays = (intervalDays * easeFactor).round();
      }
      repetitions++;
      correctStreak++;
    } else {
      repetitions = 0;
      intervalDays = 1;
      correctStreak = 0;
    }

    easeFactor = easeFactor + (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02));
    if (easeFactor < 1.3) easeFactor = 1.3;
    if (easeFactor > 2.5) easeFactor = 2.5;

    lastReview = DateTime.now();
    nextReview = lastReview.add(Duration(days: intervalDays));
    totalReviews++;
  }

  bool isDue() {
    return DateTime.now().isAfter(nextReview);
  }

  Map<String, dynamic> toMap() {
    return {
      'easeFactor': easeFactor,
      'repetitions': repetitions,
      'intervalDays': intervalDays,
      'nextReview': nextReview.toIso8601String(),
      'lastReview': lastReview.toIso8601String(),
      'totalReviews': totalReviews,
      'correctStreak': correctStreak,
    };
  }

  factory SpacedRepetitionData.fromMap(Map<String, dynamic> map) {
    return SpacedRepetitionData(
      easeFactor: map['easeFactor'] ?? 2.5,
      repetitions: map['repetitions'] ?? 0,
      intervalDays: map['intervalDays'] ?? 0,
      nextReview: DateTime.parse(map['nextReview']),
      lastReview: DateTime.parse(map['lastReview']),
      totalReviews: map['totalReviews'] ?? 0,
      correctStreak: map['correctStreak'] ?? 0,
    );
  }
}
```

### Step 2: Create Basic Flashcard Model (30 min)

```dart
// lib/models/flashcards/basic_flashcard.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'spaced_repetition.dart';

enum FlashcardType {
  basic,
  cloze,
  imageOcclusion,
  audio,
  multipleChoice,
  matching,
  sequencing,
  typing,
  drawing,
  code,
}

class BasicFlashcard {
  final String id;
  final String userId;
  final FlashcardType type;
  final String front;
  final String back;
  final String? frontImage;
  final String? backImage;
  final List<String> tags;
  final String subject;
  final DateTime createdAt;
  final DateTime updatedAt;
  SpacedRepetitionData spacedRepData;

  BasicFlashcard({
    required this.id,
    required this.userId,
    this.type = FlashcardType.basic,
    required this.front,
    required this.back,
    this.frontImage,
    this.backImage,
    this.tags = const [],
    this.subject = 'General',
    DateTime? createdAt,
    DateTime? updatedAt,
    SpacedRepetitionData? spacedRepData,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now(),
       spacedRepData = spacedRepData ?? SpacedRepetitionData();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'type': type.toString(),
      'front': front,
      'back': back,
      'frontImage': frontImage,
      'backImage': backImage,
      'tags': tags,
      'subject': subject,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'spacedRepData': spacedRepData.toMap(),
    };
  }

  factory BasicFlashcard.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BasicFlashcard(
      id: doc.id,
      userId: data['userId'] ?? '',
      type: FlashcardType.values.firstWhere(
        (t) => t.toString() == data['type'],
        orElse: () => FlashcardType.basic,
      ),
      front: data['front'] ?? '',
      back: data['back'] ?? '',
      frontImage: data['frontImage'],
      backImage: data['backImage'],
      tags: List<String>.from(data['tags'] ?? []),
      subject: data['subject'] ?? 'General',
      createdAt: DateTime.parse(data['createdAt']),
      updatedAt: DateTime.parse(data['updatedAt']),
      spacedRepData: SpacedRepetitionData.fromMap(data['spacedRepData'] ?? {}),
    );
  }

  Future<void> saveToFirestore() async {
    await FirebaseFirestore.instance
        .collection('flashcards')
        .doc(id)
        .set(toMap());
  }

  Future<void> updateSpacedRep(int quality) async {
    spacedRepData.updateOnReview(quality);
    await FirebaseFirestore.instance
        .collection('flashcards')
        .doc(id)
        .update({'spacedRepData': spacedRepData.toMap()});
  }
}
```

### Step 3: Create Flashcard Provider (45 min)

```dart
// lib/providers/flashcard_provider.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/flashcards/basic_flashcard.dart';

class FlashcardProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<BasicFlashcard> _allCards = [];
  List<BasicFlashcard> _dueCards = [];
  BasicFlashcard? _currentCard;
  
  List<BasicFlashcard> get allCards => _allCards;
  List<BasicFlashcard> get dueCards => _dueCards;
  BasicFlashcard? get currentCard => _currentCard;
  
  int _currentIndex = 0;
  int _cardsReviewedToday = 0;
  int _correctToday = 0;
  
  int get currentIndex => _currentIndex;
  int get cardsReviewedToday => _cardsReviewedToday;
  int get correctToday => _correctToday;
  double get accuracyToday => _cardsReviewedToday > 0 
      ? _correctToday / _cardsReviewedToday 
      : 0.0;

  Future<void> loadUserCards(String userId) async {
    final snapshot = await _firestore
        .collection('flashcards')
        .where('userId', isEqualTo: userId)
        .get();
    
    _allCards = snapshot.docs
        .map((doc) => BasicFlashcard.fromFirestore(doc))
        .toList();
    
    _dueCards = _allCards.where((card) => card.spacedRepData.isDue()).toList();
    
    if (_dueCards.isNotEmpty) {
      _currentCard = _dueCards[0];
      _currentIndex = 0;
    }
    
    notifyListeners();
  }

  Future<void> createCard({
    required String userId,
    required String front,
    required String back,
    List<String> tags = const [],
    String subject = 'General',
  }) async {
    final card = BasicFlashcard(
      id: _firestore.collection('flashcards').doc().id,
      userId: userId,
      front: front,
      back: back,
      tags: tags,
      subject: subject,
    );
    
    await card.saveToFirestore();
    _allCards.add(card);
    _dueCards.add(card);
    notifyListeners();
  }

  Future<void> reviewCard(int quality) async {
    if (_currentCard == null) return;
    
    await _currentCard!.updateSpacedRep(quality);
    _cardsReviewedToday++;
    if (quality >= 3) _correctToday++;
    
    _currentIndex++;
    if (_currentIndex < _dueCards.length) {
      _currentCard = _dueCards[_currentIndex];
    } else {
      _currentCard = null; // Session complete
    }
    
    notifyListeners();
  }

  void resetSession() {
    _currentIndex = 0;
    _cardsReviewedToday = 0;
    _correctToday = 0;
    if (_dueCards.isNotEmpty) {
      _currentCard = _dueCards[0];
    }
    notifyListeners();
  }
}
```

### Step 4: Create Study Session Screen (2-3 hours)

```dart
// lib/screens/flashcards/study_session_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:ui';
import 'dart:math' as math;
import '../../providers/flashcard_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../services/sounds/sound_manager.dart';

class StudySessionScreen extends StatefulWidget {
  const StudySessionScreen({super.key});

  @override
  State<StudySessionScreen> createState() => _StudySessionScreenState();
}

class _StudySessionScreenState extends State<StudySessionScreen> 
    with SingleTickerProviderStateMixin {
  bool _showBack = false;
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _flipAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  void _flipCard() {
    if (_showBack) {
      _flipController.reverse();
    } else {
      _flipController.forward();
    }
    setState(() {
      _showBack = !_showBack;
    });
  }

  Future<void> _rateCard(int quality) async {
    final provider = context.read<FlashcardProvider>();
    final soundManager = context.read<SoundManager>();
    
    await provider.reviewCard(quality);
    
    if (quality >= 3) {
      await soundManager.playSound(SoundEvent.flashcardCorrect);
    } else {
      await soundManager.playSound(SoundEvent.flashcardWrong);
    }
    
    // Reset for next card
    _flipController.reset();
    setState(() {
      _showBack = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<GradientThemeProvider>();
    final provider = context.watch<FlashcardProvider>();
    final card = provider.currentCard;

    if (card == null) {
      return _buildSessionComplete(theme);
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Study Session',
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Center(
              child: Text(
                '${provider.currentIndex + 1}/${provider.dueCards.length}',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              theme.currentGradient.colors.first.withOpacity(0.3),
              theme.currentGradient.colors.last.withOpacity(0.1),
              Colors.black,
            ],
          ),
        ),
        child: Column(
          children: [
            // Progress bar
            LinearProgressIndicator(
              value: (provider.currentIndex + 1) / provider.dueCards.length,
              backgroundColor: Colors.white.withOpacity(0.2),
              valueColor: AlwaysStoppedAnimation(
                theme.currentGradient.colors.first,
              ),
            ),
            
            SizedBox(height: 20),
            
            // Card
            Expanded(
              child: GestureDetector(
                onTap: _flipCard,
                child: AnimatedBuilder(
                  animation: _flipAnimation,
                  builder: (context, child) {
                    final angle = _flipAnimation.value * math.pi;
                    final transform = Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(angle);
                    
                    return Transform(
                      transform: transform,
                      alignment: Alignment.center,
                      child: angle < math.pi / 2
                          ? _buildCardFront(card.front, theme)
                          : Transform(
                              transform: Matrix4.identity()..rotateY(math.pi),
                              alignment: Alignment.center,
                              child: _buildCardBack(card.back, theme),
                            ),
                    );
                  },
                ),
              ),
            ),
            
            SizedBox(height: 20),
            
            // Rating buttons (show when back is visible)
            if (_showBack)
              _buildRatingButtons(theme),
            
            // Flip hint
            if (!_showBack)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Tap to reveal answer',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 14,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardFront(String text, GradientThemeProvider theme) {
    return _buildCard(text, theme, Icons.visibility);
  }

  Widget _buildCardBack(String text, GradientThemeProvider theme) {
    return _buildCard(text, theme, Icons.check_circle_outline);
  }

  Widget _buildCard(String text, GradientThemeProvider theme, IconData icon) {
    return Container(
      margin: EdgeInsets.all(20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: EdgeInsets.all(32),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.white.withOpacity(0.2),
                  Colors.white.withOpacity(0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withOpacity(0.3)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white.withOpacity(0.5), size: 32),
                SizedBox(height: 24),
                Text(
                  text,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRatingButtons(GradientThemeProvider theme) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildRatingButton('Again', Colors.red, 0),
          _buildRatingButton('Hard', Colors.orange, 2),
          _buildRatingButton('Good', Colors.blue, 3),
          _buildRatingButton('Easy', Colors.green, 5),
        ],
      ),
    );
  }

  Widget _buildRatingButton(String label, Color color, int quality) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: ElevatedButton(
          onPressed: () => _rateCard(quality),
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            padding: EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSessionComplete(GradientThemeProvider theme) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              theme.currentGradient.colors.first.withOpacity(0.3),
              Colors.black,
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.celebration, color: Colors.white, size: 100),
              SizedBox(height: 32),
              Text(
                'Session Complete!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 16),
              Consumer<FlashcardProvider>(
                builder: (context, provider, _) => Column(
                  children: [
                    Text(
                      'Cards reviewed: ${provider.cardsReviewedToday}',
                      style: TextStyle(color: Colors.white70, fontSize: 18),
                    ),
                    Text(
                      'Accuracy: ${(provider.accuracyToday * 100).toStringAsFixed(1)}%',
                      style: TextStyle(color: Colors.white70, fontSize: 18),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.currentGradient.colors.first,
                  padding: EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                ),
                child: Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

---

## 🎯 PRIORITY 2: ANALYTICS FOUNDATION (2-3 hours)

### Analytics Models (Condensed)

```dart
// lib/models/analytics/study_metrics.dart

class StudyMetrics {
  final int totalMinutesStudied;
  final int currentStreak;
  final int longestStreak;
  final double averageFocusScore;
  final Map<String, int> timeBySubject;
  final DateTime lastStudySession;
  
  // ... toMap/fromMap methods
}

// lib/models/analytics/performance_metrics.dart

class PerformanceMetrics {
  final Map<String, double> subjectMastery; // subject -> 0.0-1.0
  final double overallMastery;
  final int totalFlashcardsReviewed;
  final double flashcardAccuracy;
  final List<int> weeklyScores;
  
  // ... toMap/fromMap methods
}

// lib/models/analytics/ai_insight.dart

class AIInsight {
  final String id;
  final String title;
  final String description;
  final String category; // 'study', 'performance', 'health', 'prediction'
  final int priority; // 1-5
  final DateTime createdAt;
  
  // ... toMap/fromMap methods
}
```

### Data Collector Service (Condensed)

```dart
// lib/services/analytics/data_collector_service.dart

class DataCollectorService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  Future<void> trackStudySession({
    required String userId,
    required int durationMinutes,
    required String subject,
    required double focusScore,
  }) async {
    await _firestore
        .collection('analytics')
        .doc(userId)
        .collection('study_sessions')
        .add({
          'duration': durationMinutes,
          'subject': subject,
          'focusScore': focusScore,
          'timestamp': FieldValue.serverTimestamp(),
        });
    
    // Update aggregated metrics
    await _updateStudyMetrics(userId, durationMinutes, subject);
  }
  
  Future<void> trackFlashcardReview({
    required String userId,
    required String cardId,
    required int quality,
    required int timeSpentSeconds,
  }) async {
    // Track individual review
    await _firestore
        .collection('analytics')
        .doc(userId)
        .collection('flashcard_reviews')
        .add({
          'cardId': cardId,
          'quality': quality,
          'timeSpent': timeSpentSeconds,
          'timestamp': FieldValue.serverTimestamp(),
        });
    
    // Update performance metrics
    await _updatePerformanceMetrics(userId, quality >= 3);
  }
  
  // ... more tracking methods
}
```

---

## 🎯 PRIORITY 3: GAMIFICATION FOUNDATION (2-3 hours)

### Achievement System (Condensed)

```dart
// lib/models/gamification/achievement.dart

enum AchievementTier { bronze, silver, gold, platinum, diamond }

class Achievement {
  final String id;
  final String name;
  final String description;
  final AchievementTier tier;
  final String iconName;
  final int xpReward;
  final bool isUnlocked;
  final DateTime? unlockedAt;
  
  static List<Achievement> getAllAchievements() {
    return [
      Achievement(id: 'first_message', name: 'First Message', ...),
      Achievement(id: '7_day_streak', name: '7 Day Streak', ...),
      // ... 100+ achievements
    ];
  }
}

// lib/models/gamification/level_system.dart

class LevelSystem {
  final int currentLevel;
  final int currentXP;
  final int xpForNextLevel;
  
  int get xpToNextLevel => xpForNextLevel - currentXP;
  double get progressToNextLevel => currentXP / xpForNextLevel;
  
  static int getXPForLevel(int level) {
    if (level <= 10) return level * 100;
    if (level <= 25) return 1000 + (level - 10) * 200;
    if (level <= 50) return 4000 + (level - 25) * 500;
    return 16500 + (level - 50) * 1000;
  }
  
  LevelSystem addXP(int xp) {
    int newXP = currentXP + xp;
    int newLevel = currentLevel;
    
    while (newXP >= getXPForLevel(newLevel + 1)) {
      newXP -= getXPForLevel(newLevel + 1);
      newLevel++;
    }
    
    return LevelSystem(
      currentLevel: newLevel,
      currentXP: newXP,
      xpForNextLevel: getXPForLevel(newLevel + 1),
    );
  }
}
```

---

## 📋 INTEGRATION STEPS

### 1. Add Flashcard Provider to app.dart

```dart
import 'providers/flashcard_provider.dart';

// In MultiProvider:
ChangeNotifierProvider(create: (_) => FlashcardProvider()),
```

### 2. Add Analytics Service to main.dart

```dart
import 'services/analytics/data_collector_service.dart';

final dataCollector = DataCollectorService();
await dataCollector.initialize();
```

### 3. Create Navigation Routes

```dart
// In app_router.dart
'/study-session': (context) => StudySessionScreen(),
'/analytics': (context) => AnalyticsDashboardScreen(),
'/leaderboard': (context) => LeaderboardScreen(),
```

---

## 🧪 TESTING CHECKLIST

- [ ] Create flashcard and verify Firestore save
- [ ] Review card and verify SM-2 algorithm updates interval
- [ ] Complete study session and verify accuracy calculation
- [ ] Track study session and verify analytics data
- [ ] Earn XP and verify level progression
- [ ] Unlock achievement and verify notification

---

## ⏱️ TIME ESTIMATES

| Task | Estimated Time |
|------|----------------|
| Flashcard Models | 1 hour |
| Flashcard Provider | 45 min |
| Study Session Screen | 2-3 hours |
| Analytics Models | 1 hour |
| Data Collector | 1 hour |
| Analytics Dashboard | 2-3 hours |
| Gamification Models | 1 hour |
| Achievement Unlock UI | 2 hours |
| Leaderboard | 2 hours |
| **TOTAL** | **13-16 hours** |

---

**Complete this guide to have fully functional:**
- ✅ Flashcard system with spaced repetition
- ✅ Analytics tracking
- ✅ Gamification with XP and achievements

**Ready for production deploymentVISUAL_OVERVIEW.md* 🚀
