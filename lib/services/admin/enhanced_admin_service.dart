import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// 📊 Enhanced Admin Analytics Service
/// Provides comprehensive analytics for the Super Admin dashboard
/// Tracks all app activity including users, content, battles, groups, marketplace

class EnhancedAdminService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// 📈 Get comprehensive app statistics
  Future<AppAnalytics> getAppAnalytics() async {
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final weekAgo = today.subtract(const Duration(days: 7));
      final monthAgo = today.subtract(const Duration(days: 30));

      // User stats
      final totalUsersSnap = await _firestore.collection('users').count().get();
      final activeToday = await _firestore
          .collection('users')
          .where('lastActive',
              isGreaterThanOrEqualTo: Timestamp.fromDate(today))
          .count()
          .get();
      final activeWeek = await _firestore
          .collection('users')
          .where('lastActive',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .count()
          .get();
      final activeMonth = await _firestore
          .collection('users')
          .where('lastActive',
              isGreaterThanOrEqualTo: Timestamp.fromDate(monthAgo))
          .count()
          .get();
      final newUsersToday = await _firestore
          .collection('users')
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(today))
          .count()
          .get();
      final newUsersWeek = await _firestore
          .collection('users')
          .where('createdAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .count()
          .get();

      // Content stats
      final totalNotes =
          await _firestore.collection('marketplace_notes').count().get();
      final totalFlashcards =
          await _firestore.collection('flashcard_decks').count().get();
      final totalQuizzes = await _firestore.collection('quizzes').count().get();
      final totalPodcasts =
          await _firestore.collection('podcasts').count().get();

      // Battle stats
      final totalBattles = await _firestore.collection('battles').count().get();
      final activeBattles = await _firestore
          .collection('battles')
          .where('status', isEqualTo: 'active')
          .count()
          .get();
      final battlesToday = await _firestore
          .collection('battles')
          .where('startedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(today))
          .count()
          .get();

      // Group stats
      final totalGroups =
          await _firestore.collection('study_groups').count().get();
      final activeGroups = await _firestore
          .collection('study_groups')
          .where('lastActivity',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .count()
          .get();
      final totalMessages =
          await _firestore.collectionGroup('messages').count().get();

      // Marketplace stats
      final totalTransactions =
          await _firestore.collection('marketplace_transactions').count().get();
      final transactionsToday = await _firestore
          .collection('marketplace_transactions')
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(today))
          .count()
          .get();

      // Calculate revenue (sum of all transaction amounts)
      final revenueSnap = await _firestore
          .collection('marketplace_transactions')
          .orderBy('createdAt', descending: true)
          .limit(1000)
          .get();
      int totalRevenue = 0;
      for (var doc in revenueSnap.docs) {
        totalRevenue += (doc.data()['amount'] ?? 0) as int;
      }

      // Verified creators
      final verifiedCreators = await _firestore
          .collection('users')
          .where('isVerifiedCreator', isEqualTo: true)
          .count()
          .get();

      // Blocked users
      final blockedUsers = await _firestore
          .collection('users')
          .where('isBlocked', isEqualTo: true)
          .count()
          .get();

      return AppAnalytics(
        // User metrics
        totalUsers: totalUsersSnap.count ?? 0,
        dailyActiveUsers: activeToday.count ?? 0,
        weeklyActiveUsers: activeWeek.count ?? 0,
        monthlyActiveUsers: activeMonth.count ?? 0,
        newUsersToday: newUsersToday.count ?? 0,
        newUsersThisWeek: newUsersWeek.count ?? 0,
        verifiedCreators: verifiedCreators.count ?? 0,
        blockedUsers: blockedUsers.count ?? 0,

        // Content metrics
        totalNotes: totalNotes.count ?? 0,
        totalFlashcards: totalFlashcards.count ?? 0,
        totalQuizzes: totalQuizzes.count ?? 0,
        totalPodcasts: totalPodcasts.count ?? 0,

        // Battle metrics
        totalBattles: totalBattles.count ?? 0,
        activeBattles: activeBattles.count ?? 0,
        battlesToday: battlesToday.count ?? 0,

        // Group metrics
        totalGroups: totalGroups.count ?? 0,
        activeGroups: activeGroups.count ?? 0,
        totalMessages: totalMessages.count ?? 0,

        // Marketplace metrics
        totalTransactions: totalTransactions.count ?? 0,
        transactionsToday: transactionsToday.count ?? 0,
        totalRevenueLP: totalRevenue,

        lastUpdated: now,
      );
    } catch (e) {
      debugPrint('Error fetching app analytics: $e');
      return AppAnalytics.empty();
    }
  }

  /// 🔴 Get real-time activity feed
  Stream<List<ActivityFeedItem>> getActivityFeed({int limit = 50}) {
    return _firestore
        .collection('admin_activity_feed')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ActivityFeedItem.fromMap(doc.data()))
            .toList());
  }

  /// 📝 Log activity to feed
  Future<void> logActivity(ActivityFeedItem item) async {
    try {
      await _firestore.collection('admin_activity_feed').add(item.toMap());
    } catch (e) {
      debugPrint('Error logging activity: $e');
    }
  }

  /// 🚨 Get reported content
  Future<List<ReportedContent>> getReportedContent({int limit = 50}) async {
    try {
      final snapshot = await _firestore
          .collection('reports')
          .where('status', isEqualTo: 'pending')
          .orderBy('reportedAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => ReportedContent.fromMap(doc.id, doc.data()))
          .toList();
    } catch (e) {
      debugPrint('Error fetching reported content: $e');
      return [];
    }
  }

  /// ✅ Resolve report
  Future<void> resolveReport(String reportId, ReportResolution resolution,
      String adminId, String? note) async {
    try {
      await _firestore.collection('reports').doc(reportId).update({
        'status': resolution.name,
        'resolvedAt': FieldValue.serverTimestamp(),
        'resolvedBy': adminId,
        'resolutionNote': note,
      });
    } catch (e) {
      debugPrint('Error resolving report: $e');
      rethrow;
    }
  }

  /// 🏆 Get top creators by sales
  Future<List<TopCreator>> getTopCreators({int limit = 10}) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('isVerifiedCreator', isEqualTo: true)
          .orderBy('totalSales', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return TopCreator(
          userId: doc.id,
          displayName: data['displayName'] ?? 'Unknown',
          avatarUrl: data['photoURL'],
          totalSales: data['totalSales'] ?? 0,
          totalRevenue: data['totalRevenue'] ?? 0,
          noteCount: data['noteCount'] ?? 0,
          avgRating: (data['avgRating'] ?? 0.0).toDouble(),
          isVerified: data['isVerifiedCreator'] ?? false,
        );
      }).toList();
    } catch (e) {
      debugPrint('Error fetching top creators: $e');
      return [];
    }
  }

  /// 📊 Get user growth data for charts
  Future<List<GrowthDataPoint>> getUserGrowthData({int days = 30}) async {
    try {
      final now = DateTime.now();
      final startDate = now.subtract(Duration(days: days));

      final List<GrowthDataPoint> dataPoints = [];

      for (int i = 0; i < days; i++) {
        final date = startDate.add(Duration(days: i));
        final nextDate = date.add(const Duration(days: 1));

        final count = await _firestore
            .collection('users')
            .where('createdAt',
                isGreaterThanOrEqualTo: Timestamp.fromDate(date))
            .where('createdAt', isLessThan: Timestamp.fromDate(nextDate))
            .count()
            .get();

        dataPoints.add(GrowthDataPoint(
          date: date,
          count: count.count ?? 0,
        ));
      }

      return dataPoints;
    } catch (e) {
      debugPrint('Error fetching growth data: $e');
      return [];
    }
  }

  /// 🎮 Get battle statistics
  Future<BattleStats> getBattleStats() async {
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final weekAgo = today.subtract(const Duration(days: 7));

      final totalBattles = await _firestore.collection('battles').count().get();
      final activeBattles = await _firestore
          .collection('battles')
          .where('status', isEqualTo: 'active')
          .count()
          .get();
      final completedToday = await _firestore
          .collection('battles')
          .where('completedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(today))
          .count()
          .get();
      final completedThisWeek = await _firestore
          .collection('battles')
          .where('completedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .count()
          .get();

      // Get average battle duration (from last 100 battles)
      final recentBattles = await _firestore
          .collection('battles')
          .where('status', isEqualTo: 'completed')
          .orderBy('completedAt', descending: true)
          .limit(100)
          .get();

      double avgDuration = 0;
      if (recentBattles.docs.isNotEmpty) {
        int totalDuration = 0;
        for (var doc in recentBattles.docs) {
          final data = doc.data();
          if (data['startedAt'] != null && data['completedAt'] != null) {
            final start = (data['startedAt'] as Timestamp).toDate();
            final end = (data['completedAt'] as Timestamp).toDate();
            totalDuration += end.difference(start).inMinutes;
          }
        }
        avgDuration = totalDuration / recentBattles.docs.length;
      }

      // Tournaments
      final totalTournaments =
          await _firestore.collection('tournaments').count().get();
      final activeTournaments = await _firestore
          .collection('tournaments')
          .where('status', isEqualTo: 'active')
          .count()
          .get();

      return BattleStats(
        totalBattles: totalBattles.count ?? 0,
        activeBattles: activeBattles.count ?? 0,
        completedToday: completedToday.count ?? 0,
        completedThisWeek: completedThisWeek.count ?? 0,
        avgDurationMinutes: avgDuration,
        totalTournaments: totalTournaments.count ?? 0,
        activeTournaments: activeTournaments.count ?? 0,
      );
    } catch (e) {
      debugPrint('Error fetching battle stats: $e');
      return BattleStats.empty();
    }
  }

  /// 💰 Get marketplace analytics
  Future<MarketplaceAnalytics> getMarketplaceAnalytics() async {
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final weekAgo = today.subtract(const Duration(days: 7));
      final monthAgo = today.subtract(const Duration(days: 30));

      // Total items
      final totalNotes =
          await _firestore.collection('marketplace_notes').count().get();
      final pendingNotes = await _firestore
          .collection('marketplace_notes')
          .where('status', isEqualTo: 'pending')
          .count()
          .get();

      // Transactions
      final totalTxns =
          await _firestore.collection('marketplace_transactions').count().get();
      final txnsToday = await _firestore
          .collection('marketplace_transactions')
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(today))
          .count()
          .get();
      final txnsWeek = await _firestore
          .collection('marketplace_transactions')
          .where('createdAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .count()
          .get();
      final txnsMonth = await _firestore
          .collection('marketplace_transactions')
          .where('createdAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(monthAgo))
          .count()
          .get();

      // Calculate revenue
      final revenueSnap = await _firestore
          .collection('marketplace_transactions')
          .orderBy('createdAt', descending: true)
          .get();

      int totalRevenue = 0;
      int revenueToday = 0;
      int revenueWeek = 0;
      int revenueMonth = 0;

      for (var doc in revenueSnap.docs) {
        final data = doc.data();
        final amount = (data['amount'] ?? 0) as int;
        totalRevenue += amount;

        final createdAt = data['createdAt'] != null
            ? (data['createdAt'] as Timestamp).toDate()
            : null;
        if (createdAt != null) {
          if (createdAt.isAfter(today)) revenueToday += amount;
          if (createdAt.isAfter(weekAgo)) revenueWeek += amount;
          if (createdAt.isAfter(monthAgo)) revenueMonth += amount;
        }
      }

      // Top selling items
      final topItems = await _firestore
          .collection('marketplace_notes')
          .orderBy('unlockCount', descending: true)
          .limit(5)
          .get();

      final topSellingItems = topItems.docs.map((doc) {
        final data = doc.data();
        return TopSellingItem(
          id: doc.id,
          title: data['title'] ?? 'Unknown',
          creatorName: data['creatorName'] ?? 'Unknown',
          sales: data['unlockCount'] ?? 0,
          revenue: data['totalRevenue'] ?? 0,
          price: data['priceLP'] ?? 0,
        );
      }).toList();

      return MarketplaceAnalytics(
        totalListings: totalNotes.count ?? 0,
        pendingApproval: pendingNotes.count ?? 0,
        totalTransactions: totalTxns.count ?? 0,
        transactionsToday: txnsToday.count ?? 0,
        transactionsThisWeek: txnsWeek.count ?? 0,
        transactionsThisMonth: txnsMonth.count ?? 0,
        totalRevenueLP: totalRevenue,
        revenueToday: revenueToday,
        revenueThisWeek: revenueWeek,
        revenueThisMonth: revenueMonth,
        topSellingItems: topSellingItems,
      );
    } catch (e) {
      debugPrint('Error fetching marketplace analytics: $e');
      return MarketplaceAnalytics.empty();
    }
  }

  /// 👥 Get group statistics
  Future<GroupStats> getGroupStats() async {
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final weekAgo = today.subtract(const Duration(days: 7));

      final totalGroups =
          await _firestore.collection('study_groups').count().get();
      final activeGroups = await _firestore
          .collection('study_groups')
          .where('lastActivity',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .count()
          .get();
      final newGroupsToday = await _firestore
          .collection('study_groups')
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(today))
          .count()
          .get();
      final totalMessages =
          await _firestore.collectionGroup('messages').count().get();

      // Get largest groups
      final largestGroups = await _firestore
          .collection('study_groups')
          .orderBy('memberCount', descending: true)
          .limit(5)
          .get();

      final topGroups = largestGroups.docs.map((doc) {
        final data = doc.data();
        return TopGroup(
          id: doc.id,
          name: data['name'] ?? 'Unknown',
          memberCount: data['memberCount'] ?? 0,
          messageCount: data['messageCount'] ?? 0,
          isActive: data['lastActivity'] != null &&
              (data['lastActivity'] as Timestamp).toDate().isAfter(weekAgo),
        );
      }).toList();

      return GroupStats(
        totalGroups: totalGroups.count ?? 0,
        activeGroups: activeGroups.count ?? 0,
        newGroupsToday: newGroupsToday.count ?? 0,
        totalMessages: totalMessages.count ?? 0,
        topGroups: topGroups,
      );
    } catch (e) {
      debugPrint('Error fetching group stats: $e');
      return GroupStats.empty();
    }
  }
}

