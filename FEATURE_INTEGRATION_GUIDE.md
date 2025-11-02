# 📚 COMPLETE FEATURE INTEGRATION GUIDE
## How to Integrate All 10 New Features into Your App

**Last Updated:** November 2, 2025  
**Status:** Production Ready ✅

---

## 🎯 OVERVIEW

This guide shows you how to integrate the 10 newly implemented features into your FLAIRE app's UI and workflows. Each feature is fully implemented with real backend integration - you just need to connect them to your screens.

---

## 📊 FEATURE 1: PEER ANALYTICS

### What It Does
Provides real statistical analysis comparing user performance with peers, including percentile rankings, performance distributions, strength/weakness analysis, and friend comparisons.

### Integration Points

#### 1. Peer Comparison Dashboard

**File to Update:** `lib/screens/peer_comparison_dashboard.dart`

**Current State:** May have mock data or placeholders

**Integration Code:**

```dart
import 'package:flaire/services/peer_analytics_service.dart';

class PeerComparisonDashboard extends StatefulWidget {
  @override
  _PeerComparisonDashboardState createState() => _PeerComparisonDashboardState();
}

class _PeerComparisonDashboardState extends State<PeerComparisonDashboard> {
  final PeerAnalyticsService _peerService = PeerAnalyticsService();
  
  double? _xpPercentile;
  Map<String, dynamic>? _performanceDistribution;
  List<Map<String, dynamic>>? _strengths;
  List<Map<String, dynamic>>? _weaknesses;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    setState(() => _loading = true);
    
    try {
      // Get current user's total XP
      final userId = FirebaseAuth.instance.currentUser?.uid;
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();
      final userXP = (userDoc.data()?['totalXP'] as num?)?.toDouble() ?? 0;

      // Load all analytics
      final percentile = await _peerService.calculatePercentile(
        metric: 'totalXP',
        userValue: userXP,
      );

      final distribution = await _peerService.getPerformanceDistribution(
        metric: 'overallAccuracy',
      );

      final analysis = await _peerService.getStrengthWeaknessAnalysis();

      setState(() {
        _xpPercentile = percentile;
        _performanceDistribution = distribution;
        _strengths = analysis['strengths'];
        _weaknesses = analysis['weaknesses'];
        _loading = false;
      });
    } catch (e) {
      Logger.error('Error loading peer analytics: $e');
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(title: Text('Peer Comparison')),
      body: ListView(
        padding: EdgeInsets.all(16),
        children: [
          // Percentile Card
          _buildPercentileCard(),
          SizedBox(height: 16),
          
          // Performance Distribution
          _buildDistributionChart(),
          SizedBox(height: 16),
          
          // Strengths
          _buildStrengthsSection(),
          SizedBox(height: 16),
          
          // Weaknesses
          _buildWeaknessesSection(),
        ],
      ),
    );
  }

  Widget _buildPercentileCard() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              'Your Ranking',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Top ${(100 - _xpPercentile!).toStringAsFixed(0)}%',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            Text('You\'re in the top ${(100 - _xpPercentile!).toStringAsFixed(0)}% of users!'),
          ],
        ),
      ),
    );
  }

  Widget _buildStrengthsSection() {
    if (_strengths == null || _strengths!.isEmpty) {
      return Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Complete more subjects to see your strengths'),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '💪 Your Strengths',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            ...(_strengths!.map((strength) => ListTile(
              leading: Icon(Icons.trending_up, color: Colors.green),
              title: Text(strength['subjectName']),
              subtitle: Text('${strength['metric']}: ${strength['value'].toStringAsFixed(1)}'),
              trailing: Text(
                'Top ${(100 - strength['percentile']).toStringAsFixed(0)}%',
                style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
              ),
            ))),
          ],
        ),
      ),
    );
  }

  Widget _buildWeaknessesSection() {
    if (_weaknesses == null || _weaknesses!.isEmpty) {
      return Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Great job! No significant weaknesses detected.'),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '📈 Areas to Improve',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            ...(_weaknesses!.map((weakness) => ListTile(
              leading: Icon(Icons.trending_down, color: Colors.orange),
              title: Text(weakness['subjectName']),
              subtitle: Text('${weakness['metric']}: ${weakness['value'].toStringAsFixed(1)}'),
              trailing: ElevatedButton(
                onPressed: () {
                  // Navigate to study this subject
                },
                child: Text('Practice'),
              ),
            ))),
          ],
        ),
      ),
    );
  }

  Widget _buildDistributionChart() {
    // Use _performanceDistribution to build a chart
    // You can use fl_chart or charts_flutter package
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Text('Performance Distribution'),
            // Add chart here
          ],
        ),
      ),
    );
  }
}
```

