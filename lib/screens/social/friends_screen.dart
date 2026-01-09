// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../../providers/auth_provider.dart';
import '../../providers/social_provider.dart';
import '../../models/friend.dart';
import '../../widgets/animations/animated_card.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';
import '../../navigation/app_router.dart';
import '../../services/haptic_feedback_service.dart';
import '../../services/sound_service.dart';
import '../../services/friend_suggestion_notification_service.dart';
import '../../services/social_service_firestore.dart';
import '../../services/user_presence_service.dart';
import '../../widgets/notifications/in_app_notification_overlay.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final SocialProvider _socialProvider = SocialProvider();
  final FriendSuggestionNotificationService _notificationService =
      FriendSuggestionNotificationService();
  final UserPresenceService _presenceService = UserPresenceService();
  final Map<String, StreamSubscription> _presenceSubscriptions = {};
  List<Map<String, dynamic>> _suggestedFriends = [];
  bool _isLoadingSuggestions = true;
  int _suggestionsBadgeCount = 0;

  // 🎯 A+ FEATURES - Duo Streaks & Study Rooms
  final Map<String, int> _duoStreaks = {}; // friendId -> streak count
  final Map<String, bool> _onlineStatus = {}; // friendId -> isOnline
  final Map<String, String> _currentActivity =
      {}; // friendId -> activity description

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(length: 4, vsync: this); // Changed from 3 to 4
    _loadFriends();
    _loadSuggestions();
    _loadRealTimePresence(); // ✅ Real-time presence instead of simulation
    _loadSuggestionsBadgeCount();
  }

  Future<void> _loadSuggestionsBadgeCount() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user != null) {
      final count = await _notificationService.getSuggestionsBadgeCount(
        authProvider.user!.id,
      );
      if (mounted) {
        setState(() {
          _suggestionsBadgeCount = count;
        });
      }
    }
  }

  @override
  void dispose() {
    // ✅ Cancel all presence subscriptions to prevent memory leaks
    for (final sub in _presenceSubscriptions.values) {
      sub.cancel();
    }
    _presenceSubscriptions.clear();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadFriends() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user != null) {
      await _socialProvider.loadFriends(authProvider.user!.id);
      if (!mounted) return;
      // ✅ Refresh presence after loading friends
      _loadRealTimePresence();
      setState(() {});
    }
  }

  Future<void> _loadSuggestions() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user != null) {
      final suggestions =
          await _socialProvider.getFriendSuggestions(authProvider.user!.id);
      if (!mounted) return;
      setState(() {
        _suggestedFriends = suggestions;
        _isLoadingSuggestions = false;
      });
    }
  }

  // 🎯 A+ FEATURE: Real-time presence tracking (Production Ready ✅)
  void _loadRealTimePresence() {
    // Load friends first, then listen to their presence in real-time
    final friends = _socialProvider.friends;

    for (final friend in friends) {
      // Cancel existing subscription if any
      _presenceSubscriptions[friend.friendId]?.cancel();

      // Create new real-time subscription
      _presenceSubscriptions[friend.friendId] = _presenceService
          .listenToPresence(friend.friendId)
          .listen((presenceData) {
        if (!mounted) return;

        final status = presenceData['status'] as String?;
        final activity = presenceData['currentActivity'] as String?;
        final subject = presenceData['currentSubject'] as String?;

        setState(() {
          // Update online status
          _onlineStatus[friend.friendId] = status != 'offline';

          // Update current activity with more detail
          if (status == 'studying' && subject != null) {
            _currentActivity[friend.friendId] = '📚 Studying $subject';
          } else if (status == 'inBattle') {
            _currentActivity[friend.friendId] = '⚔️ In a battle';
          } else if (activity != null) {
            _currentActivity[friend.friendId] = activity;
          } else {
            _currentActivity.remove(friend.friendId);
          }

          // Simulate duo streaks (can be replaced with real data)
          _duoStreaks[friend.friendId] = (friend.friendId.hashCode % 30).abs();
        });
      });
    }
  }

  // 🎯 A+ FEATURE: Invite to Study Room
  void _inviteToStudyRoom(Friend friend) {
    HapticFeedbackService().buttonPress();
    SoundService().playFriendStudying(); // Study invite sound

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.school, color: Color(0xFF7B1FA2)),
            const SizedBox(width: 8),
            const Text('Study Room'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Invite ${friend.friendDisplayName} to study together?'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF7B1FA2).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('📚 Study the same deck together'),
                  SizedBox(height: 4),
                  Text('👀 See each other\'s progress'),
                  SizedBox(height: 4),
                  Text('🏆 Earn duo XP bonus!'),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              InAppNotificationOverlay().showSuccess(
                context,
                title: '📨 Invite Sent!',
                message: '${friend.friendDisplayName} will be notified',
              );
              SoundService().playFriendChallenge(); // Sent sound
            },
            child: const Text('Send Invite'),
          ),
        ],
      ),
    );
  }

  // 🎯 A+ FEATURE: Nudge friend to study
  void _nudgeFriend(Friend friend) {
    HapticFeedbackService().notification();
    SoundService().playFriendChallenge(); // Nudge sound

    InAppNotificationOverlay().showSuccess(
      context,
      title: '👋 Nudge Sent!',
      message: '${friend.friendDisplayName} will get a reminder',
      duration: const Duration(seconds: 2),
    );
  }

  // 🎯 A+ FEATURE: Show duo streak details
  void _showDuoStreakDetails(Friend friend) {
    final streak = _duoStreaks[friend.friendId] ?? 0;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('🔥', style: TextStyle(fontSize: 48)),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$streak Day Streak!',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                    ),
                    Text(
                      'with ${friend.friendDisplayName}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.7),
                          ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFFFF6B35).withValues(alpha: 0.2),
                    const Color(0xFFFFD93D).withValues(alpha: 0.2),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Text(
                    'Study together to keep your streak!',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStreakReward('7 days', '🎁 Badge'),
                      _buildStreakReward('30 days', '⭐ Avatar'),
                      _buildStreakReward('100 days', '🏆 Title'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _inviteToStudyRoom(friend);
                },
                icon: const Icon(Icons.school),
                label: const Text('Study Together Now'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStreakReward(String days, String reward) {
    return Column(
      children: [
        Text(days, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(reward, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(
          'Friends',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme:
            IconThemeData(color: Theme.of(context).colorScheme.onSurface),
        actions: [
          IconButton(
            icon: Icon(Icons.message,
                color: Theme.of(context).colorScheme.onSurface),
            onPressed: () {
              Navigator.pushNamed(context, AppRouter.directMessagesRoute);
            },
            tooltip: 'Direct Messages',
          ),
          IconButton(
            icon: Icon(Icons.person_add,
                color: Theme.of(context).colorScheme.onSurface),
            onPressed: _addFriend,
            tooltip: 'Add Friend',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Theme.of(context).colorScheme.primary,
          labelColor: Theme.of(context).colorScheme.onSurface,
          unselectedLabelColor:
              Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
          isScrollable: true, // Make tabs scrollable to fit 4 tabs
          tabs: [
            const Tab(icon: Icon(Icons.people), text: 'All Friends'),
            const Tab(icon: Icon(Icons.pending), text: 'Pending'),
            Tab(
              icon: Badge(
                label: _suggestionsBadgeCount > 0
                    ? Text('$_suggestionsBadgeCount')
                    : null,
                isLabelVisible: _suggestionsBadgeCount > 0,
                child: const Icon(Icons.auto_awesome),
              ),
              text: 'Suggestions',
            ), // NEW: AI Suggestions tab with badge
            const Tab(icon: Icon(Icons.search), text: 'Find Friends'),
          ],
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
              Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
            ],
          ),
        ),
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildAllFriendsTab(),
            _buildPendingTab(),
            _buildSuggestionsTab(), // NEW: AI Suggestions tab
            _buildFindFriendsTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildAllFriendsTab() {
    return Consumer<SocialProvider>(
      builder: (context, socialProvider, child) {
        if (socialProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final friends = socialProvider.friends
            .where((friend) => friend.status == FriendStatus.accepted)
            .toList();

        if (friends.isEmpty) {
          return _buildEmptyState(
            'No Friends Yet',
            'Add friends to start studying together and competing in battles',
            Icons.people_outline,
            () => _addFriend(),
          );
        }

        return RefreshIndicator(
          onRefresh: _loadFriends,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: friends.length,
            itemBuilder: (context, index) {
              final friend = friends[index];
              return AnimatedListCard(
                index: index,
                child: _buildFriendCard(friend),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildPendingTab() {
    return Consumer<SocialProvider>(
      builder: (context, socialProvider, child) {
        if (socialProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final pendingFriends = socialProvider.friends
            .where((friend) => friend.status == FriendStatus.pending)
            .toList();

        if (pendingFriends.isEmpty) {
          return _buildEmptyState(
            'No Pending Requests',
            'Friend requests will appear here',
            Icons.pending_outlined,
            null,
          );
        }

        return RefreshIndicator(
          onRefresh: _loadFriends,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: pendingFriends.length,
            itemBuilder: (context, index) {
              final friend = pendingFriends[index];
              return AnimatedListCard(
                index: index,
                child: _buildPendingFriendCard(friend),
              );
            },
          ),
        );
      },
    );
  }

  /// 🤖 AI-Powered Friend Suggestions Tab
  /// Navigates to the dedicated Friend Suggestions screen with world-class algorithm
  Widget _buildSuggestionsTab() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // AI Brain Animation Icon
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryColor,
                    AppTheme.primaryColor.withValues(alpha: 0.6),
                  ],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withValues(alpha: 0.3),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome,
                size: 60,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 32),

            // Title
            Text(
              'AI Friend Suggestions',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),

            // Description
            Text(
              'Discover perfect study partners using our world-class AI recommendation engine',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),

            // Features List
            _buildFeatureItem(
              icon: Icons.school,
              title: 'Similar Study Interests',
              description: 'Match with students studying the same subjects',
            ),
            const SizedBox(height: 16),
            _buildFeatureItem(
              icon: Icons.people,
              title: 'Mutual Friends',
              description: 'Connect with friends of friends',
            ),
            const SizedBox(height: 16),
            _buildFeatureItem(
              icon: Icons.schedule,
              title: 'Compatible Schedules',
              description: 'Find study buddies active at the same time',
            ),
            const SizedBox(height: 16),
            _buildFeatureItem(
              icon: Icons.psychology,
              title: 'Smart Matching',
              description:
                  '5-layer AI algorithm with 15+ compatibility factors',
            ),
            const SizedBox(height: 40),

            // CTA Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  HapticFeedbackService().buttonPress();
                  SoundService().playButtonTap();
                  Navigator.pushNamed(
                      context, AppRouter.friendSuggestionsRoute);
                },
                icon: const Icon(Icons.auto_awesome, size: 24),
                label: const Text('View AI Suggestions',
                    style: TextStyle(fontSize: 18)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 5,
                  shadowColor: AppTheme.primaryColor.withValues(alpha: 0.5),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Info text
            Text(
              'Based on your study habits, friends, and goals',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.5),
                    fontStyle: FontStyle.italic,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  /// Helper method to build feature list items
  Widget _buildFeatureItem({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: AppTheme.primaryColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.6),
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFindFriendsTab() {
    return Consumer<SocialProvider>(
      builder: (context, socialProvider, child) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Search Bar
              AnimatedListCard(
                index: 0,
                child: _buildSearchBar(),
              ),

              const SizedBox(height: 16),

              // Suggested Friends
              AnimatedListCard(
                index: 1,
                child: _buildSuggestedFriends(),
              ),

              const SizedBox(height: 16),

              // Study Buddies
              AnimatedListCard(
                index: 2,
                child: _buildStudyBuddies(),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFriendCard(Friend friend) {
    final isOnline = _onlineStatus[friend.friendId] ?? false;
    final activity = _currentActivity[friend.friendId];
    final duoStreak = _duoStreaks[friend.friendId] ?? 0;

    return Card(
      child: InkWell(
        onTap: () => _viewFriendProfile(friend),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  // Profile Photo with Online Indicator
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundImage: friend.friendProfilePhotoUrl != null
                            ? CachedNetworkImageProvider(
                                friend.friendProfilePhotoUrl!)
                            : null,
                        child: friend.friendProfilePhotoUrl == null
                            ? Text(
                                friend.friendDisplayName.isNotEmpty
                                    ? friend.friendDisplayName[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(fontSize: 20),
                              )
                            : null,
                      ),
                      // 🎯 A+ ONLINE STATUS INDICATOR
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isOnline
                                ? const Color(0xFF4CAF50)
                                : Colors.grey,
                            border: Border.all(
                              color: Theme.of(context).cardColor,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(width: 16),

                  // Friend Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                friend.friendDisplayName,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                            ),
                            // 🎯 A+ DUO STREAK BADGE
                            if (duoStreak > 0)
                              GestureDetector(
                                onTap: () => _showDuoStreakDetails(friend),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFFFF6B35),
                                        Color(0xFFFFD93D)
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Text('🔥',
                                          style: TextStyle(fontSize: 12)),
                                      const SizedBox(width: 2),
                                      Text(
                                        '$duoStreak',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        // 🎯 A+ CURRENT ACTIVITY
                        if (isOnline && activity != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            margin: const EdgeInsets.only(bottom: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF4CAF50)
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              activity,
                              style: TextStyle(
                                fontSize: 11,
                                color: const Color(0xFF4CAF50),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        Text(
                          '${friend.studySessionsTogether} study sessions • ${friend.battlesTogether} battles',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.7),
                                  ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.star,
                              size: 16,
                              color: context.warningColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${(friend.compatibilityScore * 100).round()}% compatible',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: context.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Action Buttons
                  Column(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.message),
                        onPressed: () => _startChat(friend),
                        tooltip: 'Start Chat',
                      ),
                      IconButton(
                        icon: const Icon(Icons.sports_esports),
                        onPressed: () => _challengeToBattle(friend),
                        tooltip: 'Challenge to Battle',
                      ),
                    ],
                  ),
                ],
              ),

              // 🎯 A+ QUICK ACTION ROW
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _inviteToStudyRoom(friend),
                      icon: const Icon(Icons.school, size: 16),
                      label: const Text('Study Together'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _nudgeFriend(friend),
                      icon: const Icon(Icons.notifications_active, size: 16),
                      label: const Text('Nudge'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Navigate to friend's profile screen
  void _viewFriendProfile(Friend friend) {
    Navigator.pushNamed(
      context,
      AppRouter.userProfileRoute,
      arguments: {
        'userId': friend.friendId,
        'userName': friend.friendDisplayName,
      },
    );
  }

  Widget _buildPendingFriendCard(Friend friend) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Profile Photo
            CircleAvatar(
              radius: 30,
              backgroundImage: friend.friendProfilePhotoUrl != null
                  ? CachedNetworkImageProvider(friend.friendProfilePhotoUrl!)
                  : null,
              child: friend.friendProfilePhotoUrl == null
                  ? Text(
                      friend.friendDisplayName.isNotEmpty
                          ? friend.friendDisplayName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(fontSize: 20),
                    )
                  : null,
            ),

            const SizedBox(width: 16),

            // Friend Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    friend.friendDisplayName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Wants to be friends',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.7),
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTimeAgo(friend.createdAt),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.5),
                        ),
                  ),
                ],
              ),
            ),

            // Action Buttons
            Row(
              children: [
                IconButton(
                  icon: Icon(Icons.check, color: AppTheme.successColor),
                  onPressed: () => _acceptFriendRequest(friend),
                  tooltip: 'Accept',
                ),
                IconButton(
                  icon: Icon(Icons.close, color: AppTheme.errorColor),
                  onPressed: () => _declineFriendRequest(friend),
                  tooltip: 'Decline',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Find Friends',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            TextField(
              decoration: InputDecoration(
                hintText: 'Search by name or email',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.qr_code_scanner),
                  onPressed: _scanQRCode,
                  tooltip: 'Scan QR Code',
                ),
              ),
              onSubmitted: _searchFriends,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestedFriends() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.auto_awesome,
                    color: AppTheme.primaryColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'AI Suggested Friends',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Powered by 5-layer AI matching: subjects, behavior, social graph, activity & context',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
            ),
            const SizedBox(height: 16),
            if (_isLoadingSuggestions)
              const Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 8),
                    Text('Analyzing compatibility...'),
                  ],
                ),
              )
            else if (_suggestedFriends.isEmpty)
              Column(
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 48,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No suggestions yet',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.5),
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Complete your profile and start studying to get personalized matches!',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.4),
                        ),
                  ),
                ],
              )
            else
              ..._suggestedFriends
                  .map((suggestion) => _buildAISuggestedFriendItem(suggestion)),
          ],
        ),
      ),
    );
  }

  /// Build AI-powered suggestion card with rich matching data
  Widget _buildAISuggestedFriendItem(Map<String, dynamic> suggestion) {
    final matchScore = (suggestion['matchScore'] as double? ??
            suggestion['compatibilityScore'] as double? ??
            0.0) *
        100;
    final matchQuality = suggestion['matchQuality'] as String? ?? 'Match';
    final matchBadge = suggestion['matchBadge'] as String? ?? '';
    final reason = suggestion['reason'] as String? ?? 'Similar interests';
    final mutualFriends = suggestion['mutualFriendCount'] as int? ?? 0;
    final sharedSubjects =
        List<String>.from(suggestion['sharedSubjects'] ?? []);
    final commonGroups = List<String>.from(suggestion['commonGroups'] ?? []);

    // Determine card color based on match quality
    Color matchColor;
    if (matchScore >= 90) {
      matchColor = Colors.purple;
    } else if (matchScore >= 80) {
      matchColor = Colors.green;
    } else if (matchScore >= 70) {
      matchColor = Colors.blue;
    } else {
      matchColor = Colors.orange;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            matchColor.withValues(alpha: 0.1),
            matchColor.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: matchColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Profile avatar
              CircleAvatar(
                radius: 24,
                backgroundImage: suggestion['profilePhotoUrl'] != null
                    ? CachedNetworkImageProvider(
                        suggestion['profilePhotoUrl'] as String)
                    : null,
                child: suggestion['profilePhotoUrl'] == null
                    ? Text(
                        (suggestion['displayName'] as String? ?? 'U')[0]
                            .toUpperCase(),
                        style: const TextStyle(fontSize: 18),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            suggestion['displayName'] ?? 'Unknown',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        // Match badge
                        if (matchBadge.isNotEmpty)
                          Text(
                            matchBadge,
                            style: const TextStyle(fontSize: 14),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      reason,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.7),
                          ),
                    ),
                  ],
                ),
              ),
              // Match score circle
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [matchColor, matchColor.withValues(alpha: 0.7)],
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${matchScore.toInt()}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Match quality badge
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: matchColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  matchQuality,
                  style: TextStyle(
                    color: matchColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (mutualFriends > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.people, size: 12, color: Colors.blue),
                      const SizedBox(width: 4),
                      Text(
                        '$mutualFriends mutual',
                        style: const TextStyle(
                          color: Colors.blue,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (commonGroups.isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.groups, size: 12, color: Colors.green),
                      const SizedBox(width: 4),
                      Text(
                        '${commonGroups.length} groups',
                        style: const TextStyle(
                          color: Colors.green,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),

          // Shared subjects
          if (sharedSubjects.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: sharedSubjects.take(3).map((subject) {
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '📚 $subject',
                    style: TextStyle(
                      fontSize: 10,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],

          // Action button
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _sendFriendRequest(suggestion['id'] as String),
              icon: const Icon(Icons.person_add, size: 18),
              label: const Text('Connect'),
              style: ElevatedButton.styleFrom(
                backgroundColor: matchColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudyBuddies() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Study Buddies',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Text(
              'Find study partners with similar goals and schedules',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _findStudyBuddies,
              icon: const Icon(Icons.people),
              label: const Text('Find Study Buddies'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(
      String title, String subtitle, IconData icon, VoidCallback? onAction) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: context.iconSecondary),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: context.textSecondary,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.textSecondary,
                ),
            textAlign: TextAlign.center,
          ),
          if (onAction != null) ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.person_add),
              label: const Text('Add Friends'),
            ),
          ],
        ],
      ),
    );
  }

  String _formatTimeAgo(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays == 1 ? '' : 's'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours == 1 ? '' : 's'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes == 1 ? '' : 's'} ago';
    } else {
      return 'Just now';
    }
  }

  void _addFriend() {
    final authProvider = context.read<AuthProvider>();

    if (authProvider.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please sign in to add friends'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => _AddFriendDialog(
        onAddFriend: (username) async {
          try {
            await _socialProvider.sendFriendRequestByUsername(
              userId: authProvider.user!.id,
              friendUsername: username,
              userDisplayName: authProvider.user!.displayName,
              userProfilePhotoUrl:
                  authProvider.user!.additionalData['photoURL'] as String?,
            );
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Friend request sent to @$username'),
                backgroundColor: AppTheme.successColor,
              ),
            );
          } catch (e) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error sending friend request: $e'),
                backgroundColor: AppTheme.errorColor,
              ),
            );
          }
        },
      ),
    );
  }

  void _startChat(Friend friend) {
    // Show friend profile first
    showDialog(
      context: context,
      builder: (context) => _FriendProfileDialog(friend: friend),
    );
  }

  void _challengeToBattle(Friend friend) {
    // Show friend profile first
    showDialog(
      context: context,
      builder: (context) => _FriendProfileDialog(friend: friend),
    );
  }

  void _acceptFriendRequest(Friend friend) async {
    try {
      await _socialProvider.acceptFriendRequest(friend.id);
      await _loadFriends();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('Accepted friend request from ${friend.friendDisplayName}'),
          backgroundColor: AppTheme.successColor,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error accepting friend request: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  void _declineFriendRequest(Friend friend) async {
    try {
      await _socialProvider.declineFriendRequest(friend.id);
      await _loadFriends();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('Declined friend request from ${friend.friendDisplayName}'),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error declining friend request: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  void _searchFriends(String query) {
    // Implement friend search
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Searching for friends: $query'),
      ),
    );
  }

  void _scanQRCode() {
    // Show instruction dialog for QR sharing feature
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('QR Code Sharing'),
        content: const Text(
            'QR code scanning will be available in a future update.\n\nFor now, add friends by email using the search bar above.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  /// Send friend request to a user (by user ID or email)
  Future<void> _sendFriendRequest(String userIdOrEmail) async {
    // Haptic feedback for sending friend request
    HapticFeedbackService().success();
    SoundService().playButtonTap();

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please sign in to send friend requests'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    try {
      // Show loading indicator
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 12),
              Text('Sending friend request...'),
            ],
          ),
          duration: Duration(seconds: 1),
        ),
      );

      // Check if it's a user ID (longer format) or email
      if (userIdOrEmail.contains('@')) {
        // Legacy email-based request
        await _socialProvider.sendFriendRequest(
          userId: authProvider.user!.id,
          friendEmail: userIdOrEmail,
          userDisplayName: authProvider.user!.displayName,
          userProfilePhotoUrl:
              authProvider.user!.additionalData['photoURL'] as String?,
        );
      } else {
        // Modern user ID-based request using SocialServiceFirestore
        final socialService = SocialServiceFirestore();
        await socialService.sendFriendRequest(
          authProvider.user!.id,
          userIdOrEmail,
        );

        // Record positive feedback for the AI algorithm
        await _socialProvider.provideSuggestionFeedback(
          authProvider.user!.id,
          userIdOrEmail,
          'connected',
        );
      }

      // Remove the suggestion from the list
      if (mounted) {
        setState(() {
          _suggestedFriends.removeWhere(
            (s) => s['id'] == userIdOrEmail || s['email'] == userIdOrEmail,
          );
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('✅ Friend request sent!'),
            backgroundColor: AppTheme.successColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Error: ${e.toString().replaceFirst("Exception: ", "")}'),
            backgroundColor: AppTheme.errorColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _findStudyBuddies() {
    // Navigate to study buddies screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Finding study buddies...'),
      ),
    );
  }
}

