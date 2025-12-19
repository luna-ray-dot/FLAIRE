import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/friend_suggestion.dart';
import '../../services/friend_suggestion_service.dart';
import '../../services/friend_suggestion_notification_service.dart';
import '../../services/auth_service.dart';
import '../../services/social_service_firestore.dart';
import '../../widgets/social/suggestion_card_widget.dart';
import '../../theme/app_theme.dart';
import '../../utils/logger.dart';
import '../profile/user_profile_screen.dart';

/// Friend Suggestions Screen
/// Displays personalized friend recommendations using world-class AI algorithm
class FriendSuggestionsScreen extends StatefulWidget {
  const FriendSuggestionsScreen({super.key});

  @override
  State<FriendSuggestionsScreen> createState() =>
      _FriendSuggestionsScreenState();
}

class _FriendSuggestionsScreenState extends State<FriendSuggestionsScreen>
    with SingleTickerProviderStateMixin {
  final FriendSuggestionService _suggestionService = FriendSuggestionService();
  final FriendSuggestionNotificationService _notificationService =
      FriendSuggestionNotificationService();
  final SocialServiceFirestore _socialService = SocialServiceFirestore();
  List<FriendSuggestion> _suggestions = [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _error;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _loadSuggestions();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadSuggestions({bool forceRefresh = false}) async {
    if (forceRefresh) {
      setState(() => _isRefreshing = true);
    } else {
      setState(() => _isLoading = true);
    }

    try {
      final authService = context.read<AuthService>();
      final userId = authService.currentUser?.uid;

      if (userId == null) {
        setState(() {
          _error = 'Please sign in to see friend suggestions';
          _isLoading = false;
          _isRefreshing = false;
        });
        return;
      }

      final suggestions = await _suggestionService.getSuggestions(
        userId,
        forceRefresh: forceRefresh,
      );

      setState(() {
        _suggestions = suggestions;
        _error = null;
        _isLoading = false;
        _isRefreshing = false;
      });

      // Animate in the cards
      _animationController.forward(from: 0.0);

      // Mark suggestions as viewed (clears badge)
      await _notificationService.markSuggestionsAsViewed(userId);

      // Show notification for perfect matches (only on first load, not refresh)
      if (!forceRefresh && mounted) {
        final perfectMatches =
            suggestions.where((s) => s.matchScore >= 0.9).length;
        if (perfectMatches > 0) {
          await _notificationService.notifyNewSuggestions(
            context: context,
            count: suggestions.length,
            perfectMatchCount: perfectMatches,
          );
        }
      }
    } catch (e) {
      Logger.error('Error loading suggestions: $e');
      setState(() {
        _error = 'Failed to load suggestions. Please try again.';
        _isLoading = false;
        _isRefreshing = false;
      });
    }
  }

  Future<void> _handleConnect(FriendSuggestion suggestion) async {
    try {
      final authService = context.read<AuthService>();
      final userId = authService.currentUser?.uid;

      if (userId == null) {
        throw Exception('You must be signed in to send friend requests');
      }

      // Send friend request via SocialServiceFirestore
      // This handles all business logic including:
      // - Checking if already friends
      // - Checking for existing pending requests
      // - Auto-accepting bidirectional requests
      // - Sending push notifications
      // - Rate limiting
      // - Privacy settings checks
      final requestId = await _socialService.sendFriendRequest(
        userId,
        suggestion.userId,
      );

      Logger.info('Friend request sent successfully: $requestId');

      // Record positive feedback in suggestion algorithm
      await _suggestionService.provideFeedback(
        userId,
        suggestion.userId,
        'connected',
      );

      // Show in-app notification with sound and haptic feedback
      if (mounted) {
        await _notificationService.notifyFriendRequestSent(
          context: context,
          friendName: suggestion.userName,
          matchScore: suggestion.matchScore,
        );
      }

      // Remove from list with animation
      setState(() {
        _suggestions.remove(suggestion);
      });
    } catch (e) {
      Logger.error('Error sending friend request: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Future<void> _handleDismiss(FriendSuggestion suggestion) async {
    try {
      final authService = context.read<AuthService>();
      final userId = authService.currentUser?.uid;

      if (userId != null) {
        await _suggestionService.dismissSuggestion(userId, suggestion.userId);
      }

      // Remove from list with animation
      setState(() {
        _suggestions.remove(suggestion);
      });

      // Show dismissal notification with sound
      if (mounted) {
        await _notificationService.notifySuggestionDismissed(
          context: context,
          friendName: suggestion.userName,
        );
      }
    } catch (e) {
      Logger.error('Error dismissing suggestion: $e');
    }
  }

  void _handleViewProfile(FriendSuggestion suggestion) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => UserProfileScreen(userId: suggestion.userId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: _buildAppBar(),
      body: _buildBody(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTheme.gradientText(
            'Friend Suggestions',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (_suggestions.isNotEmpty)
            Text(
              '${_suggestions.length} perfect matches found',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.7),
                fontWeight: FontWeight.normal,
              ),
            ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed:
              _isRefreshing ? null : () => _loadSuggestions(forceRefresh: true),
          tooltip: 'Refresh suggestions',
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return _buildLoadingState();
    }

    if (_error != null) {
      return _buildErrorState();
    }

    if (_suggestions.isEmpty) {
      return _buildEmptyState();
    }

    return _buildSuggestionsList();
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
          ),
          const SizedBox(height: 24),
          Text(
            'Finding your perfect matches...',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Analyzing 15+ compatibility factors',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.white.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 24),
            Text(
              _error ?? 'Something went wrong',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => _loadSuggestions(forceRefresh: true),
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.people_outline,
                size: 60,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'No Suggestions Yet',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Complete your profile and start studying to get personalized friend recommendations!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => _loadSuggestions(forceRefresh: true),
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionsList() {
    return RefreshIndicator(
      onRefresh: () => _loadSuggestions(forceRefresh: true),
      color: AppTheme.primaryColor,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _suggestions.length + 1,
        itemBuilder: (context, index) {
          if (index == _suggestions.length) {
            // Bottom message
            return Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 48,
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'You\'ve seen all suggestions',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => _loadSuggestions(forceRefresh: true),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh for more'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
            );
          }

          final suggestion = _suggestions[index];

          // Stagger animation for each card
          final animation = Tween<double>(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(
              parent: _animationController,
              curve: Interval(
                (index / _suggestions.length) * 0.5,
                0.5 + (index / _suggestions.length) * 0.5,
                curve: Curves.easeOut,
              ),
            ),
          );

          return AnimatedBuilder(
            animation: animation,
            builder: (context, child) {
              return Opacity(
                opacity: animation.value,
                child: Transform.translate(
                  offset: Offset(0, 50 * (1 - animation.value)),
                  child: child,
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: SuggestionCardWidget(
                suggestion: suggestion,
                onConnect: () => _handleConnect(suggestion),
                onDismiss: () => _handleDismiss(suggestion),
                onViewProfile: () => _handleViewProfile(suggestion),
              ),
            ),
          );
        },
      ),
    );
  }
}
