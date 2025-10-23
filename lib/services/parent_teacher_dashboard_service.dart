import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import 'advanced_analytics_service.dart';
import 'advanced_reports_generation_service.dart';

/// Parent/Teacher dashboard service
/// Handles observer mode, progress sharing, and parent/teacher features
class ParentTeacherDashboardService {
  factory ParentTeacherDashboardService() => _instance;
  ParentTeacherDashboardService._internal();
  static final ParentTeacherDashboardService _instance =
      ParentTeacherDashboardService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AdvancedAnalyticsService _analyticsService = AdvancedAnalyticsService();
  final AdvancedReportsGenerationService _reportsService =
      AdvancedReportsGenerationService();

  bool _isInitialized = false;

  /// Initialize service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await _reportsService.initialize();

      _isInitialized = true;
      Logger.info('Parent/Teacher dashboard service initialized');
    } catch (e) {
      Logger.error('Error initializing parent/teacher dashboard service: $e');
      rethrow;
    }
  }

  /// Send observer invitation
  Future<void> sendObserverInvitation({
    required String studentId,
    required String observerEmail,
    required ObserverRole role,
    List<String>? permissions,
  }) async {
    try {
      Logger.info('Sending observer invitation to: $observerEmail');

      final invitationId =
          _firestore.collection('observer_invitations').doc().id;

      final invitation = ObserverInvitation(
        id: invitationId,
        studentId: studentId,
        observerEmail: observerEmail,
        role: role,
        permissions: permissions ?? _getDefaultPermissions(role),
        status: 'pending',
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(days: 7)),
      );

      await _firestore
          .collection('observer_invitations')
          .doc(invitationId)
          .set(invitation.toMap());

      // Send email invitation via Cloud Firestore trigger
      // This will be picked up by a Cloud Function to send actual email
      await _sendEmailInvitation(
        invitationId: invitationId,
        recipientEmail: observerEmail,
        studentId: studentId,
        role: role,
      );

      Logger.info('Observer invitation created: $invitationId');
    } catch (e) {
      Logger.error('Error sending observer invitation: $e');
      rethrow;
    }
  }

  /// Send email invitation
  /// Creates a mail task that will be processed by Cloud Functions
  Future<void> _sendEmailInvitation({
    required String invitationId,
    required String recipientEmail,
    required String studentId,
    required ObserverRole role,
  }) async {
    try {
      // Get student name for personalization
      final studentDoc =
          await _firestore.collection('users').doc(studentId).get();
      final studentName = studentDoc.data()?['name'] as String? ?? 'Student';

      // Create email task for Cloud Function to process
      // This collection should be monitored by a Cloud Function
      await _firestore.collection('mail').add({
        'to': [recipientEmail],
        'message': {
          'subject':
              'You\'ve been invited to observe $studentName\'s progress on FLAIRE',
          'text': '''
Hello!

You have been invited as a ${role.name} to observe $studentName's learning progress on the FLAIRE app.

Invitation ID: $invitationId

To accept this invitation:
1. Download the FLAIRE app
2. Create an account or sign in
3. Navigate to Settings > Observer Invitations
4. Enter the invitation code: $invitationId

This invitation will expire in 7 days.

Best regards,
The FLAIRE Team
''',
          'html': '''
<div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
  <h2 style="color: #6366f1;">You've Been Invited to Observe Student Progress</h2>
  <p>Hello!</p>
  <p>You have been invited as a <strong>${role.name}</strong> to observe <strong>$studentName's</strong> learning progress on the FLAIRE app.</p>
  
  <div style="background-color: #f3f4f6; padding: 15px; border-radius: 8px; margin: 20px 0;">
    <p style="margin: 0;"><strong>Invitation Code:</strong></p>
    <p style="font-size: 24px; font-weight: bold; color: #6366f1; margin: 10px 0;">$invitationId</p>
  </div>

  <h3>To accept this invitation:</h3>
  <ol>
    <li>Download the FLAIRE app</li>
    <li>Create an account or sign in</li>
    <li>Navigate to <strong>Settings > Observer Invitations</strong></li>
    <li>Enter the invitation code above</li>
  </ol>

  <p style="color: #ef4444; font-weight: bold;">⏰ This invitation will expire in 7 days.</p>

  <hr style="border: none; border-top: 1px solid #e5e7eb; margin: 30px 0;">
  <p style="color: #6b7280; font-size: 14px;">Best regards,<br>The FLAIRE Team</p>
</div>
''',
        },
        'template': {
          'name': 'observer_invitation',
          'data': {
            'invitationId': invitationId,
            'studentName': studentName,
            'role': role.name,
          },
        },
        'createdAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Email invitation queued for: $recipientEmail');
    } catch (e) {
      Logger.error('Error sending email invitation: $e');
      // Don't rethrow - invitation is still created even if email fails
      // Log the error but allow the process to continue
    }
  }

  /// Accept observer invitation
  Future<void> acceptObserverInvitation({
    required String invitationId,
    required String observerId,
  }) async {
    try {
      Logger.info('Accepting observer invitation: $invitationId');

      // Get invitation
      final invitationDoc = await _firestore
          .collection('observer_invitations')
          .doc(invitationId)
          .get();

      if (!invitationDoc.exists) {
        throw Exception('Invitation not found');
      }

      final invitation = ObserverInvitation.fromMap(invitationDoc.data()!);

      // Check if expired
      if (invitation.expiresAt != null &&
          DateTime.now().isAfter(invitation.expiresAt!)) {
        throw Exception('Invitation has expired');
      }

      // Create observer relationship
      await _createObserverRelationship(
        studentId: invitation.studentId,
        observerId: observerId,
        role: invitation.role,
        permissions: invitation.permissions,
      );

      // Update invitation status
      await _firestore
          .collection('observer_invitations')
          .doc(invitationId)
          .update({
        'status': 'accepted',
        'acceptedAt': FieldValue.serverTimestamp(),
        'observerId': observerId,
      });

      Logger.info('Observer invitation accepted');
    } catch (e) {
      Logger.error('Error accepting observer invitation: $e');
      rethrow;
    }
  }

  /// Create observer relationship
  Future<void> _createObserverRelationship({
    required String studentId,
    required String observerId,
    required ObserverRole role,
    required List<String> permissions,
  }) async {
    try {
      final relationshipId =
          _firestore.collection('observer_relationships').doc().id;

      final relationship = ObserverRelationship(
        id: relationshipId,
        studentId: studentId,
        observerId: observerId,
        role: role,
        permissions: permissions,
        active: true,
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection('observer_relationships')
          .doc(relationshipId)
          .set(relationship.toMap());

      Logger.info('Observer relationship created: $relationshipId');
    } catch (e) {
      Logger.error('Error creating observer relationship: $e');
      rethrow;
    }
  }

  /// Get student's observers
  Future<List<ObserverRelationship>> getStudentObservers(
      String studentId) async {
    try {
      final relationships = await _firestore
          .collection('observer_relationships')
          .where('studentId', isEqualTo: studentId)
          .where('active', isEqualTo: true)
          .get();

      return relationships.docs
          .map((doc) => ObserverRelationship.fromMap(doc.data()))
          .toList();
    } catch (e) {
      Logger.error('Error getting student observers: $e');
      return [];
    }
  }

  /// Get observer's students
  Future<List<ObserverRelationship>> getObserverStudents(
      String observerId) async {
    try {
      final relationships = await _firestore
          .collection('observer_relationships')
          .where('observerId', isEqualTo: observerId)
          .where('active', isEqualTo: true)
          .get();

      return relationships.docs
          .map((doc) => ObserverRelationship.fromMap(doc.data()))
          .toList();
    } catch (e) {
      Logger.error('Error getting observer students: $e');
      return [];
    }
  }

  /// Get observer dashboard data
  Future<Map<String, dynamic>> getObserverDashboardData({
    required String observerId,
    required String studentId,
  }) async {
    try {
      Logger.info('Getting observer dashboard data');

      // Verify observer has access
      final hasAccess = await _verifyObserverAccess(observerId, studentId);
      if (!hasAccess) {
        throw Exception('Observer does not have access to this student');
      }

      // Get permissions
      final permissions = await _getObserverPermissions(observerId, studentId);

      // Collect allowed data
      final data = <String, dynamic>{
        'studentId': studentId,
        'observerId': observerId,
        'permissions': permissions,
      };

      if (permissions.contains('view_progress')) {
        data['progress'] = await _getProgressData(studentId);
      }

      if (permissions.contains('view_analytics')) {
        data['analytics'] = await _getAnalyticsData(studentId);
      }

      if (permissions.contains('view_achievements')) {
        data['achievements'] = await _getAchievementsData(studentId);
      }

      if (permissions.contains('view_study_time')) {
        data['studyTime'] = await _getStudyTimeData(studentId);
      }

      if (permissions.contains('view_performance')) {
        data['performance'] = await _getPerformanceData(studentId);
      }

      Logger.info('Observer dashboard data retrieved');
      return data;
    } catch (e) {
      Logger.error('Error getting observer dashboard data: $e');
      rethrow;
    }
  }

  /// Verify observer access
  Future<bool> _verifyObserverAccess(
      String observerId, String studentId) async {
    try {
      final relationships = await _firestore
          .collection('observer_relationships')
          .where('studentId', isEqualTo: studentId)
          .where('observerId', isEqualTo: observerId)
          .where('active', isEqualTo: true)
          .limit(1)
          .get();

      return relationships.docs.isNotEmpty;
    } catch (e) {
      Logger.error('Error verifying observer access: $e');
      return false;
    }
  }

  /// Get observer permissions
  Future<List<String>> _getObserverPermissions(
    String observerId,
    String studentId,
  ) async {
    try {
      final relationships = await _firestore
          .collection('observer_relationships')
          .where('studentId', isEqualTo: studentId)
          .where('observerId', isEqualTo: observerId)
          .where('active', isEqualTo: true)
          .limit(1)
          .get();

      if (relationships.docs.isEmpty) return [];

      final relationship = ObserverRelationship.fromMap(
        relationships.docs.first.data(),
      );

      return relationship.permissions;
    } catch (e) {
      Logger.error('Error getting observer permissions: $e');
      return [];
    }
  }

  /// Get progress data
  Future<Map<String, dynamic>> _getProgressData(String studentId) async {
    try {
      // Get recent study sessions
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));
      final sessions = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: studentId)
          .where('startTime',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .get();

      // Get goals
      final goals = await _firestore
          .collection('goals')
          .where('userId', isEqualTo: studentId)
          .where('status', isEqualTo: 'active')
          .get();

      return {
        'recentSessions': sessions.docs.length,
        'activeGoals': goals.docs.length,
        'weeklyStudyDays': _calculateStudyDays(sessions.docs),
      };
    } catch (e) {
      Logger.error('Error getting progress data: $e');
      return {};
    }
  }

  /// Get analytics data
  Future<Map<String, dynamic>> _getAnalyticsData(String studentId) async {
    try {
      final metrics = await _analyticsService.getDetailedPerformanceMetrics(
        userId: studentId,
      );

      return {
        'overallAccuracy': metrics['overallAccuracy'],
        'totalStudyTime': metrics['totalStudyTime'],
        'strongestSubjects': metrics['topPerformingSubjects'],
        'weakestSubjects': metrics['improvementAreas'],
      };
    } catch (e) {
      Logger.error('Error getting analytics data: $e');
      return {};
    }
  }

  /// Get achievements data
  Future<List<Map<String, dynamic>>> _getAchievementsData(
      String studentId) async {
    try {
      final achievements = await _firestore
          .collection('achievements')
          .where('userId', isEqualTo: studentId)
          .orderBy('earnedAt', descending: true)
          .limit(10)
          .get();

      return achievements.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      Logger.error('Error getting achievements data: $e');
      return [];
    }
  }

  /// Get study time data
  Future<Map<String, dynamic>> _getStudyTimeData(String studentId) async {
    try {
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));
      final sessions = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: studentId)
          .where('startTime',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .get();

      var totalMinutes = 0;
      for (final doc in sessions.docs) {
        totalMinutes += (doc.data()['durationMinutes'] as num? ?? 0).toInt();
      }

      return {
        'weeklyTotal': totalMinutes,
        'dailyAverage': totalMinutes / 7,
        'sessionCount': sessions.docs.length,
      };
    } catch (e) {
      Logger.error('Error getting study time data: $e');
      return {};
    }
  }

  /// Get performance data
  Future<Map<String, dynamic>> _getPerformanceData(String studentId) async {
    try {
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));
      final sessions = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: studentId)
          .where('startTime',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .get();

      var totalAccuracy = 0.0;
      var count = 0;

      for (final doc in sessions.docs) {
        final score = doc.data()['performanceScore'] as num? ?? 0;
        totalAccuracy += score.toDouble();
        count++;
      }

      final currentWeekAccuracy = count > 0 ? totalAccuracy / count : 0.0;

      // Calculate trend by comparing with previous week
      final trend = await _calculateTrend(studentId, currentWeekAccuracy);

      return {
        'weeklyAccuracy': currentWeekAccuracy,
        'sessionCount': count,
        'trend': trend,
      };
    } catch (e) {
      Logger.error('Error getting performance data: $e');
      return {};
    }
  }

  /// Calculate performance trend
  Future<String> _calculateTrend(
      String studentId, double currentWeekAccuracy) async {
    try {
      // Get previous week's data (8-14 days ago)
      final twoWeeksAgo = DateTime.now().subtract(const Duration(days: 14));
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));

      final previousWeekSessions = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: studentId)
          .where('startTime',
              isGreaterThanOrEqualTo: Timestamp.fromDate(twoWeeksAgo))
          .where('startTime', isLessThan: Timestamp.fromDate(weekAgo))
          .get();

      if (previousWeekSessions.docs.isEmpty) {
        return 'stable'; // Not enough data to determine trend
      }

      var previousTotalAccuracy = 0.0;
      var previousCount = 0;

      for (final doc in previousWeekSessions.docs) {
        final score = doc.data()['performanceScore'] as num? ?? 0;
        previousTotalAccuracy += score.toDouble();
        previousCount++;
      }

      final previousWeekAccuracy =
          previousCount > 0 ? previousTotalAccuracy / previousCount : 0.0;

      // Calculate percentage change
      if (previousWeekAccuracy == 0) {
        return currentWeekAccuracy > 0 ? 'improving' : 'stable';
      }

      final percentageChange = ((currentWeekAccuracy - previousWeekAccuracy) /
              previousWeekAccuracy) *
          100;

      // Determine trend based on percentage change
      // > 5% improvement = 'improving'
      // < -5% decline = 'declining'
      // Otherwise = 'stable'
      if (percentageChange > 5.0) {
        return 'improving';
      } else if (percentageChange < -5.0) {
        return 'declining';
      } else {
        return 'stable';
      }
    } catch (e) {
      Logger.error('Error calculating trend: $e');
      return 'stable'; // Default to stable on error
    }
  }

  /// Calculate study days
  int _calculateStudyDays(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> sessions) {
    final studyDates = <String>{};

    for (final doc in sessions) {
      final startTime = (doc.data()['startTime'] as Timestamp?)?.toDate();
      if (startTime != null) {
        studyDates.add('${startTime.year}-${startTime.month}-${startTime.day}');
      }
    }

    return studyDates.length;
  }

  /// Update observer permissions
  Future<void> updateObserverPermissions({
    required String relationshipId,
    required List<String> permissions,
  }) async {
    try {
      await _firestore
          .collection('observer_relationships')
          .doc(relationshipId)
          .update({'permissions': permissions});

      Logger.info('Observer permissions updated');
    } catch (e) {
      Logger.error('Error updating observer permissions: $e');
      rethrow;
    }
  }

  /// Remove observer
  Future<void> removeObserver(String relationshipId) async {
    try {
      await _firestore
          .collection('observer_relationships')
          .doc(relationshipId)
          .update({'active': false});

      Logger.info('Observer removed');
    } catch (e) {
      Logger.error('Error removing observer: $e');
      rethrow;
    }
  }

  /// Get default permissions for role
  List<String> _getDefaultPermissions(ObserverRole role) {
    switch (role) {
      case ObserverRole.parent:
        return [
          'view_progress',
          'view_analytics',
          'view_achievements',
          'view_study_time',
          'view_performance',
          'view_goals',
          'receive_notifications',
        ];
      case ObserverRole.teacher:
        return [
          'view_progress',
          'view_analytics',
          'view_performance',
          'view_study_time',
          'view_subjects',
          'receive_notifications',
        ];
      case ObserverRole.mentor:
        return [
          'view_progress',
          'view_goals',
          'view_achievements',
          'receive_notifications',
        ];
    }
  }

  /// Share report with observer
  Future<void> shareReportWithObserver({
    required String reportId,
    required String observerId,
  }) async {
    try {
      await _firestore.collection('shared_reports').add({
        'reportId': reportId,
        'observerId': observerId,
        'sharedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Report shared with observer');
    } catch (e) {
      Logger.error('Error sharing report: $e');
      rethrow;
    }
  }

  /// Get activity feed for observer
  Future<List<Map<String, dynamic>>> getObserverActivityFeed({
    required String observerId,
    required String studentId,
    int limit = 20,
  }) async {
    try {
      // Verify access
      final hasAccess = await _verifyObserverAccess(observerId, studentId);
      if (!hasAccess) {
        throw Exception('Observer does not have access to this student');
      }

      final activities = <Map<String, dynamic>>[];

      // Get recent achievements
      final achievements = await _firestore
          .collection('achievements')
          .where('userId', isEqualTo: studentId)
          .orderBy('earnedAt', descending: true)
          .limit(5)
          .get();

      for (final doc in achievements.docs) {
        activities.add({
          'type': 'achievement',
          'data': doc.data(),
          'timestamp': doc.data()['earnedAt'],
        });
      }

      // Get recent sessions
      final sessions = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: studentId)
          .orderBy('startTime', descending: true)
          .limit(5)
          .get();

      for (final doc in sessions.docs) {
        activities.add({
          'type': 'study_session',
          'data': doc.data(),
          'timestamp': doc.data()['startTime'],
        });
      }

      // Sort by timestamp
      activities.sort((a, b) {
        final aTime = (a['timestamp'] as Timestamp).millisecondsSinceEpoch;
        final bTime = (b['timestamp'] as Timestamp).millisecondsSinceEpoch;
        return bTime.compareTo(aTime);
      });

      return activities.take(limit).toList();
    } catch (e) {
      Logger.error('Error getting observer activity feed: $e');
      return [];
    }
  }
}