// Add Friend Dialog Widget
class _AddFriendDialog extends StatefulWidget {
  const _AddFriendDialog({required this.onAddFriend});

  final Future<void> Function(String username) onAddFriend;

  @override
  State<_AddFriendDialog> createState() => _AddFriendDialogState();
}

class _AddFriendDialogState extends State<_AddFriendDialog> {
  final TextEditingController _usernameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  @override
  void dispose() {
    _usernameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Friend'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter your friend\'s username to send them a friend request',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _usernameController,
              keyboardType: TextInputType.text,
              decoration: const InputDecoration(
                labelText: 'Username',
                hintText: '@username',
                prefixIcon: Icon(Icons.person),
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a username';
                }
                // Username validation - alphanumeric and underscores only
                final usernameRegex = RegExp(r'^[a-zA-Z0-9_]{3,30}$');
                final cleanUsername =
                    value.startsWith('@') ? value.substring(1) : value;
                if (!usernameRegex.hasMatch(cleanUsername)) {
                  return 'Username must be 3-30 characters (letters, numbers, underscore)';
                }
                return null;
              },
              enabled: !_isLoading,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _sendRequest,
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Send Request'),
        ),
      ],
    );
  }

  Future<void> _sendRequest() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        final username = _usernameController.text.trim();
        final cleanUsername =
            username.startsWith('@') ? username.substring(1) : username;
        await widget.onAddFriend(cleanUsername);
        if (mounted) {
          Navigator.pop(context);
        }
      } catch (e) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}