// ============================================================================
// MODELS
// ============================================================================

/// Comprehensive app analytics
class AppAnalytics {
  // User metrics
  final int totalUsers;
  final int dailyActiveUsers;
  final int weeklyActiveUsers;
  final int monthlyActiveUsers;
  final int newUsersToday;
  final int newUsersThisWeek;
  final int verifiedCreators;
  final int blockedUsers;

  // Content metrics
  final int totalNotes;
  final int totalFlashcards;
  final int totalQuizzes;
  final int totalPodcasts;

  // Battle metrics
  final int totalBattles;
  final int activeBattles;
  final int battlesToday;

  // Group metrics
  final int totalGroups;
  final int activeGroups;
  final int totalMessages;

  // Marketplace metrics
  final int totalTransactions;
  final int transactionsToday;
  final int totalRevenueLP;

  final DateTime lastUpdated;

  AppAnalytics({
    required this.totalUsers,
    required this.dailyActiveUsers,
    required this.weeklyActiveUsers,
    required this.monthlyActiveUsers,
    required this.newUsersToday,
    required this.newUsersThisWeek,
    required this.verifiedCreators,
    required this.blockedUsers,
    required this.totalNotes,
    required this.totalFlashcards,
    required this.totalQuizzes,
    required this.totalPodcasts,
    required this.totalBattles,
    required this.activeBattles,
    required this.battlesToday,
    required this.totalGroups,
    required this.activeGroups,
    required this.totalMessages,
    required this.totalTransactions,
    required this.transactionsToday,
    required this.totalRevenueLP,
    required this.lastUpdated,
  });