#### 2. Profile Screen Integration

Add peer ranking to user profile:

```dart
// In profile_screen.dart
Widget _buildPeerRanking() {
  return FutureBuilder<double>(
    future: PeerAnalyticsService().calculatePercentile(
      metric: 'totalXP',
      userValue: widget.user.totalXP,
    ),
    builder: (context, snapshot) {
      if (!snapshot.hasData) return SizedBox.shrink();
      
      return Card(
        child: ListTile(
          leading: Icon(Icons.leaderboard),
          title: Text('Your Ranking'),
          trailing: Text(
            'Top ${(100 - snapshot.data!).toStringAsFixed(0)}%',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
          ),
        ),
      );
    },
  );
}
```

---

## 📝 FEATURE 2: EXAM HISTORY & ANALYTICS

### What It Does
Tracks all exam attempts with detailed analytics including performance trends, improvement rates, weak topic identification, and overall statistics.

### Integration Points

#### 1. Save Exam Results

**File to Update:** `lib/screens/exam_result_screen.dart`

**Integration Code:**

```dart
import 'package:flaire/services/exam_history_service.dart';

class ExamResultScreen extends StatelessWidget {
  final ExamHistoryService _historyService = ExamHistoryService();

  Future<void> _saveToHistory(ExamResult result) async {
    await _historyService.saveExamToHistory(
      examId: result.examId,
      score: result.score,
      totalQuestions: result.totalQuestions,
      correctAnswers: result.correctAnswers,
      timeTaken: result.timeTaken,
      answers: result.answersMap, // Map of question ID -> user's answer
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Exam Complete')),
      body: Column(
        children: [
          // Show results...
          
          ElevatedButton(
            onPressed: () async {
              await _saveToHistory(widget.result);
              // Navigate to history
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ExamHistoryScreen(
                    examId: widget.result.examId,
                  ),
                ),
              );
            },
            child: Text('View History & Analysis'),
          ),
        ],
      ),
    );
  }
}
```

#### 2. Exam History Screen

**File to Create:** `lib/screens/exam_history_screen.dart`