/// Observer role enum
enum ObserverRole {
  parent,
  teacher,
  mentor,
}

/// Observer invitation model
class ObserverInvitation {
  final String id;
  final String studentId;
  final String observerEmail;
  final ObserverRole role;
  final List<String> permissions;
  final String status; // 'pending', 'accepted', 'declined', 'expired'
  final DateTime createdAt;
  final DateTime? expiresAt;

  ObserverInvitation({
    required this.id,
    required this.studentId,
    required this.observerEmail,
    required this.role,
    required this.permissions,
    required this.status,
    required this.createdAt,
    this.expiresAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'observerEmail': observerEmail,
      'role': role.name,
      'permissions': permissions,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'expiresAt': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
    };
  }

  factory ObserverInvitation.fromMap(Map<String, dynamic> map) {
    return ObserverInvitation(
      id: map['id'] as String? ?? '',
      studentId: map['studentId'] as String,
      observerEmail: map['observerEmail'] as String,
      role: ObserverRole.values.firstWhere(
        (e) => e.name == map['role'],
        orElse: () => ObserverRole.parent,
      ),
      permissions: List<String>.from(map['permissions'] as List),
      status: map['status'] as String,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      expiresAt: (map['expiresAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// Observer relationship model
class ObserverRelationship {
  final String id;
  final String studentId;
  final String observerId;
  final ObserverRole role;
  final List<String> permissions;
  final bool active;
  final DateTime createdAt;

  ObserverRelationship({
    required this.id,
    required this.studentId,
    required this.observerId,
    required this.role,
    required this.permissions,
    required this.active,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'observerId': observerId,
      'role': role.name,
      'permissions': permissions,
      'active': active,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory ObserverRelationship.fromMap(Map<String, dynamic> map) {
    return ObserverRelationship(
      id: map['id'] as String? ?? '',
      studentId: map['studentId'] as String,
      observerId: map['observerId'] as String,
      role: ObserverRole.values.firstWhere(
        (e) => e.name == map['role'],
        orElse: () => ObserverRole.parent,
      ),
      permissions: List<String>.from(map['permissions'] as List),
      active: map['active'] as bool,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
    );
  }
}