  factory AppAnalytics.empty() => AppAnalytics(
        totalUsers: 0,
        dailyActiveUsers: 0,
        weeklyActiveUsers: 0,
        monthlyActiveUsers: 0,
        newUsersToday: 0,
        newUsersThisWeek: 0,
        verifiedCreators: 0,
        blockedUsers: 0,
        totalNotes: 0,
        totalFlashcards: 0,
        totalQuizzes: 0,
        totalPodcasts: 0,
        totalBattles: 0,
        activeBattles: 0,
        battlesToday: 0,
        totalGroups: 0,
        activeGroups: 0,
        totalMessages: 0,
        totalTransactions: 0,
        transactionsToday: 0,
        totalRevenueLP: 0,
        lastUpdated: DateTime.now(),
      );
}

/// Activity feed item
enum ActivityType {
  userRegistration,
  userVerified,
  userBlocked,
  contentCreated,
  contentReported,
  battleStarted,
  battleCompleted,
  tournamentCreated,
  groupCreated,
  marketplaceSale,
  systemAlert,
}

class ActivityFeedItem {
  final String id;
  final ActivityType type;
  final String title;
  final String description;
  final String? userId;
  final String? userName;
  final String? contentId;
  final DateTime timestamp;
  final Map<String, dynamic> metadata;

