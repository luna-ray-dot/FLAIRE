import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/foundation.dart';

/// 🔐 Super Admin Configuration
/// Production-ready configuration loaded from environment variables
class SuperAdminConfig {
  // Private constructor to prevent instantiation
  SuperAdminConfig._();

  /// Get list of authorized super admin emails from environment
  /// Falls back to empty list if not configured (secure by default)
  static List<String> get authorizedEmails {
    final envEmails = dotenv.env['SUPER_ADMIN_EMAILS'] ?? '';
    if (envEmails.isEmpty) {
      if (kDebugMode) {
        debugPrint(
            '⚠️ Warning: SUPER_ADMIN_EMAILS not configured in environment');
      }
      return [];
    }
    return envEmails
        .split(',')
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty && _isValidEmail(e))
        .toList();
  }

  /// Validate email format
  static bool _isValidEmail(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email);
  }

  /// Check if an email is authorized as super admin
  static bool isAuthorized(String email) {
    if (email.isEmpty) return false;
    final normalizedEmail = email.toLowerCase().trim();
    return authorizedEmails.contains(normalizedEmail);
  }

  /// Admin session timeout in minutes
  static int get sessionTimeoutMinutes {
    final timeout = dotenv.env['ADMIN_SESSION_TIMEOUT'] ?? '30';
    return int.tryParse(timeout) ?? 30;
  }

  /// Check if 2FA is required for admin login
  static bool get require2FA {
    return dotenv.env['ADMIN_REQUIRE_2FA']?.toLowerCase() == 'true';
  }

  /// Maximum failed login attempts before lockout
  static int get maxLoginAttempts {
    final attempts = dotenv.env['ADMIN_MAX_LOGIN_ATTEMPTS'] ?? '5';
    return int.tryParse(attempts) ?? 5;
  }

  /// Lockout duration in minutes
  static int get lockoutDurationMinutes {
    final duration = dotenv.env['ADMIN_LOCKOUT_DURATION'] ?? '15';
    return int.tryParse(duration) ?? 15;
  }

  /// Get whitelisted admin IPs (empty list = allow all)
  static List<String> get whitelistedIPs {
    final ips = dotenv.env['ADMIN_IP_WHITELIST'] ?? '';
    if (ips.isEmpty) return [];
    return ips
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  /// Check if IP is whitelisted (returns true if whitelist is empty)
  static bool isIPWhitelisted(String ip) {
    final whitelist = whitelistedIPs;
    if (whitelist.isEmpty) return true; // No whitelist = allow all
    return whitelist.contains(ip);
  }

  /// Super admin permissions
  static const List<String> permissions = [
    'view_all_users',
    'search_users',
    'verify_creators',
    'unverify_creators',
    'block_users',
    'unblock_users',
    'view_audit_logs',
    'manage_content',
    'manage_reports',
    'manage_appeals',
    'send_notifications',
    'view_analytics',
    'manage_settings',
    'export_data',
  ];

  /// Check if a specific permission is valid
  static bool isValidPermission(String permission) {
    return permissions.contains(permission);
  }
}

/// Action types for audit logging
enum AdminActionType {
  // Authentication
  login,
  logout,
  loginFailed,
  sessionExpired,

  // User Management
  verifyCreator,
  unverifyCreator,
  blockUser,
  unblockUser,
  deleteUser,
  updateUser,

  // Viewing/Search
  searchUser,
  viewUser,
  viewUserDetails,

  // Content Management
  deleteContent,
  approveContent,
  rejectContent,
  flagContent,

  // Reports & Appeals
  reviewReport,
  resolveReport,
  reviewAppeal,
  approveAppeal,
  rejectAppeal,

  // Notifications
  sendNotification,
  sendBroadcast,

  // Data Export
  exportData,
  exportUsers,
  exportAnalytics,

  // Settings
  updateSettings,
  updatePermissions,

  // Security
  ipBlocked,
  suspiciousActivity,
  forceLogout,
}