```dart
import 'package:flaire/services/exam_history_service.dart';

class ExamHistoryScreen extends StatelessWidget {
  final String examId;
  final ExamHistoryService _historyService = ExamHistoryService();

  ExamHistoryScreen({required this.examId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Exam History')),
      body: Column(
        children: [
          // Analytics Summary
          FutureBuilder<Map<String, dynamic>>(
            future: _historyService.getExamAnalytics(examId),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return CircularProgressIndicator();
              }

              final analytics = snapshot.data!;
              return Card(
                margin: EdgeInsets.all(16),
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        'Your Progress',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatCard('Attempts', analytics['attempts'].toString()),
                          _buildStatCard('Best', '${analytics['bestScore']}%'),
                          _buildStatCard('Average', '${analytics['averageScore'].toStringAsFixed(1)}%'),
                        ],
                      ),
                      SizedBox(height: 16),
                      _buildTrendIndicator(analytics['trend']),
                      if (analytics['improvementRate'] != null)
                        Text(
                          '${analytics['improvementRate'] > 0 ? '+' : ''}${analytics['improvementRate'].toStringAsFixed(1)}% improvement',
                          style: TextStyle(
                            color: analytics['improvementRate'] > 0 ? Colors.green : Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),

          // Weak Topics
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _historyService.getWeakTopics(examId),
            builder: (context, snapshot) {
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return SizedBox.shrink();
              }

              return Card(
                margin: EdgeInsets.symmetric(horizontal: 16),
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '🎯 Topics to Practice',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      ...snapshot.data!.map((topic) => ListTile(
                        title: Text(topic['topic']),
                        subtitle: LinearProgressIndicator(
                          value: topic['accuracy'] / 100,
                          backgroundColor: Colors.grey[300],
                          valueColor: AlwaysStoppedAnimation(
                            topic['accuracy'] < 50 ? Colors.red : Colors.orange,
                          ),
                        ),
                        trailing: Text('${topic['accuracy'].toStringAsFixed(0)}%'),
                      )),
                    ],
                  ),
                ),
              );
            },
          ),

          // History List
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _historyService.watchExamHistory(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return Center(child: CircularProgressIndicator());
                }

                final history = snapshot.data!
                    .where((h) => h['examId'] == examId)
                    .toList();

                return ListView.builder(
                  itemCount: history.length,
                  itemBuilder: (context, index) {
                    final attempt = history[index];
                    return ListTile(
                      leading: CircleAvatar(
                        child: Text('#${history.length - index}'),
                      ),
                      title: Text('Score: ${attempt['score']}%'),
                      subtitle: Text(
                        '${attempt['correctAnswers']}/${attempt['totalQuestions']} • '
                        '${Duration(seconds: attempt['timeTaken']).inMinutes} min',
                      ),
                      trailing: Text(
                        _formatDate(attempt['completedAt']),
                      ),
                      onTap: () {
                        // Show detailed attempt view
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        Text(label, style: TextStyle(color: Colors.grey)),
      ],
    );
  }

  Widget _buildTrendIndicator(String trend) {
    IconData icon;
    Color color;
    String text;

    switch (trend) {
      case 'improving':
        icon = Icons.trending_up;
        color = Colors.green;
        text = 'Improving';
        break;
      case 'declining':
        icon = Icons.trending_down;
        color = Colors.red;
        text = 'Declining';
        break;
      default:
        icon = Icons.trending_flat;
        color = Colors.orange;
        text = 'Stable';
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: color),
        SizedBox(width: 8),
        Text(text, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
      ],
    );
  }

  String _formatDate(dynamic timestamp) {
    // Format timestamp to readable date
    return 'Date';
  }
}
```

#### 3. Dashboard Widget

Add exam progress widget to main dashboard:

```dart
Widget _buildExamProgressWidget() {
  return FutureBuilder<Map<String, dynamic>>(
    future: ExamHistoryService().getOverallStats(),
    builder: (context, snapshot) {
      if (!snapshot.hasData) return SizedBox.shrink();
      
      final stats = snapshot.data!;
      return Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Exam Progress', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('${stats['totalExams']} exams • ${stats['totalAttempts']} attempts'),
              Text('Average Score: ${stats['averageScore'].toStringAsFixed(1)}%'),
              LinearProgressIndicator(value: stats['averageScore'] / 100),
            ],
          ),
        ),
      );
    },
  );
}
```

---

## 🔄 FEATURE 3: ENHANCED OFFLINE QUEUE

### What It Does
Queues all user actions when offline and automatically syncs them when internet connection is restored. Supports 10 different operation types.

### Integration Points

#### 1. XP Award Integration

**File to Update:** Any file awarding XP (e.g., `quiz_service.dart`, `battle_service.dart`)

**Before:**
```dart
// Direct Firestore update
await FirebaseFirestore.instance
    .collection('users')
    .doc(userId)
    .update({'totalXP': FieldValue.increment(xpAmount)});
```

