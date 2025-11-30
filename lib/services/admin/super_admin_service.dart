import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import '../../models/user.dart';
import '../../models/admin/super_admin.dart';
import '../../utils/logger.dart';
import '../app_sound_notification_service.dart';

/// 🔐 Super Admin Service - Production Ready
/// Handles all admin operations with full security, audit logging, and session management
class SuperAdminService {
  // Singleton pattern
  static final SuperAdminService _instance = SuperAdminService._internal();
  factory SuperAdminService() => _instance;
  SuperAdminService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  // Current admin session
  AdminSession? _currentSession;
  String? _currentSessionId;

  // Collection references
  CollectionReference get _usersCollection => _firestore.collection('users');
  CollectionReference get _auditLogsCollection =>
      _firestore.collection('admin_audit_logs');
  CollectionReference get _adminSessionsCollection =>
      _firestore.collection('admin_sessions');
  CollectionReference get _loginAttemptsCollection =>
      _firestore.collection('admin_login_attempts');
  CollectionReference get _verificationRequestsCollection =>
      _firestore.collection('verification_requests');
  CollectionReference get _reportsCollection =>
      _firestore.collection('content_reports');
  CollectionReference get _appealsCollection =>
      _firestore.collection('ban_appeals');

  // ============================================================================
  // SESSION MANAGEMENT
  // ============================================================================

  /// Get current admin session
  AdminSession? get currentSession => _currentSession;

  /// Check if admin is currently logged in with valid session
  bool get isSessionActive {
    if (_currentSession == null) return false;
    return !_currentSession!.isExpired(SuperAdminConfig.sessionTimeoutMinutes);
  }

  /// Start admin session after successful login
  Future<AdminSession?> startSession({
    required String adminId,
    required String adminEmail,
    String? ipAddress,
  }) async {
    try {
      // Validate admin authorization
      if (!SuperAdminConfig.isAuthorized(adminEmail)) {
        Logger.warning('Unauthorized admin login attempt: $adminEmail');
        await _logFailedLoginAttempt(
            adminEmail, ipAddress, 'Unauthorized email');
        return null;
      }

      // Check IP whitelist if configured
      if (ipAddress != null && !SuperAdminConfig.isIPWhitelisted(ipAddress)) {
        Logger.warning('Admin login blocked: IP not whitelisted: $ipAddress');
        await _logFailedLoginAttempt(
            adminEmail, ipAddress, 'IP not whitelisted');
        return null;
      }

      // Check for account lockout
      if (await _isAccountLocked(adminEmail)) {
        Logger.warning('Admin account is locked: $adminEmail');
        return null;
      }

      // Get device info
      final deviceInfo = await _getDeviceInfo();

      // Create session
      final sessionRef = _adminSessionsCollection.doc();
      final session = AdminSession(
        sessionId: sessionRef.id,
        adminId: adminId,
        adminEmail: adminEmail,
        loginTime: DateTime.now(),
        lastActivityTime: DateTime.now(),
        ipAddress: ipAddress,
        deviceInfo: deviceInfo['device'],
        userAgent: deviceInfo['userAgent'],
        isActive: true,
      );

      await sessionRef.set(session.toFirestore());

      _currentSession = session;
      _currentSessionId = sessionRef.id;

      // Clear failed login attempts on successful login
      await _clearFailedLoginAttempts(adminEmail);

      // Log successful login
      await logAdminAction(
        adminId: adminId,
        adminEmail: adminEmail,
        actionType: AdminActionType.login,
        metadata: {
          'sessionId': sessionRef.id,
          'ipAddress': ipAddress,
          'deviceInfo': deviceInfo,
        },
      );

      Logger.info('Admin session started: $adminEmail');
      return session;
    } catch (e) {
      Logger.error('Error starting admin session: $e');
      return null;
    }
  }

