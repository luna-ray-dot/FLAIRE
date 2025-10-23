import 'package:flutter/material.dart';
import '../services/integration_service.dart';
import '../core/result/result.dart';

/// Notification provider for managing app notifications
class NotificationProvider extends ChangeNotifier {

  NotificationProvider({required IntegrationService integrationService})
      : _integrationService = integrationService;
  final IntegrationService _integrationService;
  
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = false;
  String? _error;
  bool _notificationsEnabled = true;

  // Getters
  List<Map<String, dynamic>> get notifications => _notifications;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get notificationsEnabled => _notificationsEnabled;

  /// Initialize notifications
  Future<void> initialize() async {
    await _integrationService.initializeNotifications();
  }

  /// Load notifications
  Future<void> loadNotifications() async {
    _setLoading(true);
    try {
      final result = await _integrationService.getNotifications();
      if (result.isSuccess) {
        _notifications = result.data ?? [];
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

  /// Mark notification as read
  Future<Result<bool>> markNotificationAsRead({
    required String notificationId,
  }) async {
    try {
      final result = await _integrationService.markNotificationAsRead(notificationId);
      
      if (result.isSuccess) {
        // Update local state
        final index = _notifications.indexWhere(
          (n) => n['id'] == notificationId,
        );
        if (index != -1) {
          _notifications[index]['isRead'] = true;
          notifyListeners();
        }
      }
      
      return result;
    } catch (e) {
      return Result.error(e.toString());
    }
  }

  /// Clear all notifications
  Future<Result<bool>> clearAllNotifications() async {
    _setLoading(true);
    try {
      final result = await _integrationService.clearAllNotifications();
      
      if (result.isSuccess) {
        _notifications.clear();
        notifyListeners();
      }
      
      return result;
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Toggle notifications
  void toggleNotifications(bool enabled) {
    _notificationsEnabled = enabled;
    _integrationService.setNotificationSettings(enabled: enabled);
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
}