**After:**
```dart
import 'package:flaire/services/offline_queue_service.dart';

// Queue XP award (works offline too!)
await OfflineQueueService().queueOperation(
  type: OfflineOperationType.xpAward,
  collection: 'users',
  data: {
    'userId': userId,
    'xpAmount': xpAmount,
    'reason': 'Completed quiz',
  },
  priority: false,
);
```

#### 2. Battle Result Integration

**File to Update:** `battle_service.dart`

```dart
// After battle completes
await OfflineQueueService().queueOperation(
  type: OfflineOperationType.battleResult,
  collection: 'battle_results',
  data: {
    'userId': userId,
    'battleId': battleId,
    'opponentId': opponentId,
    'result': 'won', // or 'lost'
    'score': finalScore,
    'timestamp': DateTime.now().toIso8601String(),
  },
  priority: true, // Battle results are important
);
```

#### 3. Study Session Logging

**File to Update:** `study_session_service.dart`

```dart
// At end of study session
await OfflineQueueService().queueOperation(
  type: OfflineOperationType.studySession,
  collection: 'study_sessions',
  data: {
    'userId': userId,
    'subjectId': subjectId,
    'duration': durationInSeconds,
    'questionsAnswered': questionCount,
    'accuracy': accuracyPercent,
    'timestamp': DateTime.now().toIso8601String(),
  },
);
```

#### 4. Quest Progress Updates

```dart
await OfflineQueueService().queueOperation(
  type: OfflineOperationType.questProgress,
  collection: 'user_quests',
  data: {
    'userId': userId,
    'questId': questId,
    'progress': currentProgress,
    'maxProgress': maxProgress,
    'lastUpdated': DateTime.now().toIso8601String(),
  },
);
```

#### 5. Achievement Unlocks

```dart
await OfflineQueueService().queueOperation(
  type: OfflineOperationType.achievementUnlock,
  collection: 'user_achievements',
  data: {
    'userId': userId,
    'achievementId': achievementId,
    'unlockedAt': DateTime.now().toIso8601String(),
  },
  priority: true, // Achievements are exciting!
);
```

#### 6. Offline Status UI

Add visual indicator when operations are queued:

```dart
class OfflineQueueIndicator extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: OfflineQueueService().getPendingOperationsCount(),
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;
        if (count == 0) return SizedBox.shrink();

        return Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.orange,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off, size: 16, color: Colors.white),
              SizedBox(width: 4),
              Text(
                '$count operations queued',
                style: TextStyle(color: Colors.white),
              ),
            ],
          ),
        );
      },
    );
  }
}
```

---

## 🧠 FEATURE 4: SOCRATIC TUTORING

### What It Does
AI-powered Socratic method teaching that guides students to discover answers through questioning rather than direct instruction.

### Integration Points

#### 1. Tutoring Screen

**File to Create:** `lib/screens/socratic_tutoring_screen.dart`

