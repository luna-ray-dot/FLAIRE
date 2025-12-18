import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import '../../services/notifications/notification_service.dart';
import '../../utils/pagination_helper.dart';
import '../../widgets/skeleton_loaders.dart';

/// Notification model for UI display
class NotificationItem {
  final String id;
  final String title;
  final String body;
  final NotificationType type;
  final DateTime timestamp;
  final bool isRead;
  final Map<String, dynamic>? data;

  const NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.timestamp,
    required this.isRead,
    this.data,
  });

  factory NotificationItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationItem(
      id: doc.id,
      title: data['title'] as String,
      body: data['body'] as String,
      type: NotificationType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => NotificationType.general,
      ),
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      isRead: data['isRead'] as bool? ?? false,
      data: data['data'] as Map<String, dynamic>?,
    );
  }
}

/// Main notification list screen with infinite scroll
class NotificationListScreen extends StatefulWidget {
  const NotificationListScreen({super.key});

  @override
  State<NotificationListScreen> createState() => _NotificationListScreenState();
}

class _NotificationListScreenState extends State<NotificationListScreen> {
  final _scrollController = ScrollController();
  final _notifications = <NotificationItem>[];
  DocumentSnapshot? _lastDocument;
  bool _hasMore = true;
  bool _loading = false;
  bool _initialLoad = true;
  Set<NotificationType> _filterTypes = {};

  late final String _userId;