  ActivityFeedItem({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    this.userId,
    this.userName,
    this.contentId,
    required this.timestamp,
    this.metadata = const {},
  });

  factory ActivityFeedItem.fromMap(Map<String, dynamic> map) {
    return ActivityFeedItem(
      id: map['id'] ?? '',
      type: ActivityType.values.byName(map['type'] ?? 'systemAlert'),
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      userId: map['userId'],
      userName: map['userName'],
      contentId: map['contentId'],
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      metadata: map['metadata'] ?? {},
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.name,
      'title': title,
      'description': description,
      'userId': userId,
      'userName': userName,
      'contentId': contentId,
      'timestamp': Timestamp.fromDate(timestamp),
      'metadata': metadata,
    };
  }

  IconData get icon {
    switch (type) {
      case ActivityType.userRegistration:
        return Icons.person_add;
      case ActivityType.userVerified:
        return Icons.verified;
      case ActivityType.userBlocked:
        return Icons.block;
      case ActivityType.contentCreated:
        return Icons.create;
      case ActivityType.contentReported:
        return Icons.flag;
      case ActivityType.battleStarted:
        return Icons.sports_esports;
      case ActivityType.battleCompleted:
        return Icons.emoji_events;
      case ActivityType.tournamentCreated:
        return Icons.military_tech;
      case ActivityType.groupCreated:
        return Icons.group_add;
      case ActivityType.marketplaceSale:
        return Icons.shopping_cart;
      case ActivityType.systemAlert:
        return Icons.warning;
    }
  }

