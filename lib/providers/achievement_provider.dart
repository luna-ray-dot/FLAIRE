import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../services/integration_service.dart';
import '../services/sound_service.dart';
import '../core/result/result.dart';
import '../models/achievement.dart';

/// Achievement provider for managing user achievements and badges
class AchievementProvider extends ChangeNotifier {
  AchievementProvider({required IntegrationService integrationService})
      : _integrationService = integrationService;
  final IntegrationService _integrationService;

  List<Map<String, dynamic>> _achievements = [];
  List<Map<String, dynamic>> _recentAchievements = [];
  List<Achievement> _parsedAchievements = [];
  bool _isLoading = false;
  String? _error;
  String _currentUserId = '';

  // Getters
  List<Map<String, dynamic>> get achievements => _achievements;
  List<Map<String, dynamic>> get recentAchievements => _recentAchievements;

  /// Get all achievements as Achievement objects
  List<Achievement> get allAchievements => _parsedAchievements;

  /// Get earned achievements (badges)
  List<Achievement> get earnedAchievements =>
      _parsedAchievements.where((a) => a.isEarned).toList();

  /// Get locked achievements
  List<Achievement> get lockedAchievements =>
      _parsedAchievements.where((a) => !a.isEarned).toList();

  /// Get earned count
  int get earnedCount => earnedAchievements.length;

  /// Get locked count
  int get lockedCount => lockedAchievements.length;

  /// Get completion percentage
  double get completionPercentage {
    if (_parsedAchievements.isEmpty) return 0.0;
    return (earnedCount / _parsedAchievements.length) * 100;
  }

  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Set current user ID
  set currentUserId(String userId) {
    _currentUserId = userId;
  }

  /// Load achievements
  Future<void> loadAchievements() async {
    _setLoading(true);
    try {
      final result = await _integrationService.getAchievements();
      if (result.isSuccess) {
        _achievements = result.data ?? [];
        _parsedAchievements =
            _achievements.map((map) => Achievement.fromMap(map)).toList();
        _error = null;
      } else {
        _error = result.errorMessage;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Load achievements for a specific user
  Future<void> loadUserAchievements(String userId) async {
    _currentUserId = userId;
    await loadAchievements();
  }

  /// Load recent achievements
  Future<void> loadRecentAchievements() async {
    _setLoading(true);
    try {
      final result = await _integrationService.getRecentAchievements();
      if (result.isSuccess) {
        _recentAchievements = result.data ?? [];
        _error = null;
      } else {
        _error = result.errorMessage;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Unlock achievement
  Future<Result<bool>> unlockAchievement({
    required String achievementId,
  }) async {
    _setLoading(true);
    try {
      final result = await _integrationService.unlockAchievement(
        achievementId: achievementId,
        userId: _currentUserId,
      );

      if (result.isSuccess) {
        // Play achievement unlock sound
        await SoundService().playAchievementUnlock();

        // Refresh achievements
        await loadAchievements();
        await loadRecentAchievements();
      }

      return result;
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    // Use PostFrameCallback to prevent setState during build
    SchedulerBinding.instance.addPostFrameCallback((_) {
      notifyListeners();
    });
  }
}