  /// Update session activity (call on each admin action)
  Future<void> updateSessionActivity() async {
    if (_currentSessionId == null) return;

    try {
      await _adminSessionsCollection.doc(_currentSessionId).update({
        'lastActivityTime': FieldValue.serverTimestamp(),
      });

      if (_currentSession != null) {
        _currentSession = AdminSession(
          sessionId: _currentSession!.sessionId,
          adminId: _currentSession!.adminId,
          adminEmail: _currentSession!.adminEmail,
          loginTime: _currentSession!.loginTime,
          lastActivityTime: DateTime.now(),
          ipAddress: _currentSession!.ipAddress,
          deviceInfo: _currentSession!.deviceInfo,
          userAgent: _currentSession!.userAgent,
          isActive: true,
        );
      }
    } catch (e) {
      Logger.error('Error updating session activity: $e');
    }
  }

  /// End admin session (logout)
  Future<void> endSession() async {
    if (_currentSessionId == null || _currentSession == null) return;

    try {
      await _adminSessionsCollection.doc(_currentSessionId).update({
        'isActive': false,
        'logoutTime': FieldValue.serverTimestamp(),
      });

      await logAdminAction(
        adminId: _currentSession!.adminId,
        adminEmail: _currentSession!.adminEmail,
        actionType: AdminActionType.logout,
        metadata: {
          'sessionId': _currentSessionId,
          'sessionDuration': _currentSession!.sessionDuration.inMinutes,
        },
      );

      Logger.info('Admin session ended: ${_currentSession!.adminEmail}');

      _currentSession = null;
      _currentSessionId = null;
    } catch (e) {
      Logger.error('Error ending admin session: $e');
    }
  }