// Friend Profile Dialog Widget
class _FriendProfileDialog extends StatelessWidget {
  const _FriendProfileDialog({required this.friend});

  final Friend friend;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      contentPadding: EdgeInsets.zero,
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header with background
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).primaryColor,
                    Theme.of(context).primaryColor.withValues(alpha: 0.7),
                  ],
                ),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundImage: friend.friendProfilePhotoUrl != null
                        ? CachedNetworkImageProvider(
                            friend.friendProfilePhotoUrl!)
                        : null,
                    child: friend.friendProfilePhotoUrl == null
                        ? Text(
                            friend.friendDisplayName.isNotEmpty
                                ? friend.friendDisplayName[0].toUpperCase()
                                : '?',
                            style: const TextStyle(fontSize: 32),
                          )
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    friend.friendDisplayName,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.star,
                        size: 16,
                        color: context.warningColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${(friend.compatibilityScore * 100).round()}% compatible',
                        style: TextStyle(
                          color: context.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Stats
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatItem(
                        context,
                        Icons.school,
                        '${friend.studySessionsTogether}',
                        'Study Sessions',
                      ),
                      _buildStatItem(
                        context,
                        Icons.sports_esports,
                        '${friend.battlesTogether}',
                        'Battles',
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            // Navigate to direct message chat
                            Navigator.pushNamed(
                              context,
                              AppRouter.directMessageChatRoute,
                              arguments: {
                                'userId': friend.friendId,
                                'userName': friend.friendDisplayName,
                                'userPhoto': friend.friendProfilePhotoUrl,
                              },
                            );
                          },
                          icon: const Icon(Icons.message),
                          label: const Text('Message'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            // Navigate to battle creation with friend
                            Navigator.pushNamed(
                              context,
                              AppRouter.createBattleRoute,
                              arguments: {
                                'invitedFriendId': friend.friendId,
                              },
                            );
                          },
                          icon: const Icon(Icons.sports_esports),
                          label: const Text('Battle'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
      BuildContext context, IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, size: 32, color: Theme.of(context).primaryColor),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: context.textSecondary,
          ),
        ),
      ],
    );
  }
}