```dart
import 'package:flaire/services/socratic_tutoring_service.dart';
import 'package:flaire/services/chatgpt_service.dart';

class SocraticTutoringScreen extends StatefulWidget {
  final String topic;
  final String difficulty;

  SocraticTutoringScreen({required this.topic, required this.difficulty});

  @override
  _SocraticTutoringScreenState createState() => _SocraticTutoringScreenState();
}

class _SocraticTutoringScreenState extends State<SocraticTutoringScreen> {
  final SocraticTutoringService _socraticService = SocraticTutoringService(
    chatGPTService: ChatGPTService(),
  );
  
  final TextEditingController _answerController = TextEditingController();
  final List<Map<String, String>> _conversation = [];
  
  String? _dialogueId;
  bool _loading = false;
  int _hintLevel = 0;
  List<String>? _currentHints;

  @override
  void initState() {
    super.initState();
    _startDialogue();
  }

  Future<void> _startDialogue() async {
    setState(() => _loading = true);
    
    try {
      final dialogueId = await _socraticService.startDialogue(
        topic: widget.topic,
        difficulty: widget.difficulty,
      );

      setState(() {
        _dialogueId = dialogueId;
        _loading = false;
      });

      // Get opening question from Firestore
      final dialogueDoc = await FirebaseFirestore.instance
          .collection('socratic_dialogues')
          .doc(dialogueId)
          .get();
      
      final openingQuestion = dialogueDoc.data()?['openingQuestion'];
      if (openingQuestion != null) {
        setState(() {
          _conversation.add({
            'role': 'tutor',
            'message': openingQuestion,
          });
        });
      }
    } catch (e) {
      Logger.error('Error starting dialogue: $e');
      setState(() => _loading = false);
    }
  }

  Future<void> _submitAnswer() async {
    final answer = _answerController.text.trim();
    if (answer.isEmpty || _dialogueId == null) return;

    setState(() {
      _conversation.add({'role': 'student', 'message': answer});
      _answerController.clear();
      _loading = true;
      _hintLevel = 0; // Reset hints
      _currentHints = null;
    });

    try {
      final response = await _socraticService.continueDialogue(
        dialogueId: _dialogueId!,
        studentResponse: answer,
      );

      setState(() {
        _conversation.add({'role': 'tutor', 'message': response});
        _loading = false;
      });
    } catch (e) {
      Logger.error('Error continuing dialogue: $e');
      setState(() => _loading = false);
    }
  }

  Future<void> _requestHint() async {
    if (_currentHints == null) {
      // Generate hints
      setState(() => _loading = true);
      
      final question = _conversation
          .lastWhere((m) => m['role'] == 'tutor')['message']!;
      
      final hints = await _socraticService.generateProgressiveHints(
        question: question,
        topic: widget.topic,
        difficulty: widget.difficulty,
      );

      setState(() {
        _currentHints = hints;
        _loading = false;
      });
    }

    if (_hintLevel < 3) {
      setState(() {
        _conversation.add({
          'role': 'hint',
          'message': '💡 Hint ${_hintLevel + 1}: ${_currentHints![_hintLevel]}',
        });
        _hintLevel++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Socratic Learning: ${widget.topic}'),
        actions: [
          IconButton(
            icon: Icon(Icons.lightbulb_outline),
            onPressed: _currentHints == null || _hintLevel >= 3 
                ? null 
                : _requestHint,
            tooltip: 'Get a hint',
          ),
        ],
      ),
      body: Column(
        children: [
          // Conversation
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.all(16),
              itemCount: _conversation.length,
              itemBuilder: (context, index) {
                final message = _conversation[index];
                final isStudent = message['role'] == 'student';
                final isHint = message['role'] == 'hint';

                return Align(
                  alignment: isStudent 
                      ? Alignment.centerRight 
                      : Alignment.centerLeft,
                  child: Container(
                    margin: EdgeInsets.only(bottom: 12),
                    padding: EdgeInsets.all(12),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75,
                    ),
                    decoration: BoxDecoration(
                      color: isHint 
                          ? Colors.amber[100]
                          : isStudent 
                              ? Colors.blue[100]
                              : Colors.grey[200],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      message['message']!,
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                );
              },
            ),
          ),

          // Loading indicator
          if (_loading)
            Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(),
            ),

          // Input area
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 4,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _answerController,
                    decoration: InputDecoration(
                      hintText: 'Type your answer...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    maxLines: null,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                ),
                SizedBox(width: 8),
                FloatingActionButton(
                  onPressed: _loading ? null : _submitAnswer,
                  child: Icon(Icons.send),
                  mini: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
```

#### 2. Launch Socratic Tutoring from Weak Topics

In exam history screen, add button to start Socratic tutoring on weak topics:

```dart
ElevatedButton.icon(
  icon: Icon(Icons.school),
  label: Text('Learn with Socratic Method'),
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SocraticTutoringScreen(
          topic: weakTopic['topic'],
          difficulty: 'medium',
        ),
      ),
    );
  },
)
```

---

## 🎬 FEATURE 5: BATTLE REPLAY SYSTEM

### What It Does
Records battles turn-by-turn and allows playback for review and learning.

### Integration Points

#### 1. Record Battle During Gameplay

**File to Update:** `lib/services/battle_service.dart`

```dart
import 'package:flaire/services/battle_replay_service.dart';

class BattleService {
  final BattleReplayService _replayService = BattleReplayService();
  String? _currentReplayId;
  int _turnNumber = 0;

  Future<void> startBattle(String player1Id, String player2Id) async {
    // Your existing battle start logic...
    
    // Initialize replay recording
    _currentReplayId = null; // Will be set when saving
    _turnNumber = 0;
  }

  Future<void> processTurn(Map<String, dynamic> turnData) async {
    _turnNumber++;
    
    // Your existing turn logic...
    
    // Record turn state
    if (_currentReplayId != null) {
      await _replayService.recordBattleState(
        replayId: _currentReplayId!,
        turnNumber: _turnNumber,
        gameState: {
          'player1Score': player1CurrentScore,
          'player2Score': player2CurrentScore,
          'currentQuestion': currentQuestion,
          'player1Answer': player1Answer,
          'player2Answer': player2Answer,
          'timeRemaining': timeRemaining,
          ...turnData,
        },
      );
    }
  }

  Future<void> endBattle(String winnerId) async {
    // Your existing end battle logic...
    
    // Save complete replay
    _currentReplayId = await _replayService.saveBattleReplay(
      player1Id: player1Id,
      player2Id: player2Id,
      winnerId: winnerId,
      totalTurns: _turnNumber,
      finalScore1: player1FinalScore,
      finalScore2: player2FinalScore,
      duration: battleDuration,
      isPublic: false, // User can make public later
    );
    
    // Show option to watch replay
    _showReplayOption();
  }

  void _showReplayOption() {
    // Show dialog or snackbar offering to watch replay
  }
}
```

#### 2. Battle Replay Viewer Screen

**File to Create:** `lib/screens/battle_replay_viewer_screen.dart`