  @override
  void initState() {
    super.initState();
    // Get userId from Firebase Auth
    final currentUser = firebase_auth.FirebaseAuth.instance.currentUser;
    _userId = currentUser?.uid ?? '';
    if (_userId.isNotEmpty) {
      _loadFirstPage();
    }
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.9) {
      _loadNextPage();
    }
  }

  Future<void> _loadFirstPage() async {
    if (_loading) return;

    setState(() => _loading = true);

    try {
      final result = await _getNotifications(pageSize: 20);

      if (mounted) {
        setState(() {
          _notifications.clear();
          _notifications.addAll(result.items);
          _lastDocument = result.lastDocument;
          _hasMore = result.hasMore;
          _loading = false;
          _initialLoad = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _initialLoad = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading notifications: $e')),
        );
      }
    }
  }

  Future<void> _loadNextPage() async {
    if (!_hasMore || _loading) return;

    setState(() => _loading = true);

    try {
      final result = await _getNotifications(
        pageSize: 20,
        lastDocument: _lastDocument,
      );

      if (mounted) {
        setState(() {
          _notifications.addAll(result.items);
          _lastDocument = result.lastDocument;
          _hasMore = result.hasMore;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading more: $e')),
        );
      }
    }
  }

  Future<PaginatedResult<NotificationItem>> _getNotifications({
    required int pageSize,
    DocumentSnapshot? lastDocument,
  }) async {
    final firestore = FirebaseFirestore.instance;

    Query query = firestore
        .collection('user_notifications')
        .where('userId', isEqualTo: _userId);

    // Apply type filter if set
    if (_filterTypes.isNotEmpty) {
      final typeNames = _filterTypes.map((t) => t.name).toList();
      query = query.where('type', whereIn: typeNames);
    }

    query = query.orderBy('timestamp', descending: true).limit(pageSize + 1);

    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }

    final snapshot = await query.get();

    if (snapshot.docs.isEmpty) {
      return PaginationHelper.empty();
    }

    final hasMore = snapshot.docs.length > pageSize;
    final docs = hasMore ? snapshot.docs.sublist(0, pageSize) : snapshot.docs;

    final items =
        docs.map((doc) => NotificationItem.fromFirestore(doc)).toList();

    return PaginatedResult<NotificationItem>(
      items: items,
      lastDocument: hasMore ? docs.last : null,
      hasMore: hasMore,
      totalFetched: items.length,
    );
  }

  Future<void> _markAsRead(String notificationId) async {
    final firestore = FirebaseFirestore.instance;

    await firestore
        .collection('user_notifications')
        .doc(notificationId)
        .update({'isRead': true});

    setState(() {
      final index = _notifications.indexWhere((n) => n.id == notificationId);
      if (index != -1) {
        _notifications[index] = NotificationItem(
          id: _notifications[index].id,
          title: _notifications[index].title,
          body: _notifications[index].body,
          type: _notifications[index].type,
          timestamp: _notifications[index].timestamp,
          isRead: true,
          data: _notifications[index].data,
        );
      }
    });
  }

  Future<void> _markAllAsRead() async {
    final firestore = FirebaseFirestore.instance;

    final batch = firestore.batch();
    for (final notification in _notifications.where((n) => !n.isRead)) {
      batch.update(
        firestore.collection('user_notifications').doc(notification.id),
        {'isRead': true},
      );
    }
    await batch.commit();

    setState(() {
      _notifications.clear();
    });
    _loadFirstPage();
  }

  Future<void> _refresh() async {
    _lastDocument = null;
    _hasMore = true;
    await _loadFirstPage();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          // Mark all as read button
          if (_notifications.any((n) => !n.isRead))
            IconButton(
              icon: const Icon(Icons.done_all),
              tooltip: 'Mark all as read',
              onPressed: _markAllAsRead,
            ),
          // Filter button
          IconButton(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter',
            onPressed: () => _showFilterDialog(),
          ),
        ],
      ),
      body: _initialLoad
          ? const ActivityFeedSkeleton(itemCount: 10)
          : _notifications.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.builder(
                    controller: _scrollController,
                    itemCount: _notifications.length + (_hasMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _notifications.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Center(
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }

                      final notification = _notifications[index];
                      return NotificationCard(
                        notification: notification,
                        onTap: () => _handleNotificationTap(notification),
                        onMarkAsRead: () => _markAsRead(notification.id),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_off_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No notifications yet',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w500,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'When you receive notifications, they\'ll appear here',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  void _handleNotificationTap(NotificationItem notification) {
    // Mark as read
    if (!notification.isRead) {
      _markAsRead(notification.id);
    }

    // Navigate based on notification type
    switch (notification.type) {
      // Group notifications
      case NotificationType.groupInvite:
      case NotificationType.groupJoined:
      case NotificationType.groupMemberJoined:
      case NotificationType.groupMemberLeft:
      case NotificationType.groupRoleChanged:
        _navigateToGroup(notification.data?['groupId']);
        break;

      case NotificationType.groupMessage:
      case NotificationType.groupMention:
        _navigateToGroupChat(
          notification.data?['groupId'],
          notification.data?['channelId'],
        );
        break;

      // Social notifications
      case NotificationType.friendRequest:
      case NotificationType.friendRequestAccepted:
        _navigateToFriends();
        break;

      // Battle notifications
      case NotificationType.battleInvite:
      case NotificationType.battleInviteAccepted:
      case NotificationType.battleStarted:
        _navigateToBattle(notification.data?['battleId']);
        break;

      case NotificationType.battleEnded:
      case NotificationType.battleWon:
      case NotificationType.battleLost:
      case NotificationType.battleTied:
        _navigateToBattleResults(notification.data?['battleId']);
        break;

      case NotificationType.battleRematchRequested:
        _navigateToBattleLobby(notification.data?['battleId']);
        break;

      // Tournament notifications
      case NotificationType.tournamentCreated:
      case NotificationType.tournamentStarting:
      case NotificationType.tournamentRoundStarted:
      case NotificationType.tournamentEliminated:
      case NotificationType.tournamentWon:
      case NotificationType.tournamentUpdate:
        _navigateToTournament(notification.data?['tournamentId']);
        break;

      // Marketplace notifications
      case NotificationType.itemPublished:
      case NotificationType.itemPurchased:
      case NotificationType.itemUnlocked:
      case NotificationType.itemComment:
      case NotificationType.itemRating:
      case NotificationType.itemVersionUpdate:
      case NotificationType.itemPriceChanged:
      case NotificationType.itemTrending:
        _navigateToMarketplaceItem(notification.data?['itemId']);
        break;

      case NotificationType.itemFollowed:
      case NotificationType.itemWishlisted:
      case NotificationType.creatorNewItem:
      case NotificationType.similarItemsAvailable:
        _navigateToMarketplace();
        break;

      // AI notifications
      case NotificationType.aiTutorReady:
      case NotificationType.aiInsightAvailable:
      case NotificationType.aiSuggestion:
      case NotificationType.aiImageGenerated:
      case NotificationType.aiVideoGenerated:
      case NotificationType.aiGenerationStarted:
      case NotificationType.aiGenerationError:
        _navigateToAITutor(notification.data?['sessionId']);
        break;

      // Study notifications
      case NotificationType.studySessionStarting:
      case NotificationType.studySessionReminder:
        _navigateToStudySession(notification.data?['sessionId']);
        break;

      case NotificationType.flashcardDue:
        _navigateToFlashcards(notification.data?['deckId']);
        break;

      case NotificationType.quizAvailable:
        _navigateToQuiz(notification.data?['quizId']);
        break;

      // Content notifications
      case NotificationType.documentShared:
        _navigateToDocument(notification.data?['documentId']);
        break;

      case NotificationType.pollCreated:
        _navigateToPoll(notification.data?['pollId']);
        break;

      case NotificationType.eventCreated:
      case NotificationType.eventReminder:
        _navigateToEvent(notification.data?['eventId']);
        break;

      // Gamification notifications
      case NotificationType.achievementUnlocked:
      case NotificationType.levelUp:
      case NotificationType.xpEarned:
      case NotificationType.xpMilestone:
      case NotificationType.badgeEarned:
      case NotificationType.rankUp:
        _navigateToProfile();
        break;

      case NotificationType.leaderboardUpdate:
        _navigateToLeaderboard();
        break;

      case NotificationType.streakAchieved:
      case NotificationType.streakAtRisk:
      case NotificationType.streakLost:
      case NotificationType.dailyRewardAvailable:
      case NotificationType.dailyRewardClaimed:
      case NotificationType.weeklyChallenge:
      case NotificationType.weeklyChallengeComplete:
      case NotificationType.questAssigned:
      case NotificationType.questProgress:
      case NotificationType.questCompleted:
      case NotificationType.seasonReward:
        _navigateToGamification();
        break;

      // System notifications
      case NotificationType.systemUpdate:
      case NotificationType.maintenanceScheduled:
      case NotificationType.securityAlert:
        _showNotificationDetails(notification);
        break;

      // Default
      default:
        _showNotificationDetails(notification);
    }
  }

  // Navigation helper methods
  void _navigateToGroup(String? groupId) {
    if (groupId == null) return;
    Navigator.pushNamed(context, '/groups/info', arguments: groupId);
  }

  void _navigateToGroupChat(String? groupId, String? channelId) {
    if (groupId == null) return;
    Navigator.pushNamed(
      context,
      '/groups/chat',
      arguments: {'groupId': groupId, 'channelId': channelId},
    );
  }

  void _navigateToFriends() {
    Navigator.pushNamed(context, '/social/friends');
  }

  void _navigateToBattle(String? battleId) {
    if (battleId == null) return;
    Navigator.pushNamed(context, '/battle/screen', arguments: battleId);
  }

  void _navigateToBattleResults(String? battleId) {
    if (battleId == null) return;
    Navigator.pushNamed(context, '/battle/results', arguments: battleId);
  }

  void _navigateToBattleLobby(String? battleId) {
    if (battleId == null) return;
    Navigator.pushNamed(context, '/battle/lobby', arguments: battleId);
  }

  void _navigateToTournament(String? tournamentId) {
    if (tournamentId == null) return;
    Navigator.pushNamed(context, '/tournament', arguments: tournamentId);
  }

  void _navigateToMarketplace() {
    Navigator.pushNamed(context, '/marketplace');
  }

  void _navigateToMarketplaceItem(String? itemId) {
    if (itemId == null) return;
    Navigator.pushNamed(context, '/marketplace/item', arguments: itemId);
  }

  void _navigateToAITutor(String? sessionId) {
    Navigator.pushNamed(
      context,
      '/ai_tutor',
      arguments: sessionId != null ? {'sessionId': sessionId} : null,
    );
  }

  void _navigateToStudySession(String? sessionId) {
    if (sessionId == null) return;
    Navigator.pushNamed(context, '/study/session', arguments: sessionId);
  }

  void _navigateToFlashcards(String? deckId) {
    Navigator.pushNamed(
      context,
      '/study/flashcards',
      arguments: deckId != null ? {'deckId': deckId} : null,
    );
  }

  void _navigateToQuiz(String? quizId) {
    if (quizId == null) return;
    Navigator.pushNamed(context, '/study/quiz', arguments: quizId);
  }

  void _navigateToDocument(String? documentId) {
    if (documentId == null) return;
    Navigator.pushNamed(context, '/documents/view', arguments: documentId);
  }

  void _navigateToPoll(String? pollId) {
    if (pollId == null) return;
    Navigator.pushNamed(context, '/poll', arguments: pollId);
  }

  void _navigateToEvent(String? eventId) {
    if (eventId == null) return;
    Navigator.pushNamed(context, '/events/detail', arguments: eventId);
  }

  void _navigateToProfile() {
    Navigator.pushNamed(context, '/profile');
  }

  void _navigateToLeaderboard() {
    Navigator.pushNamed(context, '/leaderboard');
  }

  void _navigateToGamification() {
    Navigator.pushNamed(context, '/gamification');
  }

  void _showNotificationDetails(NotificationItem notification) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(notification.title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(notification.body),
              if (notification.data != null &&
                  notification.data!.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                Text(
                  'Additional Information:',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 8),
                ...notification.data!.entries.map((entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '${entry.key}: ${entry.value}',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                    )),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // Filter dialog
  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => NotificationFilterDialog(
        onApplyFilter: (selectedTypes) {
          setState(() {
            _filterTypes = selectedTypes;
            _lastDocument = null;
            _hasMore = true;
          });
          _loadFirstPage();
        },
        currentFilters: _filterTypes,
      ),
    );
  }
}

/// Notification card widget
class NotificationCard extends StatelessWidget {
  final NotificationItem notification;
  final VoidCallback onTap;
  final VoidCallback onMarkAsRead;

  const NotificationCard({
    super.key,
    required this.notification,
    required this.onTap,
    required this.onMarkAsRead,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        color: Colors.green,
        child: const Icon(Icons.check, color: Colors.white),
      ),
      onDismissed: (_) => onMarkAsRead(),
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: notification.isRead
                ? Colors.transparent
                : Theme.of(context).primaryColor.withValues(alpha: 0.05),
            border: Border(
              bottom: BorderSide(
                color: Colors.grey[300]!,
                width: 0.5,
              ),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon
              _buildIcon(),
              const SizedBox(width: 12),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notification.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: notification.isRead
                            ? FontWeight.normal
                            : FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.body,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[700],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatTimestamp(notification.timestamp),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              // Unread indicator
              if (!notification.isRead) ...[
                const SizedBox(width: 8),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIcon() {
    IconData iconData;
    Color iconColor;

    switch (notification.type) {
      // Group notifications
      case NotificationType.groupInvite:
        iconData = Icons.group_add;
        iconColor = Colors.blue;
        break;
      case NotificationType.groupJoined:
      case NotificationType.groupMemberJoined:
        iconData = Icons.person_add_alt;
        iconColor = Colors.blue;
        break;
      case NotificationType.groupMemberLeft:
        iconData = Icons.person_remove;
        iconColor = Colors.grey;
        break;
      case NotificationType.groupRoleChanged:
        iconData = Icons.admin_panel_settings;
        iconColor = Colors.indigo;
        break;
      case NotificationType.groupMessage:
        iconData = Icons.chat_bubble;
        iconColor = Colors.green;
        break;
      case NotificationType.groupMention:
        iconData = Icons.alternate_email;
        iconColor = Colors.green;
        break;

      // Social notifications
      case NotificationType.friendRequest:
        iconData = Icons.person_add;
        iconColor = Colors.purple;
        break;
      case NotificationType.friendRequestAccepted:
        iconData = Icons.person_add_alt_1;
        iconColor = Colors.purple;
        break;

      // Battle notifications
      case NotificationType.battleInvite:
        iconData = Icons.sports_esports;
        iconColor = Colors.orange;
        break;
      case NotificationType.battleInviteAccepted:
        iconData = Icons.check_circle;
        iconColor = Colors.green;
        break;
      case NotificationType.battleInviteDeclined:
        iconData = Icons.cancel;
        iconColor = Colors.red;
        break;
      case NotificationType.battleStarted:
        iconData = Icons.play_circle;
        iconColor = Colors.orange;
        break;
      case NotificationType.battleEnded:
        iconData = Icons.flag;
        iconColor = Colors.grey;
        break;
      case NotificationType.battleWon:
        iconData = Icons.emoji_events;
        iconColor = Colors.amber;
        break;
      case NotificationType.battleLost:
        iconData = Icons.sentiment_dissatisfied;
        iconColor = Colors.grey;
        break;
      case NotificationType.battleTied:
        iconData = Icons.drag_handle;
        iconColor = Colors.blue;
        break;
      case NotificationType.battleRematchRequested:
        iconData = Icons.replay;
        iconColor = Colors.orange;
        break;

      // Tournament notifications
      case NotificationType.tournamentCreated:
      case NotificationType.tournamentStarting:
        iconData = Icons.military_tech;
        iconColor = Colors.deepOrange;
        break;
      case NotificationType.tournamentRoundStarted:
        iconData = Icons.timer;
        iconColor = Colors.deepOrange;
        break;
      case NotificationType.tournamentEliminated:
        iconData = Icons.remove_circle;
        iconColor = Colors.red;
        break;
      case NotificationType.tournamentWon:
        iconData = Icons.workspace_premium;
        iconColor = Colors.amber;
        break;
      case NotificationType.tournamentUpdate:
        iconData = Icons.update;
        iconColor = Colors.deepOrange;
        break;

      // Marketplace notifications
      case NotificationType.itemPublished:
        iconData = Icons.publish;
        iconColor = Colors.green;
        break;
      case NotificationType.itemPurchased:
        iconData = Icons.shopping_cart;
        iconColor = Colors.green;
        break;
      case NotificationType.itemUnlocked:
        iconData = Icons.lock_open;
        iconColor = Colors.green;
        break;
      case NotificationType.itemComment:
        iconData = Icons.comment;
        iconColor = Colors.blue;
        break;
      case NotificationType.itemRating:
        iconData = Icons.star_rate;
        iconColor = Colors.amber;
        break;
      case NotificationType.itemFollowed:
        iconData = Icons.bookmark_add;
        iconColor = Colors.pink;
        break;
      case NotificationType.itemWishlisted:
        iconData = Icons.favorite;
        iconColor = Colors.red;
        break;
      case NotificationType.itemVersionUpdate:
        iconData = Icons.system_update;
        iconColor = Colors.blue;
        break;
      case NotificationType.itemPriceChanged:
        iconData = Icons.price_change;
        iconColor = Colors.green;
        break;
      case NotificationType.creatorNewItem:
        iconData = Icons.new_releases;
        iconColor = Colors.purple;
        break;
      case NotificationType.revenueMilestone:
        iconData = Icons.attach_money;
        iconColor = Colors.green;
        break;
      case NotificationType.qualityScoreUpdated:
        iconData = Icons.grade;
        iconColor = Colors.blue;
        break;
      case NotificationType.itemModerated:
        iconData = Icons.gavel;
        iconColor = Colors.orange;
        break;
      case NotificationType.itemTrending:
        iconData = Icons.trending_up;
        iconColor = Colors.red;
        break;
      case NotificationType.similarItemsAvailable:
        iconData = Icons.compare_arrows;
        iconColor = Colors.blue;
        break;

      // AI notifications
      case NotificationType.aiTutorReady:
        iconData = Icons.psychology;
        iconColor = Colors.deepPurple;
        break;
      case NotificationType.aiInsightAvailable:
        iconData = Icons.lightbulb;
        iconColor = Colors.amber;
        break;
      case NotificationType.aiSuggestion:
        iconData = Icons.tips_and_updates;
        iconColor = Colors.deepPurple;
        break;
      case NotificationType.aiImageGenerated:
        iconData = Icons.image;
        iconColor = Colors.deepPurple;
        break;
      case NotificationType.aiVideoGenerated:
        iconData = Icons.video_library;
        iconColor = Colors.deepPurple;
        break;
      case NotificationType.aiGenerationStarted:
        iconData = Icons.hourglass_top;
        iconColor = Colors.grey;
        break;
      case NotificationType.aiGenerationError:
        iconData = Icons.error;
        iconColor = Colors.red;
        break;

      // Study notifications
      case NotificationType.studySessionStarting:
      case NotificationType.studySessionReminder:
        iconData = Icons.schedule;
        iconColor = Colors.teal;
        break;
      case NotificationType.flashcardDue:
        iconData = Icons.style;
        iconColor = Colors.teal;
        break;
      case NotificationType.quizAvailable:
        iconData = Icons.quiz;
        iconColor = Colors.teal;
        break;

      // Content notifications
      case NotificationType.documentShared:
        iconData = Icons.description;
        iconColor = Colors.blue;
        break;
      case NotificationType.pollCreated:
        iconData = Icons.poll;
        iconColor = Colors.indigo;
        break;
      case NotificationType.eventCreated:
      case NotificationType.eventReminder:
        iconData = Icons.event;
        iconColor = Colors.orange;
        break;

      // Gamification notifications
      case NotificationType.achievementUnlocked:
        iconData = Icons.emoji_events;
        iconColor = Colors.amber;
        break;
      case NotificationType.levelUp:
        iconData = Icons.arrow_upward;
        iconColor = Colors.green;
        break;
      case NotificationType.xpEarned:
      case NotificationType.xpMilestone:
        iconData = Icons.star;
        iconColor = Colors.yellow[700]!;
        break;
      case NotificationType.leaderboardUpdate:
        iconData = Icons.leaderboard;
        iconColor = Colors.blue;
        break;
      case NotificationType.streakAchieved:
        iconData = Icons.local_fire_department;
        iconColor = Colors.orange;
        break;
      case NotificationType.streakAtRisk:
        iconData = Icons.warning;
        iconColor = Colors.orange;
        break;
      case NotificationType.streakLost:
        iconData = Icons.fire_extinguisher;
        iconColor = Colors.grey;
        break;
      case NotificationType.dailyRewardAvailable:
      case NotificationType.dailyRewardClaimed:
        iconData = Icons.card_giftcard;
        iconColor = Colors.pink;
        break;
      case NotificationType.weeklyChallenge:
      case NotificationType.weeklyChallengeComplete:
        iconData = Icons.flag;
        iconColor = Colors.purple;
        break;
      case NotificationType.questAssigned:
      case NotificationType.questProgress:
      case NotificationType.questCompleted:
        iconData = Icons.assignment;
        iconColor = Colors.indigo;
        break;
      case NotificationType.badgeEarned:
        iconData = Icons.badge;
        iconColor = Colors.amber;
        break;
      case NotificationType.rankUp:
        iconData = Icons.military_tech;
        iconColor = Colors.amber;
        break;
      case NotificationType.seasonReward:
        iconData = Icons.redeem;
        iconColor = Colors.purple;
        break;

      // Message notifications
      case NotificationType.directMessage:
        iconData = Icons.message;
        iconColor = Colors.blue;
        break;
      case NotificationType.directMention:
        iconData = Icons.alternate_email;
        iconColor = Colors.blue;
        break;

      // System notifications
      case NotificationType.systemUpdate:
        iconData = Icons.system_update_alt;
        iconColor = Colors.blue;
        break;
      case NotificationType.maintenanceScheduled:
        iconData = Icons.build;
        iconColor = Colors.orange;
        break;
      case NotificationType.securityAlert:
        iconData = Icons.security;
        iconColor = Colors.red;
        break;

      // Default/General
      case NotificationType.general:
        iconData = Icons.notifications;
        iconColor = Colors.grey;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: iconColor.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(
        iconData,
        color: iconColor,
        size: 24,
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }
}

/// Notification bell icon with badge for app bar
class NotificationBellIcon extends StatelessWidget {
  final String userId;
  final VoidCallback onTap;

  const NotificationBellIcon({
    super.key,
    required this.userId,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('user_notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .snapshots(),
      builder: (context, snapshot) {
        final unreadCount = snapshot.hasData ? snapshot.data!.docs.length : 0;

        return Stack(
          children: [
            IconButton(
              icon: const Icon(Icons.notifications_outlined),
              onPressed: onTap,
            ),
            if (unreadCount > 0)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  child: Text(
                    unreadCount > 99 ? '99+' : unreadCount.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Filter dialog for notification types
class NotificationFilterDialog extends StatefulWidget {
  final Function(Set<NotificationType>) onApplyFilter;
  final Set<NotificationType> currentFilters;

  const NotificationFilterDialog({
    super.key,
    required this.onApplyFilter,
    required this.currentFilters,
  });

  @override
  State<NotificationFilterDialog> createState() =>
      _NotificationFilterDialogState();
}

class _NotificationFilterDialogState extends State<NotificationFilterDialog> {
  late Set<NotificationType> _selectedTypes;

  // Grouped notification types
  static const _groupedTypes = {
    'Messages': [
      NotificationType.groupMessage,
      NotificationType.directMessage,
      NotificationType.groupMention,
      NotificationType.directMention,
    ],
    'Groups': [
      NotificationType.groupInvite,
      NotificationType.groupJoined,
      NotificationType.groupMemberJoined,
      NotificationType.groupMemberLeft,
      NotificationType.groupRoleChanged,
    ],
    'Study': [
      NotificationType.studySessionStarting,
      NotificationType.studySessionReminder,
      NotificationType.flashcardDue,
      NotificationType.quizAvailable,
    ],
    'Social': [
      NotificationType.friendRequest,
      NotificationType.friendRequestAccepted,
      NotificationType.achievementUnlocked,
      NotificationType.levelUp,
      NotificationType.leaderboardUpdate,
    ],
    'Battles': [
      NotificationType.battleInvite,
      NotificationType.battleStarted,
      NotificationType.battleEnded,
      NotificationType.battleWon,
      NotificationType.battleLost,
    ],
    'Tournaments': [
      NotificationType.tournamentCreated,
      NotificationType.tournamentStarting,
      NotificationType.tournamentRoundStarted,
      NotificationType.tournamentWon,
    ],
    'Marketplace': [
      NotificationType.itemPublished,
      NotificationType.itemPurchased,
      NotificationType.itemComment,
      NotificationType.itemRating,
      NotificationType.itemTrending,
    ],
    'AI': [
      NotificationType.aiTutorReady,
      NotificationType.aiInsightAvailable,
      NotificationType.aiImageGenerated,
      NotificationType.aiVideoGenerated,
    ],
    'Gamification': [
      NotificationType.xpEarned,
      NotificationType.streakAchieved,
      NotificationType.dailyRewardAvailable,
      NotificationType.questAssigned,
      NotificationType.badgeEarned,
    ],
    'System': [
      NotificationType.systemUpdate,
      NotificationType.maintenanceScheduled,
      NotificationType.securityAlert,
    ],
  };

  @override
  void initState() {
    super.initState();
    _selectedTypes = Set.from(widget.currentFilters);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Filter Notifications'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Select/Clear all buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: _selectAll,
                  icon: const Icon(Icons.select_all),
                  label: const Text('Select All'),
                ),
                TextButton.icon(
                  onPressed: _clearAll,
                  icon: const Icon(Icons.clear_all),
                  label: const Text('Clear All'),
                ),
              ],
            ),
            const Divider(),
            // Grouped checkboxes
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: _groupedTypes.entries.map((entry) {
                  return ExpansionTile(
                    title: Text(
                      entry.key,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${entry.value.where((t) => _selectedTypes.contains(t)).length}/${entry.value.length} selected',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    children: entry.value.map((type) {
                      return CheckboxListTile(
                        dense: true,
                        title: Text(
                          _formatTypeName(type),
                          style: const TextStyle(fontSize: 14),
                        ),
                        value: _selectedTypes.contains(type),
                        onChanged: (value) {
                          setState(() {
                            if (value == true) {
                              _selectedTypes.add(type);
                            } else {
                              _selectedTypes.remove(type);
                            }
                          });
                        },
                      );
                    }).toList(),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            widget.onApplyFilter(_selectedTypes);
            Navigator.pop(context);
          },
          child: Text(_selectedTypes.isEmpty ? 'Show All' : 'Apply Filter'),
        ),
      ],
    );
  }

  void _selectAll() {
    setState(() {
      _selectedTypes = _groupedTypes.values.expand((types) => types).toSet();
    });
  }

  void _clearAll() {
    setState(() {
      _selectedTypes.clear();
    });
  }

  String _formatTypeName(NotificationType type) {
    // Convert enum name to readable format
    final name = type.name;
    return name
        .replaceAllMapped(
          RegExp(r'([A-Z])'),
          (match) => ' ${match.group(0)}',
        )
        .trim()
        .split(' ')
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }
}
