import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../services/integration_service.dart';
import '../services/sound_service.dart';
import '../core/result/result.dart';

/// Achievement provider for managing user achievements and badges
class AchievementProvider extends ChangeNotifier {
  AchievementProvider({required IntegrationService integrationService})
      : _integrationService = integrationService;
  final IntegrationService _integrationService;

  List<Map<String, dynamic>> _achievements = [];
  List<Map<String, dynamic>> _recentAchievements = [];
  bool _isLoading = false;
  String? _error;
  String _currentUserId = '';

  // Getters
  List<Map<String, dynamic>> get achievements => _achievements;
  List<Map<String, dynamic>> get recentAchievements => _recentAchievements;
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