  Color get color {
    switch (type) {
      case ActivityType.userRegistration:
        return Colors.blue;
      case ActivityType.userVerified:
        return Colors.green;
      case ActivityType.userBlocked:
        return Colors.red;
      case ActivityType.contentCreated:
        return Colors.purple;
      case ActivityType.contentReported:
        return Colors.orange;
      case ActivityType.battleStarted:
        return Colors.cyan;
      case ActivityType.battleCompleted:
        return Colors.amber;
      case ActivityType.tournamentCreated:
        return Colors.deepOrange;
      case ActivityType.groupCreated:
        return Colors.teal;
      case ActivityType.marketplaceSale:
        return Colors.green;
      case ActivityType.systemAlert:
        return Colors.red;
    }
  }
}

/// Reported content
enum ReportType {
  inappropriate,
  spam,
  harassment,
  copyright,
  other,
}

enum ReportResolution {
  pending,
  resolved,
  dismissed,
  actionTaken,
}

class ReportedContent {
  final String id;
  final ReportType type;
  final String contentId;
  final String contentType; // 'note', 'message', 'user', 'group'
  final String reporterId;
  final String reporterName;
  final String reason;
  final DateTime reportedAt;
  final ReportResolution status;
  final String? resolvedBy;
  final DateTime? resolvedAt;
  final String? resolutionNote;

  ReportedContent({
    required this.id,
    required this.type,
    required this.contentId,
    required this.contentType,
    required this.reporterId,
    required this.reporterName,
    required this.reason,
    required this.reportedAt,
    required this.status,
    this.resolvedBy,
    this.resolvedAt,
    this.resolutionNote,
  });