/// Extension to get human-readable descriptions for admin actions
extension AdminActionTypeExtension on AdminActionType {
  String get description {
    switch (this) {
      case AdminActionType.login:
        return 'Admin login';
      case AdminActionType.logout:
        return 'Admin logout';
      case AdminActionType.loginFailed:
        return 'Failed login attempt';
      case AdminActionType.sessionExpired:
        return 'Session expired';
      case AdminActionType.verifyCreator:
        return 'Verified creator';
      case AdminActionType.unverifyCreator:
        return 'Unverified creator';
      case AdminActionType.blockUser:
        return 'Blocked user';
      case AdminActionType.unblockUser:
        return 'Unblocked user';
      case AdminActionType.deleteUser:
        return 'Deleted user';
      case AdminActionType.updateUser:
        return 'Updated user';
      case AdminActionType.searchUser:
        return 'Searched users';
      case AdminActionType.viewUser:
        return 'Viewed user profile';
      case AdminActionType.viewUserDetails:
        return 'Viewed user details';
      case AdminActionType.deleteContent:
        return 'Deleted content';
      case AdminActionType.approveContent:
        return 'Approved content';
      case AdminActionType.rejectContent:
        return 'Rejected content';
      case AdminActionType.flagContent:
        return 'Flagged content';
      case AdminActionType.reviewReport:
        return 'Reviewed report';
      case AdminActionType.resolveReport:
        return 'Resolved report';
      case AdminActionType.reviewAppeal:
        return 'Reviewed appeal';
      case AdminActionType.approveAppeal:
        return 'Approved appeal';
      case AdminActionType.rejectAppeal:
        return 'Rejected appeal';
      case AdminActionType.sendNotification:
        return 'Sent notification';
      case AdminActionType.sendBroadcast:
        return 'Sent broadcast message';
      case AdminActionType.exportData:
        return 'Exported data';
      case AdminActionType.exportUsers:
        return 'Exported user data';
      case AdminActionType.exportAnalytics:
        return 'Exported analytics';
      case AdminActionType.updateSettings:
        return 'Updated settings';
      case AdminActionType.updatePermissions:
        return 'Updated permissions';
      case AdminActionType.ipBlocked:
        return 'IP blocked';
      case AdminActionType.suspiciousActivity:
        return 'Suspicious activity detected';
      case AdminActionType.forceLogout:
        return 'Forced user logout';
    }
  }

  /// Get severity level for the action (for logging/alerts)
  String get severity {
    switch (this) {
      case AdminActionType.blockUser:
      case AdminActionType.deleteUser:
      case AdminActionType.deleteContent:
      case AdminActionType.ipBlocked:
      case AdminActionType.suspiciousActivity:
      case AdminActionType.forceLogout:
        return 'high';
      case AdminActionType.verifyCreator:
      case AdminActionType.unverifyCreator:
      case AdminActionType.unblockUser:
      case AdminActionType.approveContent:
      case AdminActionType.rejectContent:
      case AdminActionType.resolveReport:
      case AdminActionType.approveAppeal:
      case AdminActionType.rejectAppeal:
      case AdminActionType.sendBroadcast:
      case AdminActionType.updatePermissions:
        return 'medium';
      default:
        return 'low';
    }
  }
}

/// Audit log entry for tracking admin actions
class AdminAuditLog {
  final String id;
  final String adminId;
  final String adminEmail;
  final AdminActionType actionType;
  final String targetUserId;
  final String targetUserEmail;
  final String? reason;
  final Map<String, dynamic>? metadata;
  final DateTime timestamp;
  final String? ipAddress;
  final String? deviceInfo;
  final String? userAgent;
  final String? sessionId;

  AdminAuditLog({
    required this.id,
    required this.adminId,
    required this.adminEmail,
    required this.actionType,
    required this.targetUserId,
    required this.targetUserEmail,
    this.reason,
    this.metadata,
    required this.timestamp,
    this.ipAddress,
    this.deviceInfo,
    this.userAgent,
    this.sessionId,
  });

