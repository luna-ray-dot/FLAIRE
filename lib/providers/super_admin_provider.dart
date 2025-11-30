import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../models/admin/super_admin.dart';
import '../services/admin/super_admin_service.dart';
import '../utils/logger.dart';

/// 🔐 Super Admin Provider
/// State management for the admin dashboard
class SuperAdminProvider extends ChangeNotifier {
  final SuperAdminService _adminService = SuperAdminService();

  // State
  List<User> _users = [];
  List<User> _filteredUsers = [];
  List<AdminAuditLog> _auditLogs = [];
  AdminStats _stats = AdminStats.empty();
  bool _isLoading = false;
  String? _errorMessage;
  UserSearchFilter _currentFilter = UserSearchFilter();
  String _searchQuery = '';

  // Getters
  List<User> get users => _filteredUsers.isEmpty ? _users : _filteredUsers;
  List<AdminAuditLog> get auditLogs => _auditLogs;
  AdminStats get stats => _stats;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  UserSearchFilter get currentFilter => _currentFilter;
  String get searchQuery => _searchQuery;

  // Quick stats getters
  int get totalUsers => _users.length;
  int get verifiedCreators => _users.where((u) => u.isVerifiedCreator).length;
  int get blockedUsers => _users.where((u) => u.isBlocked).length;

  // ============================================================================
  // USER LOADING
  // ============================================================================

  /// Load all users
  Future<void> loadUsers({UserSearchFilter? filter}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentFilter = filter ?? UserSearchFilter();
      _users = await _adminService.getAllUsers(filter: _currentFilter);
      _filteredUsers = [];
      _applySearchFilter();
      Logger.info('Loaded ${_users.length} users');
    } catch (e) {
      _errorMessage = 'Failed to load users: ${e.toString()}';
      Logger.error('Error loading users: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Search users by query
  void setSearchQuery(String query) {
    _searchQuery = query;
    _applySearchFilter();
    notifyListeners();
  }

  /// Apply search filter to users
  void _applySearchFilter() {
    if (_searchQuery.isEmpty) {
      _filteredUsers = [];
      return;
    }

    final queryLower = _searchQuery.toLowerCase();
    _filteredUsers = _users.where((user) {
      return user.email.toLowerCase().contains(queryLower) ||
          user.displayName.toLowerCase().contains(queryLower) ||
          (user.username?.toLowerCase().contains(queryLower) ?? false) ||
          user.id.toLowerCase().contains(queryLower);
    }).toList();
  }

  /// Clear search and show all users
  void clearSearch() {
    _searchQuery = '';
    _filteredUsers = [];
    notifyListeners();
  }

  /// Filter users by verification status
  Future<void> filterByVerification(bool? isVerified) async {
    _currentFilter = _currentFilter.copyWith(isVerifiedCreator: isVerified);
    await loadUsers(filter: _currentFilter);
  }

  /// Filter users by blocked status
  Future<void> filterByBlocked(bool? isBlocked) async {
    _currentFilter = _currentFilter.copyWith(isBlocked: isBlocked);
    await loadUsers(filter: _currentFilter);
  }

  /// Clear all filters
  Future<void> clearFilters() async {
    _currentFilter = UserSearchFilter();
    _searchQuery = '';
    await loadUsers();
  }

  // ============================================================================
  // CREATOR VERIFICATION
  // ============================================================================

  /// Verify a creator
  Future<bool> verifyCreator({
    required String userId,
    required String adminId,
    required String adminEmail,
    String? reason,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final success = await _adminService.verifyCreator(
        userId: userId,
        adminId: adminId,
        adminEmail: adminEmail,
        reason: reason,
      );

      if (success) {
        // Update local state
        final index = _users.indexWhere((u) => u.id == userId);
        if (index != -1) {
          _users[index] = _users[index].copyWith(
            isVerifiedCreator: true,
            verifiedCreatorAt: DateTime.now(),
            verifiedCreatorBy: adminId,
          );
        }
        _applySearchFilter();
        Logger.info('Creator verified: $userId');
      }

      return success;
    } catch (e) {
      _errorMessage = 'Failed to verify creator: ${e.toString()}';
      Logger.error('Error verifying creator: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Unverify a creator
  Future<bool> unverifyCreator({
    required String userId,
    required String adminId,
    required String adminEmail,
    String? reason,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final success = await _adminService.unverifyCreator(
        userId: userId,
        adminId: adminId,
        adminEmail: adminEmail,
        reason: reason,
      );

      if (success) {
        // Update local state
        final index = _users.indexWhere((u) => u.id == userId);
        if (index != -1) {
          _users[index] = _users[index].copyWith(
            isVerifiedCreator: false,
            verifiedCreatorAt: null,
            verifiedCreatorBy: null,
          );
        }
        _applySearchFilter();
        Logger.info('Creator unverified: $userId');
      }

      return success;
    } catch (e) {
      _errorMessage = 'Failed to unverify creator: ${e.toString()}';
      Logger.error('Error unverifying creator: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ============================================================================
  // USER BLOCKING
  // ============================================================================

  /// Block a user
  Future<bool> blockUser({
    required String userId,
    required String adminId,
    required String adminEmail,
    required String reason,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final success = await _adminService.blockUser(
        userId: userId,
        adminId: adminId,
        adminEmail: adminEmail,
        reason: reason,
      );

      if (success) {
        // Update local state
        final index = _users.indexWhere((u) => u.id == userId);
        if (index != -1) {
          _users[index] = _users[index].copyWith(
            isBlocked: true,
            blockedAt: DateTime.now(),
            blockedReason: reason,
            blockedBy: adminId,
            isActive: false,
          );
        }
        _applySearchFilter();
        Logger.info('User blocked: $userId');
      }

      return success;
    } catch (e) {
      _errorMessage = 'Failed to block user: ${e.toString()}';
      Logger.error('Error blocking user: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Unblock a user
  Future<bool> unblockUser({
    required String userId,
    required String adminId,
    required String adminEmail,
    String? reason,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final success = await _adminService.unblockUser(
        userId: userId,
        adminId: adminId,
        adminEmail: adminEmail,
        reason: reason,
      );

      if (success) {
        // Update local state
        final index = _users.indexWhere((u) => u.id == userId);
        if (index != -1) {
          _users[index] = _users[index].copyWith(
            isBlocked: false,
            blockedAt: null,
            blockedReason: null,
            blockedBy: null,
            isActive: true,
          );
        }
        _applySearchFilter();
        Logger.info('User unblocked: $userId');
      }

      return success;
    } catch (e) {
      _errorMessage = 'Failed to unblock user: ${e.toString()}';
      Logger.error('Error unblocking user: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ============================================================================
  // STATISTICS & AUDIT LOGS
  // ============================================================================

  /// Load admin statistics
  Future<void> loadStats() async {
    try {
      _stats = await _adminService.getAdminStats();
      notifyListeners();
    } catch (e) {
      Logger.error('Error loading admin stats: $e');
    }
  }

  /// Load audit logs
  Future<void> loadAuditLogs({
    int limit = 50,
    AdminActionType? actionType,
  }) async {
    try {
      _auditLogs = await _adminService.getAuditLogs(
        limit: limit,
        actionType: actionType,
      );
      notifyListeners();
    } catch (e) {
      Logger.error('Error loading audit logs: $e');
    }
  }

  // ============================================================================
  // REFRESH
  // ============================================================================

  /// Refresh all data
  Future<void> refresh() async {
    await Future.wait([
      loadUsers(filter: _currentFilter),
      loadStats(),
      loadAuditLogs(),
    ]);
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
