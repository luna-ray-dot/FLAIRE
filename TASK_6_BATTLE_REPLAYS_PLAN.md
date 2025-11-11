# 🎬 TASK 6: BATTLE REPLAYS FEATURE - IMPLEMENTATION PLAN

**Date**: November 7, 2025  
**Status**: 🚧 IN PROGRESS  
**Estimated Scope**: 1,500-2,000 lines  
**Estimated Time**: 6-8 hours  

---

## 🎯 Overview

Implement a comprehensive battle replay system that allows users to review past battles question-by-question, analyze their performance, and learn from their mistakes.

---

## 📋 Implementation Phases

### ✅ Phase 1: Data Model & Service (2-3 hours)
**Goal**: Create replay data structure and Firebase integration

**Files to Create**:
1. `lib/models/battle_replay.dart` (~200 lines)
   - BattleReplay model
   - ReplayQuestion model
   - ReplayAnswer model
   - Performance annotations

2. `lib/services/battle_replay_service.dart` (~300 lines)
   - Fetch replay data from Firestore
   - Format questions and answers
   - Calculate performance metrics
   - Generate insights

**Data Structure**:
```dart
class BattleReplay {
  final String battleId;
  final String userId;
  final String opponentId;
  final String opponentName;
  final DateTime completedAt;
  final String subject;
  final String difficulty;
  final int myFinalScore;
  final int opponentFinalScore;
  final BattleResult result;
  final List<ReplayQuestion> questions;
  final ReplayStatistics statistics;
}

class ReplayQuestion {
  final int questionNumber;
  final String questionText;
  final List<String> options;
  final String correctAnswer;
  final String? myAnswer;
  final String? opponentAnswer;
  final bool myCorrect;
  final bool opponentCorrect;
  final int myResponseTime; // milliseconds
  final int opponentResponseTime;
  final String explanation;
  final String hint;
}

class ReplayStatistics {
  final int totalQuestions;
  final int myCorrect;
  final int opponentCorrect;
  final double myAccuracy;
  final double opponentAccuracy;
  final int myAverageTime;
  final int opponentAverageTime;
  final int questionsWhereIWasFaster;
  final int questionsWhereOpponentWasFaster;
  final List<int> myScoreProgression; // Score after each question
  final List<int> opponentScoreProgression;
}
```

### 🚧 Phase 2: Replay UI (3-4 hours)
**Goal**: Build interactive replay screen with timeline scrubbing

**Files to Create**:
1. `lib/screens/battle_replay_screen.dart` (~600 lines)
   - Main replay screen
   - Question navigation
   - Score tracking
   - Performance display

2. `lib/widgets/replay_timeline.dart` (~200 lines)
   - Timeline scrubber widget
   - Progress indicators
   - Question markers (correct/incorrect)

3. `lib/widgets/replay_question_card.dart` (~200 lines)
   - Question display
   - Answer highlights
   - Explanation panel
   - Performance comparison

**UI Components**:
- **Header**: Battle info, final scores, replay controls
- **Timeline**: Horizontal scrubber with question markers
- **Question Card**: Current question with both players' answers
- **Performance Panel**: Stats for current question
- **Navigation**: Previous/Next buttons, jump to question
- **Share Button**: Share replay link

### ⏳ Phase 3: Integration & Polish (1 hour)
**Goal**: Connect replays to existing screens

**Files to Modify**:
1. `lib/screens/battle_statistics_screen.dart`
   - Add "Watch Replay" button to history items
   
2. `lib/screens/battle/battle_results_screen.dart`
   - Add "Watch Replay" option after battle

3. `lib/screens/profile/profile_screen.dart`
   - Add "Recent Replays" section

**Integration Points**:
```dart
// From history item
ElevatedButton.icon(
  onPressed: () => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => BattleReplayScreen(battleId: battle.battleId),
    ),
  ),
  icon: const Icon(Icons.play_arrow),
  label: const Text('Watch Replay'),
)
```

---

## 🎨 UI Design Specifications

