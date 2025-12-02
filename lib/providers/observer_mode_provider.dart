import 'package:flutter/foundation.dart';
import '../services/parent_teacher_dashboard_service.dart';
import '../utils/logger.dart';

/// Provider to manage observer mode (view-only parent/teacher access)
///
/// When a parent/teacher is viewing a student's account:
/// - All interactions are disabled (read-only)
/// - Navigation is limited to viewing screens
/// - No modifications can be made to student data
class ObserverModeProvider with ChangeNotifier {
  bool _isObserverMode = false;
  String? _observerId;
  String? _studentId;
  ObserverRole? _observerRole;
  List<String> _permissions = [];
  Map<String, dynamic>? _dashboardData;

  final ParentTeacherDashboardService _dashboardService =
      ParentTeacherDashboardService();

  // Getters
  bool get isObserverMode => _isObserverMode;
  String? get observerId => _observerId;
  String? get studentId => _studentId;
  ObserverRole? get observerRole => _observerRole;
  List<String> get permissions => _permissions;
  Map<String, dynamic>? get dashboardData => _dashboardData;

  /// Check if observer has specific permission
  bool hasPermission(String permission) {
    return _permissions.contains(permission);
  }

  /// Check if observer can view a specific feature
  bool canView(String feature) {
    if (!_isObserverMode) return true; // Regular users can view everything

    switch (feature) {
      case 'progress':
        return hasPermission('view_progress');
      case 'analytics':
        return hasPermission('view_analytics');
      case 'achievements':
        return hasPermission('view_achievements');
      case 'study_time':
        return hasPermission('view_study_time');
      case 'performance':
        return hasPermission('view_performance');
      case 'reports':
        return hasPermission('view_reports');
      case 'notifications':
        return hasPermission('view_notifications');
      default:
        return false;
    }
  }

  /// Enable observer mode (parent/teacher viewing student account)
  Future<void> enableObserverMode({
    required String observerId,
    required String studentId,
    required ObserverRole role,
  }) async {
    try {
      Logger.info('Enabling observer mode for $observerId viewing $studentId');

      // Verify observer has access
      final hasAccess = await _dashboardService.getObserverDashboardData(
        observerId: observerId,
        studentId: studentId,
      );

      if (hasAccess.isEmpty) {
        throw Exception('Observer does not have access to this student');
      }

      _isObserverMode = true;
      _observerId = observerId;
      _studentId = studentId;
      _observerRole = role;
      _permissions = List<String>.from(hasAccess['permissions'] ?? []);
      _dashboardData = hasAccess;

      notifyListeners();
      Logger.info('Observer mode enabled successfully');
    } catch (e) {
      Logger.error('Error enabling observer mode: $e');
      rethrow;
    }
  }

  /// Disable observer mode (return to normal user mode)
  void disableObserverMode() {
    Logger.info('Disabling observer mode');
    _isObserverMode = false;
    _observerId = null;
    _studentId = null;
    _observerRole = null;
    _permissions = [];
    _dashboardData = null;
    notifyListeners();
  }

  /// Switch between observer mode and normal mode
  Future<void> switchToStudent(String studentId) async {
    if (!_isObserverMode) return;
    if (_observerId == null) return;

    try {
      Logger.info('Switching to student: $studentId');

      // Load new student data
      final newData = await _dashboardService.getObserverDashboardData(
        observerId: _observerId!,
        studentId: studentId,
      );

      _studentId = studentId;
      _permissions = List<String>.from(newData['permissions'] ?? []);
      _dashboardData = newData;

      notifyListeners();
    } catch (e) {
      Logger.error('Error switching to student: $e');
      rethrow;
    }
  }

  /// Refresh dashboard data
  Future<void> refreshDashboardData() async {
    if (!_isObserverMode || _observerId == null || _studentId == null) return;

    try {
      Logger.info('Refreshing observer dashboard data');

      final newData = await _dashboardService.getObserverDashboardData(
        observerId: _observerId!,
        studentId: _studentId!,
      );

      _dashboardData = newData;
      _permissions = List<String>.from(newData['permissions'] ?? []);

      notifyListeners();
    } catch (e) {
      Logger.error('Error refreshing dashboard data: $e');
      rethrow;
    }
  }

  /// Get list of students this observer has access to
  Future<List<ObserverRelationship>> getObserverStudents() async {
    if (_observerId == null) return [];

    try {
      return await _dashboardService.getObserverStudents(_observerId!);
    } catch (e) {
      Logger.error('Error getting observer students: $e');
      return [];
    }
  }
}