  factory AdminAuditLog.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AdminAuditLog(
      id: doc.id,
      adminId: data['adminId'] ?? '',
      adminEmail: data['adminEmail'] ?? '',
      actionType: AdminActionType.values.firstWhere(
        (e) => e.name == data['actionType'],
        orElse: () => AdminActionType.viewUser,
      ),
      targetUserId: data['targetUserId'] ?? '',
      targetUserEmail: data['targetUserEmail'] ?? '',
      reason: data['reason'],
      metadata: data['metadata'] != null
          ? Map<String, dynamic>.from(data['metadata'])
          : null,
      timestamp: data['timestamp'] != null
          ? (data['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
      ipAddress: data['ipAddress'],
      deviceInfo: data['deviceInfo'],
      userAgent: data['userAgent'],
      sessionId: data['sessionId'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'adminId': adminId,
      'adminEmail': adminEmail,
      'actionType': actionType.name,
      'actionSeverity': actionType.severity,
      'targetUserId': targetUserId,
      'targetUserEmail': targetUserEmail,
      'reason': reason,
      'metadata': metadata,
      'timestamp': Timestamp.fromDate(timestamp),
      'ipAddress': ipAddress,
      'deviceInfo': deviceInfo,
      'userAgent': userAgent,
      'sessionId': sessionId,
    };
  }

  /// Get action description using the extension method
  String get actionDescription => actionType.description;

  /// Get severity level
  String get severity => actionType.severity;

  /// Check if this is a high-severity action
  bool get isHighSeverity => severity == 'high';

  /// Create a copy with updated fields
  AdminAuditLog copyWith({
    String? id,
    String? adminId,
    String? adminEmail,
    AdminActionType? actionType,
    String? targetUserId,
    String? targetUserEmail,
    String? reason,
    Map<String, dynamic>? metadata,
    DateTime? timestamp,
    String? ipAddress,
    String? deviceInfo,
    String? userAgent,
    String? sessionId,
  }) {
    return AdminAuditLog(
      id: id ?? this.id,
      adminId: adminId ?? this.adminId,
      adminEmail: adminEmail ?? this.adminEmail,
      actionType: actionType ?? this.actionType,
      targetUserId: targetUserId ?? this.targetUserId,
      targetUserEmail: targetUserEmail ?? this.targetUserEmail,
      reason: reason ?? this.reason,
      metadata: metadata ?? this.metadata,
      timestamp: timestamp ?? this.timestamp,
      ipAddress: ipAddress ?? this.ipAddress,
      deviceInfo: deviceInfo ?? this.deviceInfo,
      userAgent: userAgent ?? this.userAgent,
      sessionId: sessionId ?? this.sessionId,
    );
  }
}

/// Statistics for admin dashboard
class AdminStats {
  final int totalUsers;
  final int totalCreators;
  final int verifiedCreators;
  final int blockedUsers;
  final int activeUsersToday;
  final int newUsersThisWeek;
  final int pendingVerifications;
  final int pendingReports;
  final int pendingAppeals;
  final int totalMarketplaceItems;
  final int totalTransactionsToday;
  final DateTime lastUpdated;

  AdminStats({
    required this.totalUsers,
    required this.totalCreators,
    required this.verifiedCreators,
    required this.blockedUsers,
    required this.activeUsersToday,
    required this.newUsersThisWeek,
    this.pendingVerifications = 0,
    this.pendingReports = 0,
    this.pendingAppeals = 0,
    this.totalMarketplaceItems = 0,
    this.totalTransactionsToday = 0,
    required this.lastUpdated,
  });

  factory AdminStats.empty() {
    return AdminStats(
      totalUsers: 0,
      totalCreators: 0,
      verifiedCreators: 0,
      blockedUsers: 0,
      activeUsersToday: 0,
      newUsersThisWeek: 0,
      pendingVerifications: 0,
      pendingReports: 0,
      pendingAppeals: 0,
      totalMarketplaceItems: 0,
      totalTransactionsToday: 0,
      lastUpdated: DateTime.now(),
    );
  }

  factory AdminStats.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AdminStats(
      totalUsers: data['totalUsers'] ?? 0,
      totalCreators: data['totalCreators'] ?? 0,
      verifiedCreators: data['verifiedCreators'] ?? 0,
      blockedUsers: data['blockedUsers'] ?? 0,
      activeUsersToday: data['activeUsersToday'] ?? 0,
      newUsersThisWeek: data['newUsersThisWeek'] ?? 0,
      pendingVerifications: data['pendingVerifications'] ?? 0,
      pendingReports: data['pendingReports'] ?? 0,
      pendingAppeals: data['pendingAppeals'] ?? 0,
      totalMarketplaceItems: data['totalMarketplaceItems'] ?? 0,
      totalTransactionsToday: data['totalTransactionsToday'] ?? 0,
      lastUpdated: data['lastUpdated'] != null
          ? (data['lastUpdated'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'totalUsers': totalUsers,
      'totalCreators': totalCreators,
      'verifiedCreators': verifiedCreators,
      'blockedUsers': blockedUsers,
      'activeUsersToday': activeUsersToday,
      'newUsersThisWeek': newUsersThisWeek,
      'pendingVerifications': pendingVerifications,
      'pendingReports': pendingReports,
      'pendingAppeals': pendingAppeals,
      'totalMarketplaceItems': totalMarketplaceItems,
      'totalTransactionsToday': totalTransactionsToday,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }

  /// Calculate user growth percentage
  double get userGrowthPercent {
    if (totalUsers == 0) return 0;
    return (newUsersThisWeek / totalUsers) * 100;
  }

  /// Check if there are pending items requiring attention
  bool get hasPendingItems =>
      pendingVerifications > 0 || pendingReports > 0 || pendingAppeals > 0;

  /// Total pending items
  int get totalPendingItems =>
      pendingVerifications + pendingReports + pendingAppeals;
}

/// User filter options for admin search
class UserSearchFilter {
  final String? searchQuery;
  final bool? isBlocked;
  final bool? isVerifiedCreator;
  final String? role;
  final DateTime? createdAfter;
  final DateTime? createdBefore;
  final String? sortBy; // 'createdAt', 'displayName', 'email'
  final bool sortDescending;
  final int limit;
  final DocumentSnapshot? startAfter;

  const UserSearchFilter({
    this.searchQuery,
    this.isBlocked,
    this.isVerifiedCreator,
    this.role,
    this.createdAfter,
    this.createdBefore,
    this.sortBy = 'createdAt',
    this.sortDescending = true,
    this.limit = 50,
    this.startAfter,
  });

  UserSearchFilter copyWith({
    String? searchQuery,
    bool? isBlocked,
    bool? isVerifiedCreator,
    String? role,
    DateTime? createdAfter,
    DateTime? createdBefore,
    String? sortBy,
    bool? sortDescending,
    int? limit,
    DocumentSnapshot? startAfter,
  }) {
    return UserSearchFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      isBlocked: isBlocked ?? this.isBlocked,
      isVerifiedCreator: isVerifiedCreator ?? this.isVerifiedCreator,
      role: role ?? this.role,
      createdAfter: createdAfter ?? this.createdAfter,
      createdBefore: createdBefore ?? this.createdBefore,
      sortBy: sortBy ?? this.sortBy,
      sortDescending: sortDescending ?? this.sortDescending,
      limit: limit ?? this.limit,
      startAfter: startAfter ?? this.startAfter,
    );
  }

  /// Check if any filters are applied
  bool get hasFilters =>
      searchQuery != null ||
      isBlocked != null ||
      isVerifiedCreator != null ||
      role != null ||
      createdAfter != null ||
      createdBefore != null;

  /// Clear all filters
  UserSearchFilter clear() {
    return const UserSearchFilter();
  }
}

/// Admin session info for security tracking
class AdminSession {
  final String sessionId;
  final String adminId;
  final String adminEmail;
  final DateTime loginTime;
  final DateTime? lastActivityTime;
  final String? ipAddress;
  final String? deviceInfo;
  final String? userAgent;
  final bool isActive;

  AdminSession({
    required this.sessionId,
    required this.adminId,
    required this.adminEmail,
    required this.loginTime,
    this.lastActivityTime,
    this.ipAddress,
    this.deviceInfo,
    this.userAgent,
    this.isActive = true,
  });

  factory AdminSession.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AdminSession(
      sessionId: doc.id,
      adminId: data['adminId'] ?? '',
      adminEmail: data['adminEmail'] ?? '',
      loginTime: data['loginTime'] != null
          ? (data['loginTime'] as Timestamp).toDate()
          : DateTime.now(),
      lastActivityTime: data['lastActivityTime'] != null
          ? (data['lastActivityTime'] as Timestamp).toDate()
          : null,
      ipAddress: data['ipAddress'],
      deviceInfo: data['deviceInfo'],
      userAgent: data['userAgent'],
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'adminId': adminId,
      'adminEmail': adminEmail,
      'loginTime': Timestamp.fromDate(loginTime),
      'lastActivityTime': lastActivityTime != null
          ? Timestamp.fromDate(lastActivityTime!)
          : null,
      'ipAddress': ipAddress,
      'deviceInfo': deviceInfo,
      'userAgent': userAgent,
      'isActive': isActive,
    };
  }

  /// Check if session is expired based on timeout
  bool isExpired(int timeoutMinutes) {
    final lastActivity = lastActivityTime ?? loginTime;
    final expiryTime = lastActivity.add(Duration(minutes: timeoutMinutes));
    return DateTime.now().isAfter(expiryTime);
  }

  /// Get session duration
  Duration get sessionDuration {
    final endTime = lastActivityTime ?? DateTime.now();
    return endTime.difference(loginTime);
  }
}