### Color Coding
- **My Correct Answer**: Green (#4CAF50)
- **My Incorrect Answer**: Red (#F44336)
- **Opponent Correct Answer**: Blue (#2196F3)
- **Opponent Incorrect Answer**: Orange (#FF9800)
- **Unanswered**: Grey (#9E9E9E)

### Timeline Design
```
┌─────────────────────────────────────────────────────────┐
│  Q1   Q2   Q3   Q4   Q5   Q6   Q7   Q8   Q9   Q10      │
│  ✓    ✓    ✗    ✓    ✓    ✗    ✓    ✓    ✓    ✗       │
│  ●────●────●────●────●────●────●────●────●────●        │
│           ↑ Currently viewing Q3                        │
└─────────────────────────────────────────────────────────┘
```

### Question Card Layout
```
┌──────────────────────────────────────────────────────┐
│ Question 3 of 10                        [Prev] [Next] │
├──────────────────────────────────────────────────────┤
│                                                        │
│  What is the capital of France?                       │
│                                                        │
│  ○ London          ✓ Your answer (Correct!)           │
│  ● Paris           ✓ Correct answer                   │
│  ○ Berlin          ✗ Opponent's answer (Incorrect)    │
│  ○ Madrid                                              │
│                                                        │
├──────────────────────────────────────────────────────┤
│ Performance:                                           │
│ • You: 2.4s (Faster! ⚡)                              │
│ • Opponent: 3.1s                                       │
│ • Score: You +10, Opponent +0                          │
├──────────────────────────────────────────────────────┤
│ 💡 Explanation:                                        │
│ Paris is the capital and largest city of France.      │
└──────────────────────────────────────────────────────┘
```

---

## 📊 Features Checklist

### Core Features
- [ ] Fetch replay data from Firestore
- [ ] Display questions sequentially
- [ ] Show both players' answers
- [ ] Highlight correct/incorrect answers
- [ ] Display response times
- [ ] Show score progression
- [ ] Timeline navigation
- [ ] Previous/Next buttons
- [ ] Jump to specific question

### Advanced Features
- [ ] Performance annotations ("Faster!", "Correct!", etc.)
- [ ] Score graph (line chart showing progression)
- [ ] Insights panel ("You were faster on 7/10 questions")
- [ ] Filter by correct/incorrect
- [ ] Speed comparison metrics
- [ ] Share replay functionality
- [ ] Export replay summary

### Polish
- [ ] Smooth animations
- [ ] Loading states
- [ ] Error handling
- [ ] Empty states
- [ ] Glass morphism design
- [ ] Responsive layout
- [ ] Accessibility support

---

## 🔥 Key Technical Considerations

### 1. Data Storage
**Current**: Battles stored in Firestore with results
**Needed**: Ensure all question/answer data is preserved

```dart
// Verify battle document has:
- questions: List<BattleQuestion>
- results.participants[].answers: List<Answer>
- results.participants[].responseTimes: List<int>
```

### 2. Performance
- Use pagination for battles with many questions
- Cache replay data locally
- Lazy load explanations/hints
- Optimize timeline rendering

### 3. Firestore Query
```dart
final battleDoc = await _firestore
    .collection('battles')
    .doc(battleId)
    .get();

// Ensure user was a participant
final battle = EnhancedBattle.fromMap(battleDoc.data()!);
if (!battle.participantIds.contains(userId)) {
  throw UnauthorizedException();
}
```

### 4. Privacy Considerations
- Users can only view replays of their own battles
- Opponent names visible (already public in battle)
- No sharing of private opponent data

---

## 📈 Success Metrics

### User Engagement
- % of users who watch replays
- Average replay views per user
- Time spent in replay screen
- Questions reviewed per session

### Learning Outcomes
- Correlation between replay views and performance improvement
- Most reviewed question types
- Common mistake patterns

---

## 🧪 Testing Strategy

### Unit Tests
- [ ] BattleReplay model serialization
- [ ] ReplayService data fetching
- [ ] Statistics calculation accuracy
- [ ] Timeline navigation logic

### Integration Tests
- [ ] Replay screen navigation
- [ ] Question progression
- [ ] Timeline interaction
- [ ] Share functionality

### Manual Tests
- [ ] Replay with all correct answers
- [ ] Replay with all incorrect answers
- [ ] Replay with mixed results
- [ ] Very long replays (20+ questions)
- [ ] Network error handling

---

## 🚀 Implementation Order

1. **Start**: Create BattleReplay model
2. **Then**: Build BattleReplayService
3. **Then**: Create basic replay screen (no timeline)
4. **Then**: Add timeline widget
5. **Then**: Add navigation controls
6. **Then**: Polish UI and animations
7. **Then**: Integrate with existing screens
8. **Finally**: Test and document

---

## 📚 Related Documentation

- `TASK_5_ADVANCED_STATISTICS_COMPLETE.md` - Statistics integration
- `P1.2_TASK_4_REAL_TIME_IMPROVEMENTS_COMPLETE.md` - Battle system
- `enhanced_battle.dart` - Existing battle model

---

## 🎯 Success Criteria

✅ Users can view complete replays of past battles
✅ Question-by-question navigation works smoothly
✅ Both players' answers are clearly displayed
✅ Performance metrics are accurate
✅ Timeline scrubbing is intuitive
✅ Zero compilation errors
✅ Beautiful, consistent UI design
✅ Integrated from 2+ entry points

---

*Plan created: November 7, 2025*  
*Ready to implement!* 🚀
