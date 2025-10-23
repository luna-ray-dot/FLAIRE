import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/leaderboard_entry.dart';
import '../utils/logger.dart';

enum LeaderboardType {
  overall,
  weekly,
  monthly,
  subject,
  level,
}

class LeaderboardProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  List<LeaderboardEntry> _overallLeaderboard = [];
  List<LeaderboardEntry> _weeklyLeaderboard = [];
  List<LeaderboardEntry> _monthlyLeaderboard = [];
  List<LeaderboardEntry> _subjectLeaderboard = [];
  List<LeaderboardEntry> _levelLeaderboard = [];
  
  bool _isLoading = false;
  String? _error;
  String? _selectedSubject;
  LeaderboardType _currentType = LeaderboardType.overall;

  // Getters
  List<LeaderboardEntry> get overallLeaderboard => _overallLeaderboard;
  List<LeaderboardEntry> get weeklyLeaderboard => _weeklyLeaderboard;
  List<LeaderboardEntry> get monthlyLeaderboard => _monthlyLeaderboard;
  List<LeaderboardEntry> get subjectLeaderboard => _subjectLeaderboard;
  List<LeaderboardEntry> get levelLeaderboard => _levelLeaderboard;
  
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get selectedSubject => _selectedSubject;
  LeaderboardType get currentType => _currentType;

  List<LeaderboardEntry> get currentLeaderboard {
    switch (_currentType) {
      case LeaderboardType.overall:
        return _overallLeaderboard;
      case LeaderboardType.weekly:
        return _weeklyLeaderboard;
      case LeaderboardType.monthly:
        return _monthlyLeaderboard;
      case LeaderboardType.subject:
        return _subjectLeaderboard;
      case LeaderboardType.level:
        return _levelLeaderboard;
    }
  }

  // Load overall leaderboard
  Future<void> loadOverallLeaderboard() async {
    await _loadLeaderboard(LeaderboardType.overall);
  }

  // Load weekly leaderboard
  Future<void> loadWeeklyLeaderboard() async {
    await _loadLeaderboard(LeaderboardType.weekly);
  }

  // Load monthly leaderboard
  Future<void> loadMonthlyLeaderboard() async {
    await _loadLeaderboard(LeaderboardType.monthly);
  }

  // Load subject-specific leaderboard
  Future<void> loadSubjectLeaderboard(String subject) async {
    _selectedSubject = subject;
    await _loadLeaderboard(LeaderboardType.subject, subject: subject);
  }

  // Load level-based leaderboard
  Future<void> loadLevelLeaderboard() async {
    await _loadLeaderboard(LeaderboardType.level);
  }

  // Set current leaderboard type
  void setCurrentType(LeaderboardType type) {
    _currentType = type;
    notifyListeners();
  }

  // Load leaderboard data
  Future<void> _loadLeaderboard(LeaderboardType type, {String? subject}) async {
    _setLoading(true);
    _clearError();

    try {
      Query query;
      
      switch (type) {
        case LeaderboardType.overall:
          query = _firestore
              .collection('leaderboard')
              .doc('overall')
              .collection('entries')
              .orderBy('totalXP', descending: true)
              .limit(100);
          break;
          
        case LeaderboardType.weekly:
          final weekStart = DateTime.now().subtract(Duration(days: DateTime.now().weekday - 1));
          query = _firestore
              .collection('leaderboard')
              .doc('weekly')
              .collection('entries')
              .where('weekStart', isEqualTo: Timestamp.fromDate(weekStart))
              .orderBy('weeklyXP', descending: true)
              .limit(100);
          break;
          
        case LeaderboardType.monthly:
          final monthStart = DateTime(DateTime.now().year, DateTime.now().month, 1);
          query = _firestore
              .collection('leaderboard')
              .doc('monthly')
              .collection('entries')
              .where('monthStart', isEqualTo: Timestamp.fromDate(monthStart))
              .orderBy('monthlyXP', descending: true)
              .limit(100);
          break;
          
        case LeaderboardType.subject:
          if (subject == null) throw Exception('Subject is required for subject leaderboard');
          query = _firestore
              .collection('leaderboard')
              .doc('subjects')
              .collection(subject.toLowerCase())
              .orderBy('subjectXP', descending: true)
              .limit(100);
          break;
          
        case LeaderboardType.level:
          query = _firestore
              .collection('leaderboard')
              .doc('levels')
              .collection('entries')
              .orderBy('currentLevel', descending: true)
              .orderBy('totalXP', descending: true)
              .limit(100);
          break;
      }

      final snapshot = await query.get();
      final entries = snapshot.docs.map((doc) => LeaderboardEntry.fromFirestore(doc)).toList();

      // Assign ranks
      for (int i = 0; i < entries.length; i++) {
        entries[i] = entries[i].copyWith(rank: i + 1);
      }

      switch (type) {
        case LeaderboardType.overall:
          _overallLeaderboard = entries;
          break;
        case LeaderboardType.weekly:
          _weeklyLeaderboard = entries;
          break;
        case LeaderboardType.monthly:
          _monthlyLeaderboard = entries;
          break;
        case LeaderboardType.subject:
          _subjectLeaderboard = entries;
          break;
        case LeaderboardType.level:
          _levelLeaderboard = entries;
          break;
      }

      notifyListeners();
    } catch (e) {
      Logger.error('Error loading leaderboard: $e');
      _setError('Failed to load leaderboard: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }

  // Update user's leaderboard entry
  Future<void> updateUserEntry(String userId, Map<String, dynamic> battleResult) async {
    try {
      // Get current user stats
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) return;

      final userData = userDoc.data()!;
      final currentStats = userData['battleStats'] ?? {};
      
      // Update battle stats
      final newStats = {
        'totalBattles': (currentStats['totalBattles'] ?? 0) + 1,
        'battlesWon': (currentStats['battlesWon'] ?? 0) + (battleResult['won'] ? 1 : 0),
        'battlesLost': (currentStats['battlesLost'] ?? 0) + (battleResult['won'] ? 0 : 1),
        'totalXP': (currentStats['totalXP'] ?? 0) + (battleResult['xpGained'] ?? 0),
        'currentLevel': _calculateLevel((currentStats['totalXP'] ?? 0) + (battleResult['xpGained'] ?? 0)),
        'currentStreak': battleResult['won'] 
            ? (currentStats['currentStreak'] ?? 0) + 1
            : 0,
        'longestStreak': battleResult['won'] 
            ? ((currentStats['currentStreak'] ?? 0) + 1).clamp(0, currentStats['longestStreak'] ?? 0)
            : currentStats['longestStreak'] ?? 0,
        'lastBattleAt': FieldValue.serverTimestamp(),
      };

      // Update subject-specific stats
      final subject = battleResult['subject'] as String?;
      if (subject != null) {
        final subjectStats = Map<String, int>.from(currentStats['subjectStats'] ?? {});
        subjectStats[subject] = (subjectStats[subject] ?? 0) + ((battleResult['xpGained'] ?? 0) as int);
        newStats['subjectStats'] = subjectStats;
      }

      // Update user document
      await _firestore.collection('users').doc(userId).update({
        'battleStats': newStats,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Update leaderboard entries
      await _updateLeaderboardEntries(userId, userData, newStats, subject);

    } catch (e) {
      Logger.error('Error updating user leaderboard entry: $e');
    }
  }

  // Update leaderboard entries
  Future<void> _updateLeaderboardEntries(
    String userId, 
    Map<String, dynamic> userData, 
    Map<String, dynamic> newStats,
    String? subject,
  ) async {
    try {
      final entry = LeaderboardEntry(
        userId: userId,
        displayName: userData['displayName'] ?? 'Unknown',
        profileImageUrl: userData['profileImageUrl'],
        rank: 0, // Will be calculated when leaderboard is loaded
        totalBattles: newStats['totalBattles'],
        battlesWon: newStats['battlesWon'],
        battlesLost: newStats['battlesLost'],
        winRate: newStats['totalBattles'] > 0 
            ? (newStats['battlesWon'] / newStats['totalBattles']) * 100
            : 0.0,
        totalXP: newStats['totalXP'],
        currentLevel: newStats['currentLevel'],
        currentStreak: newStats['currentStreak'],
        longestStreak: newStats['longestStreak'],
        lastBattleAt: DateTime.now(),
        subjectStats: Map<String, int>.from(newStats['subjectStats'] ?? {}),
        achievements: Map<String, dynamic>.from(userData['achievements'] ?? {}),
        updatedAt: DateTime.now(),
      );

      // Update overall leaderboard
      await _firestore
          .collection('leaderboard')
          .doc('overall')
          .collection('entries')
          .doc(userId)
          .set(entry.toFirestore());

      // Update weekly leaderboard
      final weekStart = DateTime.now().subtract(Duration(days: DateTime.now().weekday - 1));
      await _firestore
          .collection('leaderboard')
          .doc('weekly')
          .collection('entries')
          .doc(userId)
          .set({
        ...entry.toFirestore(),
        'weekStart': Timestamp.fromDate(weekStart),
        'weeklyXP': newStats['totalXP'], // This should be calculated differently
      });

      // Update monthly leaderboard
      final monthStart = DateTime(DateTime.now().year, DateTime.now().month, 1);
      await _firestore
          .collection('leaderboard')
          .doc('monthly')
          .collection('entries')
          .doc(userId)
          .set({
        ...entry.toFirestore(),
        'monthStart': Timestamp.fromDate(monthStart),
        'monthlyXP': newStats['totalXP'], // This should be calculated differently
      });

      // Update subject-specific leaderboard
      if (subject != null) {
        await _firestore
            .collection('leaderboard')
            .doc('subjects')
            .collection(subject.toLowerCase())
            .doc(userId)
            .set({
          ...entry.toFirestore(),
          'subjectXP': newStats['subjectStats'][subject] ?? 0,
        });
      }

      // Update level-based leaderboard
      await _firestore
          .collection('leaderboard')
          .doc('levels')
          .collection('entries')
          .doc(userId)
          .set(entry.toFirestore());

    } catch (e) {
      Logger.error('Error updating leaderboard entries: $e');
    }
  }

  // Calculate user level based on XP
  int _calculateLevel(int totalXP) {
    // Simple level calculation: 1000 XP per level
    return (totalXP / 1000).floor() + 1;
  }

  // Get user's current rank
  Future<int?> getUserRank(String userId, LeaderboardType type) async {
    try {
      final leaderboard = currentLeaderboard;
      final userEntry = leaderboard.firstWhere(
        (entry) => entry.userId == userId,
        orElse: () => throw Exception('User not found in leaderboard'),
      );
      return userEntry.rank;
    } catch (e) {
      Logger.error('Error getting user rank: $e');
      return null;
    }
  }

  // Get user's leaderboard entry
  LeaderboardEntry? getUserEntry(String userId) {
    try {
      return currentLeaderboard.firstWhere(
        (entry) => entry.userId == userId,
        orElse: () => throw Exception('User not found in leaderboard'),
      );
    } catch (e) {
      return null;
    }
  }

  // Refresh current leaderboard
  Future<void> refresh() async {
    switch (_currentType) {
      case LeaderboardType.overall:
        await loadOverallLeaderboard();
        break;
      case LeaderboardType.weekly:
        await loadWeeklyLeaderboard();
        break;
      case LeaderboardType.monthly:
        await loadMonthlyLeaderboard();
        break;
      case LeaderboardType.subject:
        if (_selectedSubject != null) {
          await loadSubjectLeaderboard(_selectedSubject!);
        }
        break;
      case LeaderboardType.level:
        await loadLevelLeaderboard();
        break;
    }
  }

  // Helper methods
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
    notifyListeners();
  }

}