  /// Force logout all sessions for an admin
  Future<void> forceLogoutAllSessions(String adminEmail) async {
    try {
      final sessions = await _adminSessionsCollection
          .where('adminEmail', isEqualTo: adminEmail)
          .where('isActive', isEqualTo: true)
          .get();

      final batch = _firestore.batch();
      for (final doc in sessions.docs) {
        batch.update(doc.reference, {
          'isActive': false,
          'forcedLogoutAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();

      Logger.info('Force logged out all sessions for: $adminEmail');
    } catch (e) {
      Logger.error('Error forcing logout: $e');
    }
  }

  // ============================================================================
  // LOGIN SECURITY
  // ============================================================================

  /// Log failed login attempt
  Future<void> _logFailedLoginAttempt(
    String email,
    String? ipAddress,
    String reason,
  ) async {
    try {
      await _loginAttemptsCollection.add({
        'email': email,
        'ipAddress': ipAddress,
        'reason': reason,
        'timestamp': FieldValue.serverTimestamp(),
        'success': false,
      });

      // Check if should lock account
      await _checkAndLockAccount(email);
    } catch (e) {
      Logger.error('Error logging failed login: $e');
    }
  }

  /// Check and lock account if too many failed attempts
  Future<void> _checkAndLockAccount(String email) async {
    try {
      final lockoutWindow = DateTime.now().subtract(
        Duration(minutes: SuperAdminConfig.lockoutDurationMinutes),
      );

      final failedAttempts = await _loginAttemptsCollection
          .where('email', isEqualTo: email)
          .where('success', isEqualTo: false)
          .where('timestamp',
              isGreaterThanOrEqualTo: Timestamp.fromDate(lockoutWindow))
          .count()
          .get();

      if ((failedAttempts.count ?? 0) >= SuperAdminConfig.maxLoginAttempts) {
        await _lockAccount(email);
      }
    } catch (e) {
      Logger.error('Error checking account lockout: $e');
    }
  }

  /// Lock admin account
  Future<void> _lockAccount(String email) async {
    try {
      await _firestore.collection('admin_lockouts').doc(email).set({
        'email': email,
        'lockedAt': FieldValue.serverTimestamp(),
        'unlockAt': Timestamp.fromDate(
          DateTime.now()
              .add(Duration(minutes: SuperAdminConfig.lockoutDurationMinutes)),
        ),
        'reason': 'Too many failed login attempts',
      });

      Logger.warning('Admin account locked: $email');
    } catch (e) {
      Logger.error('Error locking account: $e');
    }
  }

  /// Check if account is locked
  Future<bool> _isAccountLocked(String email) async {
    try {
      final lockout =
          await _firestore.collection('admin_lockouts').doc(email).get();

      if (!lockout.exists) return false;

      final data = lockout.data() as Map<String, dynamic>;
      final unlockAt = (data['unlockAt'] as Timestamp).toDate();

      if (DateTime.now().isAfter(unlockAt)) {
        // Lockout expired, remove it
        await lockout.reference.delete();
        return false;
      }

      return true;
    } catch (e) {
      Logger.error('Error checking account lockout: $e');
      return false;
    }
  }

  /// Clear failed login attempts after successful login
  Future<void> _clearFailedLoginAttempts(String email) async {
    try {
      final attempts = await _loginAttemptsCollection
          .where('email', isEqualTo: email)
          .where('success', isEqualTo: false)
          .get();

      final batch = _firestore.batch();
      for (final doc in attempts.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } catch (e) {
      Logger.error('Error clearing failed login attempts: $e');
    }
  }

  /// Get device info for session tracking
  Future<Map<String, String>> _getDeviceInfo() async {
    try {
      if (kIsWeb) {
        final webInfo = await _deviceInfo.webBrowserInfo;
        return {
          'device': 'Web - ${webInfo.browserName.name}',
          'userAgent': webInfo.userAgent ?? 'Unknown',
        };
      } else if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;
        return {
          'device': 'Android - ${androidInfo.model}',
          'userAgent': 'Android ${androidInfo.version.release}',
        };
      } else if (Platform.isIOS) {
        final iosInfo = await _deviceInfo.iosInfo;
        return {
          'device': 'iOS - ${iosInfo.model}',
          'userAgent': 'iOS ${iosInfo.systemVersion}',
        };
      }
    } catch (e) {
      Logger.error('Error getting device info: $e');
    }
    return {'device': 'Unknown', 'userAgent': 'Unknown'};
  }

  // ============================================================================
  // USER MANAGEMENT
  // ============================================================================

  /// Get all users with pagination and filtering
  Future<List<User>> getAllUsers({
    UserSearchFilter? filter,
  }) async {
    await updateSessionActivity();

    try {
      Query query = _usersCollection;
      final searchFilter = filter ?? const UserSearchFilter();

      // Apply filters
      if (searchFilter.isBlocked != null) {
        query = query.where('isBlocked', isEqualTo: searchFilter.isBlocked);
      }

      if (searchFilter.isVerifiedCreator != null) {
        query = query.where('isVerifiedCreator',
            isEqualTo: searchFilter.isVerifiedCreator);
      }

      if (searchFilter.role != null) {
        query = query.where('role', isEqualTo: searchFilter.role);
      }

      if (searchFilter.createdAfter != null) {
        query = query.where('createdAt',
            isGreaterThanOrEqualTo:
                Timestamp.fromDate(searchFilter.createdAfter!));
      }

      if (searchFilter.createdBefore != null) {
        query = query.where('createdAt',
            isLessThanOrEqualTo:
                Timestamp.fromDate(searchFilter.createdBefore!));
      }

      // Apply sorting
      query = query.orderBy(
        searchFilter.sortBy ?? 'createdAt',
        descending: searchFilter.sortDescending,
      );

      // Apply pagination
      if (searchFilter.startAfter != null) {
        query = query.startAfterDocument(searchFilter.startAfter!);
      }

      query = query.limit(searchFilter.limit);

      final snapshot = await query.get();

      List<User> users =
          snapshot.docs.map((doc) => User.fromFirestore(doc)).toList();

      // Apply text search filter (client-side for flexibility)
      if (searchFilter.searchQuery != null &&
          searchFilter.searchQuery!.isNotEmpty) {
        final searchLower = searchFilter.searchQuery!.toLowerCase();
        users = users.where((user) {
          return user.email.toLowerCase().contains(searchLower) ||
              user.displayName.toLowerCase().contains(searchLower) ||
              (user.username?.toLowerCase().contains(searchLower) ?? false);
        }).toList();
      }

      return users;
    } catch (e) {
      Logger.error('Error getting all users: $e');
      rethrow;
    }
  }

  /// Get user by ID
  Future<User?> getUserById(String userId) async {
    await updateSessionActivity();

    try {
      final doc = await _usersCollection.doc(userId).get();
      if (doc.exists) {
        return User.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      Logger.error('Error getting user by ID: $e');
      rethrow;
    }
  }

  /// Search users by email or display name
  Future<List<User>> searchUsers(String query,
      {String? adminId, String? adminEmail}) async {
    await updateSessionActivity();

    try {
      if (query.isEmpty) return [];

      final queryLower = query.toLowerCase();

      // Get users and filter client-side for flexible search
      // In production with large user base, use Algolia or similar
      final snapshot = await _usersCollection.limit(500).get();

      final results = snapshot.docs
          .map((doc) => User.fromFirestore(doc))
          .where((user) =>
              user.email.toLowerCase().contains(queryLower) ||
              user.displayName.toLowerCase().contains(queryLower) ||
              (user.username?.toLowerCase().contains(queryLower) ?? false))
          .toList();

      // Log search action
      if (adminId != null && adminEmail != null) {
        await logAdminAction(
          adminId: adminId,
          adminEmail: adminEmail,
          actionType: AdminActionType.searchUser,
          metadata: {
            'searchQuery': query,
            'resultsCount': results.length,
          },
        );
      }

      return results;
    } catch (e) {
      Logger.error('Error searching users: $e');
      rethrow;
    }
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
    await updateSessionActivity();

    try {
      // Validate session
      if (!isSessionActive) {
        Logger.warning('Attempted action with expired session');
        return false;
      }

      final batch = _firestore.batch();

      // Get user data first
      final userDoc = await _usersCollection.doc(userId).get();
      if (!userDoc.exists) {
        Logger.error('User not found: $userId');
        return false;
      }

      final userData = userDoc.data() as Map<String, dynamic>?;
      final userEmail = userData?['email'] ?? 'unknown';

      // Update user document
      batch.update(_usersCollection.doc(userId), {
        'isVerifiedCreator': true,
        'verifiedCreatorAt': FieldValue.serverTimestamp(),
        'verifiedCreatorBy': adminId,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Create audit log
      final auditLogRef = _auditLogsCollection.doc();
      batch.set(
          auditLogRef,
          AdminAuditLog(
            id: auditLogRef.id,
            adminId: adminId,
            adminEmail: adminEmail,
            actionType: AdminActionType.verifyCreator,
            targetUserId: userId,
            targetUserEmail: userEmail,
            reason: reason,
            timestamp: DateTime.now(),
            ipAddress: _currentSession?.ipAddress,
            deviceInfo: _currentSession?.deviceInfo,
            sessionId: _currentSessionId,
            metadata: {
              'previousStatus': userData?['isVerifiedCreator'] ?? false,
              'newStatus': true,
            },
          ).toFirestore());

      await batch.commit();

      // Send notification to user
      await AppSoundNotificationService.instance.onVerificationApproved(
        userId: userId,
      );

      Logger.info('Creator verified: $userId by admin $adminId');
      return true;
    } catch (e) {
      Logger.error('Error verifying creator: $e');
      return false;
    }
  }

  /// Unverify a creator
  Future<bool> unverifyCreator({
    required String userId,
    required String adminId,
    required String adminEmail,
    String? reason,
  }) async {
    await updateSessionActivity();

    try {
      if (!isSessionActive) return false;

      final batch = _firestore.batch();

      final userDoc = await _usersCollection.doc(userId).get();
      final userData = userDoc.data() as Map<String, dynamic>?;
      final userEmail = userData?['email'] ?? 'unknown';

      batch.update(_usersCollection.doc(userId), {
        'isVerifiedCreator': false,
        'verifiedCreatorAt': null,
        'verifiedCreatorBy': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final auditLogRef = _auditLogsCollection.doc();
      batch.set(
          auditLogRef,
          AdminAuditLog(
            id: auditLogRef.id,
            adminId: adminId,
            adminEmail: adminEmail,
            actionType: AdminActionType.unverifyCreator,
            targetUserId: userId,
            targetUserEmail: userEmail,
            reason: reason,
            timestamp: DateTime.now(),
            ipAddress: _currentSession?.ipAddress,
            sessionId: _currentSessionId,
            metadata: {
              'previousStatus': true,
              'newStatus': false,
            },
          ).toFirestore());

      await batch.commit();
      Logger.info('Creator unverified: $userId by admin $adminId');
      return true;
    } catch (e) {
      Logger.error('Error unverifying creator: $e');
      return false;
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
    await updateSessionActivity();

    try {
      if (!isSessionActive) return false;

      // Prevent blocking other admins
      final userDoc = await _usersCollection.doc(userId).get();
      final userData = userDoc.data() as Map<String, dynamic>?;
      final userEmail = userData?['email'] ?? '';

      if (SuperAdminConfig.isAuthorized(userEmail)) {
        Logger.warning('Cannot block another admin: $userEmail');
        return false;
      }

      final batch = _firestore.batch();

      batch.update(_usersCollection.doc(userId), {
        'isBlocked': true,
        'blockedAt': FieldValue.serverTimestamp(),
        'blockedReason': reason,
        'blockedBy': adminId,
        'isActive': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final auditLogRef = _auditLogsCollection.doc();
      batch.set(
          auditLogRef,
          AdminAuditLog(
            id: auditLogRef.id,
            adminId: adminId,
            adminEmail: adminEmail,
            actionType: AdminActionType.blockUser,
            targetUserId: userId,
            targetUserEmail: userEmail,
            reason: reason,
            timestamp: DateTime.now(),
            ipAddress: _currentSession?.ipAddress,
            sessionId: _currentSessionId,
            metadata: {
              'previousBlocked': userData?['isBlocked'] ?? false,
              'newBlocked': true,
            },
          ).toFirestore());

      await batch.commit();
      Logger.info('User blocked: $userId by admin $adminId. Reason: $reason');
      return true;
    } catch (e) {
      Logger.error('Error blocking user: $e');
      return false;
    }
  }

  /// Unblock a user
  Future<bool> unblockUser({
    required String userId,
    required String adminId,
    required String adminEmail,
    String? reason,
  }) async {
    await updateSessionActivity();

    try {
      if (!isSessionActive) return false;

      final batch = _firestore.batch();

      final userDoc = await _usersCollection.doc(userId).get();
      final userData = userDoc.data() as Map<String, dynamic>?;
      final userEmail = userData?['email'] ?? 'unknown';

      batch.update(_usersCollection.doc(userId), {
        'isBlocked': false,
        'blockedAt': null,
        'blockedReason': null,
        'blockedBy': null,
        'isActive': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      final auditLogRef = _auditLogsCollection.doc();
      batch.set(
          auditLogRef,
          AdminAuditLog(
            id: auditLogRef.id,
            adminId: adminId,
            adminEmail: adminEmail,
            actionType: AdminActionType.unblockUser,
            targetUserId: userId,
            targetUserEmail: userEmail,
            reason: reason ?? 'User unblocked',
            timestamp: DateTime.now(),
            ipAddress: _currentSession?.ipAddress,
            sessionId: _currentSessionId,
            metadata: {
              'previousBlocked': true,
              'newBlocked': false,
            },
          ).toFirestore());

      await batch.commit();
      Logger.info('User unblocked: $userId by admin $adminId');
      return true;
    } catch (e) {
      Logger.error('Error unblocking user: $e');
      return false;
    }
  }

  // ============================================================================
  // ADMIN STATISTICS
  // ============================================================================

  /// Get admin dashboard statistics
  Future<AdminStats> getAdminStats() async {
    await updateSessionActivity();

    try {
      // Get counts using aggregation queries
      final totalUsersQuery = await _usersCollection.count().get();
      final blockedUsersQuery = await _usersCollection
          .where('isBlocked', isEqualTo: true)
          .count()
          .get();
      final verifiedCreatorsQuery = await _usersCollection
          .where('isVerifiedCreator', isEqualTo: true)
          .count()
          .get();

      // Active users today (last 24 hours)
      final yesterday = DateTime.now().subtract(const Duration(hours: 24));
      final activeUsersQuery = await _usersCollection
          .where('lastLoginAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(yesterday))
          .count()
          .get();

      // New users this week
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));
      final newUsersQuery = await _usersCollection
          .where('createdAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .count()
          .get();

      // Pending verifications
      final pendingVerificationsQuery = await _verificationRequestsCollection
          .where('status', whereIn: ['pending', 'underReview'])
          .count()
          .get();

      // Pending reports
      final pendingReportsQuery = await _reportsCollection
          .where('status', isEqualTo: 'pending')
          .count()
          .get();

      // Pending appeals
      final pendingAppealsQuery = await _appealsCollection
          .where('status', isEqualTo: 'pending')
          .count()
          .get();

      // Marketplace items
      final marketplaceItemsQuery = await _firestore
          .collection('marketplace_items')
          .where('isPublished', isEqualTo: true)
          .count()
          .get();

      // Today's transactions
      final todayStart = DateTime(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day,
      );
      final todayTransactionsQuery = await _firestore
          .collection('lp_transactions')
          .where('createdAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart))
          .count()
          .get();

      return AdminStats(
        totalUsers: totalUsersQuery.count ?? 0,
        totalCreators: verifiedCreatorsQuery.count ?? 0,
        verifiedCreators: verifiedCreatorsQuery.count ?? 0,
        blockedUsers: blockedUsersQuery.count ?? 0,
        activeUsersToday: activeUsersQuery.count ?? 0,
        newUsersThisWeek: newUsersQuery.count ?? 0,
        pendingVerifications: pendingVerificationsQuery.count ?? 0,
        pendingReports: pendingReportsQuery.count ?? 0,
        pendingAppeals: pendingAppealsQuery.count ?? 0,
        totalMarketplaceItems: marketplaceItemsQuery.count ?? 0,
        totalTransactionsToday: todayTransactionsQuery.count ?? 0,
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error getting admin stats: $e');
      return AdminStats.empty();
    }
  }

  // ============================================================================
  // AUDIT LOGS
  // ============================================================================

  /// Get audit logs with pagination
  Future<List<AdminAuditLog>> getAuditLogs({
    int limit = 50,
    DocumentSnapshot? startAfter,
    AdminActionType? actionType,
    String? adminId,
    String? severity,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    await updateSessionActivity();

    try {
      Query query = _auditLogsCollection.orderBy('timestamp', descending: true);

      if (actionType != null) {
        query = query.where('actionType', isEqualTo: actionType.name);
      }

      if (adminId != null) {
        query = query.where('adminId', isEqualTo: adminId);
      }

      if (severity != null) {
        query = query.where('actionSeverity', isEqualTo: severity);
      }

      if (fromDate != null) {
        query = query.where('timestamp',
            isGreaterThanOrEqualTo: Timestamp.fromDate(fromDate));
      }

      if (toDate != null) {
        query = query.where('timestamp',
            isLessThanOrEqualTo: Timestamp.fromDate(toDate));
      }

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      query = query.limit(limit);

      final snapshot = await query.get();

      return snapshot.docs
          .map((doc) => AdminAuditLog.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting audit logs: $e');
      return [];
    }
  }

  /// Log an admin action
  Future<void> logAdminAction({
    required String adminId,
    required String adminEmail,
    required AdminActionType actionType,
    String targetUserId = '',
    String targetUserEmail = '',
    String? reason,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final auditLog = AdminAuditLog(
        id: '',
        adminId: adminId,
        adminEmail: adminEmail,
        actionType: actionType,
        targetUserId: targetUserId,
        targetUserEmail: targetUserEmail,
        reason: reason,
        metadata: metadata,
        timestamp: DateTime.now(),
        ipAddress: _currentSession?.ipAddress,
        deviceInfo: _currentSession?.deviceInfo,
        userAgent: _currentSession?.userAgent,
        sessionId: _currentSessionId,
      );

      await _auditLogsCollection.add(auditLog.toFirestore());

      // Log high-severity actions with extra detail
      if (actionType.severity == 'high') {
        Logger.warning(
          'HIGH SEVERITY ADMIN ACTION: ${actionType.description} '
          'by $adminEmail on $targetUserId',
        );
      }
    } catch (e) {
      Logger.error('Error logging admin action: $e');
    }
  }

  // ============================================================================
  // ADMIN VALIDATION
  // ============================================================================

  /// Check if email is authorized as super admin
  bool isAuthorizedAdmin(String email) {
    return SuperAdminConfig.isAuthorized(email);
  }

  /// Update user role to super admin if authorized
  Future<void> ensureSuperAdminRole(String userId, String email) async {
    if (isAuthorizedAdmin(email)) {
      try {
        await _usersCollection.doc(userId).update({
          'role': UserRole.superAdmin.toString().split('.').last,
          'permissions': SuperAdminConfig.permissions,
          'isSuperAdmin': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        Logger.info('Super admin role ensured for: $email');
      } catch (e) {
        Logger.error('Error ensuring super admin role: $e');
      }
    }
  }

  /// Get active admin sessions
  Future<List<AdminSession>> getActiveSessions() async {
    try {
      final snapshot = await _adminSessionsCollection
          .where('isActive', isEqualTo: true)
          .orderBy('loginTime', descending: true)
          .limit(50)
          .get();

      return snapshot.docs
          .map((doc) => AdminSession.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting active sessions: $e');
      return [];
    }
  }

  /// Export user data (GDPR compliance)
  Future<Map<String, dynamic>> exportUserData(String userId) async {
    await updateSessionActivity();

    try {
      final user = await getUserById(userId);
      if (user == null) return {};

      // Gather all user data from various collections
      final userData = user.toMap();

      // Add flashcards
      final flashcards = await _firestore
          .collection('users')
          .doc(userId)
          .collection('flashcard_decks')
          .get();
      userData['flashcardDecks'] =
          flashcards.docs.map((d) => d.data()).toList();

      // Add study sessions
      final sessions = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .limit(100)
          .get();
      userData['studySessions'] = sessions.docs.map((d) => d.data()).toList();

      // Add marketplace items
      final items = await _firestore
          .collection('marketplace_items')
          .where('creatorId', isEqualTo: userId)
          .get();
      userData['marketplaceItems'] = items.docs.map((d) => d.data()).toList();

      // Add transactions
      final transactions = await _firestore
          .collection('lp_transactions')
          .where('userId', isEqualTo: userId)
          .limit(100)
          .get();
      userData['transactions'] =
          transactions.docs.map((d) => d.data()).toList();

      // Log export action
      if (_currentSession != null) {
        await logAdminAction(
          adminId: _currentSession!.adminId,
          adminEmail: _currentSession!.adminEmail,
          actionType: AdminActionType.exportData,
          targetUserId: userId,
          targetUserEmail: user.email,
          metadata: {'exportType': 'full_user_data'},
        );
      }

      return userData;
    } catch (e) {
      Logger.error('Error exporting user data: $e');
      return {};
    }
  }
}