  factory ReportedContent.fromMap(String id, Map<String, dynamic> map) {
    return ReportedContent(
      id: id,
      type: ReportType.values.byName(map['type'] ?? 'other'),
      contentId: map['contentId'] ?? '',
      contentType: map['contentType'] ?? 'unknown',
      reporterId: map['reporterId'] ?? '',
      reporterName: map['reporterName'] ?? 'Unknown',
      reason: map['reason'] ?? '',
      reportedAt: (map['reportedAt'] as Timestamp).toDate(),
      status: ReportResolution.values.byName(map['status'] ?? 'pending'),
      resolvedBy: map['resolvedBy'],
      resolvedAt: map['resolvedAt'] != null
          ? (map['resolvedAt'] as Timestamp).toDate()
          : null,
      resolutionNote: map['resolutionNote'],
    );
  }
}

/// Top creator stats
class TopCreator {
  final String userId;
  final String displayName;
  final String? avatarUrl;
  final int totalSales;
  final int totalRevenue;
  final int noteCount;
  final double avgRating;
  final bool isVerified;

  TopCreator({
    required this.userId,
    required this.displayName,
    this.avatarUrl,
    required this.totalSales,
    required this.totalRevenue,
    required this.noteCount,
    required this.avgRating,
    required this.isVerified,
  });
}

/// Growth data point for charts
class GrowthDataPoint {
  final DateTime date;
  final int count;

  GrowthDataPoint({required this.date, required this.count});
}

/// Battle statistics
class BattleStats {
  final int totalBattles;
  final int activeBattles;
  final int completedToday;
  final int completedThisWeek;
  final double avgDurationMinutes;
  final int totalTournaments;
  final int activeTournaments;

  BattleStats({
    required this.totalBattles,
    required this.activeBattles,
    required this.completedToday,
    required this.completedThisWeek,
    required this.avgDurationMinutes,
    required this.totalTournaments,
    required this.activeTournaments,
  });

  factory BattleStats.empty() => BattleStats(
        totalBattles: 0,
        activeBattles: 0,
        completedToday: 0,
        completedThisWeek: 0,
        avgDurationMinutes: 0,
        totalTournaments: 0,
        activeTournaments: 0,
      );
}

/// Marketplace analytics
class MarketplaceAnalytics {
  final int totalListings;
  final int pendingApproval;
  final int totalTransactions;
  final int transactionsToday;
  final int transactionsThisWeek;
  final int transactionsThisMonth;
  final int totalRevenueLP;
  final int revenueToday;
  final int revenueThisWeek;
  final int revenueThisMonth;
  final List<TopSellingItem> topSellingItems;

  MarketplaceAnalytics({
    required this.totalListings,
    required this.pendingApproval,
    required this.totalTransactions,
    required this.transactionsToday,
    required this.transactionsThisWeek,
    required this.transactionsThisMonth,
    required this.totalRevenueLP,
    required this.revenueToday,
    required this.revenueThisWeek,
    required this.revenueThisMonth,
    required this.topSellingItems,
  });

  factory MarketplaceAnalytics.empty() => MarketplaceAnalytics(
        totalListings: 0,
        pendingApproval: 0,
        totalTransactions: 0,
        transactionsToday: 0,
        transactionsThisWeek: 0,
        transactionsThisMonth: 0,
        totalRevenueLP: 0,
        revenueToday: 0,
        revenueThisWeek: 0,
        revenueThisMonth: 0,
        topSellingItems: [],
      );
}

/// Top selling item
class TopSellingItem {
  final String id;
  final String title;
  final String creatorName;
  final int sales;
  final int revenue;
  final int price;

  TopSellingItem({
    required this.id,
    required this.title,
    required this.creatorName,
    required this.sales,
    required this.revenue,
    required this.price,
  });
}

/// Group statistics
class GroupStats {
  final int totalGroups;
  final int activeGroups;
  final int newGroupsToday;
  final int totalMessages;
  final List<TopGroup> topGroups;

  GroupStats({
    required this.totalGroups,
    required this.activeGroups,
    required this.newGroupsToday,
    required this.totalMessages,
    required this.topGroups,
  });

  factory GroupStats.empty() => GroupStats(
        totalGroups: 0,
        activeGroups: 0,
        newGroupsToday: 0,
        totalMessages: 0,
        topGroups: [],
      );
}

/// Top group
class TopGroup {
  final String id;
  final String name;
  final int memberCount;
  final int messageCount;
  final bool isActive;

  TopGroup({
    required this.id,
    required this.name,
    required this.memberCount,
    required this.messageCount,
    required this.isActive,
  });
}
