import 'package:flutter/material.dart';
import 'dart:async';
import '../../theme/app_theme.dart';
import '../../utils/theme_helper.dart';
import '../../config/responsive_typography.dart';
import '../../services/battle_matchmaking_service.dart';
import '../../models/enhanced_battle.dart';
import 'battle_screen.dart';

/// Matchmaking queue screen with real-time updates
class MatchmakingQueueScreen extends StatefulWidget {
  final String subject;
  final BattleDifficulty difficulty;
  final String userId;

  const MatchmakingQueueScreen({
    super.key,
    required this.subject,
    required this.difficulty,
    required this.userId,
  });

  @override
  State<MatchmakingQueueScreen> createState() => _MatchmakingQueueScreenState();
}

class _MatchmakingQueueScreenState extends State<MatchmakingQueueScreen>
    with TickerProviderStateMixin {
  final BattleMatchmakingService _matchmakingService =
      BattleMatchmakingService();

  late AnimationController _searchController;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  Timer? _etaTimer;
  Timer? _queueCheckTimer;
  int _elapsedSeconds = 0;
  int _estimatedTimeRemaining = 30;
  int? _queuePosition;
  bool _isSearching = true;
  String _statusMessage = 'Searching for opponent...';

  @override
  void initState() {
    super.initState();

    // Animated searching indicator
    _searchController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat();

    // Pulse animation for queue position
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Start matchmaking
    _startMatchmaking();

    // Update ETA every second
    _etaTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _elapsedSeconds++;
        _estimatedTimeRemaining = (_estimatedTimeRemaining - 1).clamp(1, 30);
      });
    });

    // Check queue status every 2 seconds
    _queueCheckTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!mounted) return;
      _checkQueueStatus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _pulseController.dispose();
    _etaTimer?.cancel();
    _queueCheckTimer?.cancel();
    super.dispose();
  }

  Future<void> _startMatchmaking() async {
    try {
      final result = await _matchmakingService.findMatch(
        userId: widget.userId,
        subject: widget.subject,
        difficulty: widget.difficulty,
      );

      if (!mounted) return;

      if (result.success && result.opponentId != null) {
        // Match found!
        _onMatchFound(result);
      } else if (result.inQueue) {
        // Added to queue
        setState(() {
          _statusMessage = 'In matchmaking queue...';
          _queuePosition = result.queuePosition;
        });
      } else {
        // Error
        _showError(result.message);
      }
    } catch (e) {
      if (!mounted) return;
      _showError('Failed to start matchmaking: $e');
    }
  }

  Future<void> _checkQueueStatus() async {
    if (!_isSearching) return;

    try {
      final status = await _matchmakingService.getQueueStatus(widget.userId);

      if (!mounted) return;

      if (status['matchFound'] == true) {
        // Match found while waiting
        _onMatchFound(MatchResult(
          success: true,
          opponentId: status['opponentId'],
          opponentName: status['opponentName'],
          battleId: status['battleId'],
          message: 'Match found!',
        ));
      } else {
        // Update queue position
        setState(() {
          _queuePosition = status['position'];
          _estimatedTimeRemaining = status['eta'] ?? _estimatedTimeRemaining;
        });
      }
    } catch (e) {
      // Continue searching even if status check fails
    }
  }

  void _onMatchFound(MatchResult result) {
    setState(() {
      _isSearching = false;
      _statusMessage = 'Match found!';
    });

    // Stop timers
    _etaTimer?.cancel();
    _queueCheckTimer?.cancel();

    // Show success animation
    _showMatchFoundAnimation(result);
  }

  void _showMatchFoundAnimation(MatchResult result) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  context.primaryColor,
                  context.secondaryColor,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder(
                  duration: const Duration(milliseconds: 500),
                  tween: Tween<double>(begin: 0, end: 1),
                  builder: (context, double value, child) {
                    return Transform.scale(
                      scale: value,
                      child: Icon(
                        Icons.check_circle,
                        color: context.onPrimaryColor,
                        size: 80,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
                Text(
                  '🎉 MATCH FOUND!',
                  style: TextStyle(
                    color: context.onPrimaryColor,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Opponent: ${result.opponentName ?? "Anonymous"}',
                  style: TextStyle(
                    color: context.onPrimaryColor.withValues(alpha: 0.9),
                    fontSize: 18,
                  ),
                ),
                if (result.compatibilityScore != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Compatibility: ${(result.compatibilityScore! * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                      color: context.onPrimaryColor.withValues(alpha: 0.8),
                      fontSize: 16,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
                const SizedBox(height: 16),
                Text(
                  'Starting battle...',
                  style: TextStyle(
                    color: context.onPrimaryColor.withValues(alpha: 0.8),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Navigate to battle after 2 seconds
    Future.delayed(const Duration(milliseconds: 2000), () {
      if (!mounted) return;
      Navigator.of(context).pop(); // Close dialog
      Navigator.of(context).pop(); // Close queue screen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => BattleScreen(
            battleId: result.battleId ?? 'generated-battle-id',
            subject: widget.subject,
            difficulty: widget.difficulty.name,
          ),
        ),
      );
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
      ),
    );

    // Return to lobby
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  void _cancelSearch() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Search?'),
        content: const Text(
            'Are you sure you want to cancel matchmaking? You can start a new search anytime.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Continue Searching'),
          ),
          TextButton(
            onPressed: () {
              _matchmakingService.cancelSearch(widget.userId);
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close queue screen
            },
            child: Text(
              'Cancel',
              style: TextStyle(color: context.errorColor),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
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
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: Text(
              'Finding Match',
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
            leading: IconButton(
              icon: Icon(Icons.close,
                  color: Theme.of(context).colorScheme.onSurface),
              onPressed: _cancelSearch,
            ),
          ),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Animated searching indicator
                    AnimatedBuilder(
                      animation: _searchController,
                      builder: (context, child) {
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            // Outer ring
                            Transform.scale(
                              scale: 1.0 + (_searchController.value * 0.5),
                              child: Container(
                                width: 200,
                                height: 200,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withValues(
                                            alpha:
                                                1.0 - _searchController.value),
                                    width: 4,
                                  ),
                                ),
                              ),
                            ),
                            // Middle ring
                            Transform.scale(
                              scale: 1.0 +
                                  ((_searchController.value + 0.33) %
                                      1.0 *
                                      0.5),
                              child: Container(
                                width: 200,
                                height: 200,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .secondary
                                        .withValues(
                                            alpha: 1.0 -
                                                ((_searchController.value +
                                                        0.33) %
                                                    1.0)),
                                    width: 4,
                                  ),
                                ),
                              ),
                            ),
                            // Inner ring
                            Transform.scale(
                              scale: 1.0 +
                                  ((_searchController.value + 0.66) %
                                      1.0 *
                                      0.5),
                              child: Container(
                                width: 200,
                                height: 200,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withValues(
                                            alpha: 1.0 -
                                                ((_searchController.value +
                                                        0.66) %
                                                    1.0)),
                                    width: 4,
                                  ),
                                ),
                              ),
                            ),
                            // Center icon
                            Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    context.primaryColor,
                                    context.secondaryColor,
                                  ],
                                ),
                              ),
                              child: Icon(
                                Icons.search,
                                color: context.onPrimaryColor,
                                size: 50,
                              ),
                            ),
                          ],
                        );
                      },
                    ),

                    const SizedBox(height: 48),

                    // Status message
                    Text(
                      _statusMessage,
                      style: ResponsiveTypography.headline2(context).copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 24),

                    // Queue position (if available)
                    if (_queuePosition != null)
                      ScaleTransition(
                        scale: _pulseAnimation,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: context.surfaceColor.withValues(alpha: 0.8),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: context.primaryColor,
                              width: 2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.people,
                                color: context.primaryColor,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Queue Position: #$_queuePosition',
                                style: ResponsiveTypography.body1(context)
                                    .copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    const SizedBox(height: 24),

                    // ETA
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.cardDecoration,
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.timer,
                                color: context.primaryColor,
                                size: 28,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Estimated Time',
                                style: ResponsiveTypography.body1(context)
                                    .copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${_estimatedTimeRemaining}s',
                            style: ResponsiveTypography.headline1(context)
                                .copyWith(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              color: context.primaryColor,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Elapsed: ${_elapsedSeconds}s',
                            style: ResponsiveTypography.body2(context).copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Match criteria
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: AppTheme.cardDecoration,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Searching for:',
                            style: ResponsiveTypography.body1(context).copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildCriteriaRow(
                            Icons.subject,
                            'Subject',
                            widget.subject,
                          ),
                          const SizedBox(height: 8),
                          _buildCriteriaRow(
                            Icons.speed,
                            'Difficulty',
                            widget.difficulty.name.toUpperCase(),
                          ),
                          const SizedBox(height: 8),
                          _buildCriteriaRow(
                            Icons.bar_chart,
                            'Skill Level',
                            'Similar to yours',
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Cancel button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _cancelSearch,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: BorderSide(color: context.errorColor, width: 2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Cancel Search',
                          style: TextStyle(
                            color: context.errorColor,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCriteriaRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: context.primaryColor),
        const SizedBox(width: 12),
        Text(
          '$label: ',
          style: ResponsiveTypography.body2(context).copyWith(
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
        Text(
          value,
          style: ResponsiveTypography.body2(context).copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