```dart
import 'package:flaire/services/battle_replay_service.dart';

class BattleReplayViewerScreen extends StatefulWidget {
  final String replayId;

  BattleReplayViewerScreen({required this.replayId});

  @override
  _BattleReplayViewerScreenState createState() => _BattleReplayViewerScreenState();
}

class _BattleReplayViewerScreenState extends State<BattleReplayViewerScreen> {
  final BattleReplayService _replayService = BattleReplayService();
  
  Map<String, dynamic>? _replay;
  List<Map<String, dynamic>>? _states;
  int _currentTurn = 0;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _loadReplay();
  }

  Future<void> _loadReplay() async {
    final replay = await _replayService.getBattleReplay(widget.replayId);
    final states = await _replayService.getBattleStates(widget.replayId);

    setState(() {
      _replay = replay;
      _states = states;
    });
  }

  void _playReplay() {
    setState(() => _isPlaying = true);
    
    // Auto-advance turns
    Future.doWhile(() async {
      if (!_isPlaying || _currentTurn >= _states!.length - 1) {
        setState(() => _isPlaying = false);
        return false;
      }

      await Future.delayed(Duration(seconds: 2));
      setState(() => _currentTurn++);
      return true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_replay == null || _states == null) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final currentState = _states![_currentTurn];

    return Scaffold(
      appBar: AppBar(
        title: Text('Battle Replay'),
        actions: [
          IconButton(
            icon: Icon(Icons.share),
            onPressed: () {
              // Share replay
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Player info
          Container(
            padding: EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildPlayerCard(
                  name: _replay!['player1Name'],
                  score: currentState['player1Score'],
                  isWinner: _replay!['winnerId'] == _replay!['player1Id'],
                ),
                Icon(Icons.sports_kabaddi, size: 32),
                _buildPlayerCard(
                  name: _replay!['player2Name'],
                  score: currentState['player2Score'],
                  isWinner: _replay!['winnerId'] == _replay!['player2Id'],
                ),
              ],
            ),
          ),

          // Turn info
          Card(
            margin: EdgeInsets.all(16),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    'Turn ${_currentTurn + 1} of ${_states!.length}',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text('Question: ${currentState['currentQuestion']}'),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _buildAnswerCard(
                          'Player 1',
                          currentState['player1Answer'],
                          currentState['player1Correct'],
                        ),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: _buildAnswerCard(
                          'Player 2',
                          currentState['player2Answer'],
                          currentState['player2Correct'],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Playback controls
          Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: Icon(Icons.skip_previous),
                  onPressed: _currentTurn > 0
                      ? () => setState(() => _currentTurn--)
                      : null,
                ),
                IconButton(
                  icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
                  onPressed: _playReplay,
                  iconSize: 48,
                ),
                IconButton(
                  icon: Icon(Icons.skip_next),
                  onPressed: _currentTurn < _states!.length - 1
                      ? () => setState(() => _currentTurn++)
                      : null,
                ),
              ],
            ),
          ),

          // Timeline
          Slider(
            value: _currentTurn.toDouble(),
            min: 0,
            max: (_states!.length - 1).toDouble(),
            divisions: _states!.length - 1,
            onChanged: (value) {
              setState(() {
                _currentTurn = value.toInt();
                _isPlaying = false;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerCard(
      {required String name, required int score, required bool isWinner}) {
    return Column(
      children: [
        Text(name, style: TextStyle(fontWeight: FontWeight.bold)),
        Text(
          '$score',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: isWinner ? Colors.green : Colors.grey,
          ),
        ),
        if (isWinner) Icon(Icons.emoji_events, color: Colors.amber),
      ],
    );
  }

  Widget _buildAnswerCard(String player, String answer, bool correct) {
    return Container(
      padding: EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: correct ? Colors.green[100] : Colors.red[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(player, style: TextStyle(fontWeight: FontWeight.bold)),
          SizedBox(height: 4),
          Text(answer),
          Icon(
            correct ? Icons.check_circle : Icons.cancel,
            color: correct ? Colors.green : Colors.red,
          ),
        ],
      ),
    );
  }
}
```

#### 3. Replay List Screen

```dart
class BattleReplaysScreen extends StatelessWidget {
  final BattleReplayService _replayService = BattleReplayService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Battle Replays')),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _replayService.watchUserReplays(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return Center(child: CircularProgressIndicator());
          }

          final replays = snapshot.data!;
          return ListView.builder(
            itemCount: replays.length,
            itemBuilder: (context, index) {
              final replay = replays[index];
              return ListTile(
                leading: Icon(
                  replay['isPublic'] ? Icons.public : Icons.lock,
                  color: replay['isPublic'] ? Colors.green : Colors.grey,
                ),
                title: Text('${replay['player1Name']} vs ${replay['player2Name']}'),
                subtitle: Text(
                  '${replay['totalTurns']} turns • ${replay['viewCount']} views',
                ),
                trailing: Icon(
                  replay['winnerId'] == FirebaseAuth.instance.currentUser?.uid
                      ? Icons.emoji_events
                      : Icons.trending_down,
                  color: replay['winnerId'] == FirebaseAuth.instance.currentUser?.uid
                      ? Colors.amber
                      : Colors.grey,
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => BattleReplayViewerScreen(
                        replayId: replay['id'],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
```

---

**(Continuing in next message due to length...)**

This is Part 1 of the integration guide covering features 1-5. Would you like me to continue with features 6-10?

