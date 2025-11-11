// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../theme/app_theme.dart';
import '../../utils/theme_helper.dart';
import '../../providers/enhanced_battle_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../models/enhanced_battle.dart' as eb;
import 'battle_screen.dart';
import '../battle/create_battle_wizard_screen.dart'; // ⭐ P1.1: Updated to new wizard
import '../../widgets/battle/quick_match_button.dart'; // ⭐ P3.1: Quick Match
import 'matchmaking_queue_screen.dart'; // ⭐ P3.1: Matchmaking Queue

class BattleLobbyScreen extends StatefulWidget {
  const BattleLobbyScreen({super.key});

  @override
  State<BattleLobbyScreen> createState() => _BattleLobbyScreenState();
}

class _BattleLobbyScreenState extends State<BattleLobbyScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  bool _hasInitialized = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_hasInitialized && mounted) {
        _hasInitialized = true;
        context.read<EnhancedBattleProvider>().initialize();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Battle Lobby',
          style: ResponsiveTypography.headline1(context),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        actions: [
          IconButton(
            icon: Icon(Icons.add, color: context.overlayIconColor),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      const CreateBattleWizardScreen(), // ⭐ P1.1: New wizard
                ),
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: context.overlayIconColor,
          labelColor: context.overlayTextColor,
          unselectedLabelColor: context.overlayTextColor.withValues(alpha: 0.7),
          tabs: const [
            Tab(text: 'Available'),
            Tab(text: 'My Battles'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.getGradientForType(GradientType.battle),
        ),
        child: Consumer<EnhancedBattleProvider>(
          builder: (context, battleProvider, child) {
            if (battleProvider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            return TabBarView(
              controller: _tabController,
              children: [
                _buildAvailableBattlesTab(battleProvider),
                _buildMyBattlesTab(battleProvider),
                _buildBattleHistoryTab(battleProvider),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildAvailableBattlesTab(EnhancedBattleProvider provider) {
    final availableBattles = provider.publicBattles;

    return RefreshIndicator(
      onRefresh: () => provider.loadPublicBattles(),
      child: CustomScrollView(
        slivers: [
          // ⭐ P3.1: Quick Match button at top
          SliverToBoxAdapter(
            child: QuickMatchButton(
              onPressed: _startQuickMatch,
            ),
          ),

          // Available battles or empty state
          if (availableBattles.isEmpty)
            SliverFillRemaining(
              child: _buildEmptyState(
                'No Available Battles',
                'Use Quick Match or create a new battle!',
                Icons.sports_esports_outlined,
                () => _createNewBattle(),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final battle = availableBattles[index];
                    return _buildBattleCard(battle, index, isAvailable: true);
                  },
                  childCount: availableBattles.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMyBattlesTab(EnhancedBattleProvider provider) {
    final myBattles = provider.userBattles;
    if (myBattles.isEmpty) {
      return _buildEmptyState(
        'No Active Battles',
        'Join a battle or create your own to get started!',
        Icons.person_outline,
        () => _createNewBattle(),
      );
    }

    return RefreshIndicator(
      onRefresh: () => provider.loadUserBattles(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: myBattles.length,
        itemBuilder: (context, index) {
          final battle = myBattles[index];
          return _buildBattleCard(battle, index, isAvailable: false);
        },
      ),
    );
  }

  Widget _buildBattleHistoryTab(EnhancedBattleProvider provider) {
    final battleHistory = provider.userBattles;
    if (battleHistory.isEmpty) {
      return _buildEmptyState(
        'No Battle History',
        'Complete your first battle to see your history here!',
        Icons.history,
        null,
      );
    }

    return RefreshIndicator(
      onRefresh: () => provider.loadUserBattles(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: battleHistory.length,
        itemBuilder: (context, index) {
          final battle = battleHistory[index];
          return _buildBattleHistoryCard(battle, index);
        },
      ),
    );
  }

  Widget _buildBattleCard(eb.EnhancedBattle battle, int index,
      {required bool isAvailable}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AppTheme.cardDecoration,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _joinBattle(battle),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _getBattleStatusColor(battle.status),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        _getBattleStatusText(battle.status),
                        style: TextStyle(
                          color: context.onPrimaryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getDifficultyColor(battle.difficulty.name),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        battle.difficulty.name.toUpperCase(),
                        style: TextStyle(
                          color: context.onPrimaryColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  battle.subject,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.quiz,
                      size: 16,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${battle.questions.length} questions',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.7),
                          ),
                    ),
                    const SizedBox(width: 16),
                    Icon(
                      Icons.timer,
                      size: 16,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${battle.timePerQuestion} sec/q',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.7),
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildPlayerAvatar(
                      battle.participants.isNotEmpty
                          ? battle.participants.first.username
                          : 'Player 1',
                      false,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'VS',
                      style: TextStyle(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.5),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildPlayerAvatar(
                      battle.participants.length > 1
                          ? battle.participants[1].username
                          : 'Waiting...',
                      false,
                      isEmpty: battle.participants.length < 2,
                    ),
                    const Spacer(),
                    if (isAvailable && battle.status == eb.BattleStatus.waiting)
                      ElevatedButton(
                        onPressed: () => _joinBattle(battle),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          foregroundColor: context.onPrimaryColor,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                        ),
                        child: const Text('Join'),
                      )
                    else if (!isAvailable &&
                        battle.status == eb.BattleStatus.active)
                      ElevatedButton(
                        onPressed: () => _continueBattle(battle),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.accentColor,
                          foregroundColor: context.onPrimaryColor,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                        ),
                        child: const Text('Continue'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBattleHistoryCard(eb.EnhancedBattle battle, int index) {
    final isWinner = battle.results?.winner?.isWinner ?? false;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AppTheme.cardDecoration,
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isWinner ? Icons.emoji_events : Icons.sports_esports,
                    color:
                        isWinner ? AppTheme.accentColor : context.textSecondary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    battle.subject,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const Spacer(),
                  Text(
                    _formatBattleDate(battle.createdAt),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.6),
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _buildPlayerAvatar(
                    battle.participants.isNotEmpty
                        ? battle.participants.first.username
                        : 'Player 1',
                    false,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${battle.results?.participants.isNotEmpty == true ? battle.results!.participants.first.score : 0}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    'VS',
                    style: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.5),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    '${battle.results?.participants.length == 2 ? battle.results!.participants[1].score : 0}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(width: 8),
                  _buildPlayerAvatar(
                    battle.participants.length > 1
                        ? battle.participants[1].username
                        : 'Unknown',
                    false,
                  ),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isWinner
                          ? AppTheme.successColor
                          : AppTheme.errorColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      isWinner ? 'WON' : 'LOST',
                      style: TextStyle(
                        color: context.onPrimaryColor,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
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

  Widget _buildPlayerAvatar(String name, bool isCurrentUser,
      {bool isEmpty = false}) {
    return CircleAvatar(
      radius: 16,
      backgroundColor: isEmpty
          ? context.dividerColor.withValues(alpha: 0.5)
          : isCurrentUser
              ? AppTheme.primaryColor
              : context.textSecondary,
      child: Text(
        isEmpty
            ? '?'
            : name.isNotEmpty
                ? name[0].toUpperCase()
                : '?',
        style: TextStyle(
          color: context.onPrimaryColor,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildEmptyState(
      String title, String message, IconData icon, VoidCallback? onAction) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 80,
            color: context.textSecondary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: context.textSecondary,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.textSecondary.withValues(alpha: 0.7),
                ),
            textAlign: TextAlign.center,
          ),
          if (onAction != null) ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.add),
              label: const Text('Create Battle'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: context.onPrimaryColor,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _getBattleStatusColor(eb.BattleStatus status) {
    switch (status) {
      case eb.BattleStatus.waiting:
        return AppTheme.warningColor;
      case eb.BattleStatus.active:
        return AppTheme.primaryColor;
      case eb.BattleStatus.completed:
        return AppTheme.successColor;
      case eb.BattleStatus.cancelled:
        return AppTheme.errorColor;
    }
  }

  String _getBattleStatusText(eb.BattleStatus status) {
    switch (status) {
      case eb.BattleStatus.waiting:
        return 'WAITING';
      case eb.BattleStatus.active:
        return 'ACTIVE';
      case eb.BattleStatus.completed:
        return 'COMPLETED';
      case eb.BattleStatus.cancelled:
        return 'CANCELLED';
    }
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return AppTheme.successColor;
      case 'medium':
        return AppTheme.warningColor;
      case 'hard':
        return AppTheme.errorColor;
      default:
        return context.textSecondary;
    }
  }

  String _formatBattleDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  void _joinBattle(eb.EnhancedBattle battle) {
    // ⭐ PHASE 2.2: Enhanced join feedback with loading states

    // Show loading dialog with animated progress
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.black87,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Animated loading spinner
                const SizedBox(
                  width: 60,
                  height: 60,
                  child: CircularProgressIndicator(
                    strokeWidth: 4,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                  ),
                ),
                const SizedBox(height: 20),
                // Progress message
                const Text(
                  'Joining Battle...',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Connecting to ${battle.name}',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                // Animated dots
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(seconds: 2),
                  builder: (context, value, child) {
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (index) {
                        final delay = index * 0.33;
                        final dotValue = (value - delay).clamp(0.0, 1.0);
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: dotValue),
                          ),
                        );
                      }),
                    );
                  },
                  onEnd: () {
                    // Loop animation
                    if (mounted) {
                      setState(() {});
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Attempt to join battle
    context.read<EnhancedBattleProvider>().joinBattle(battle.id).then((result) {
      if (!mounted) return;

      // Close loading dialog
      Navigator.of(context).pop();

      if (result == null) {
        // ⭐ SUCCESS: Show match found confirmation
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => Dialog(
            backgroundColor: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Success icon with animation
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.elasticOut,
                    builder: (context, value, child) {
                      return Transform.scale(
                        scale: value,
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.green.withValues(alpha: 0.2),
                            border: Border.all(color: Colors.green, width: 3),
                          ),
                          child: const Icon(
                            Icons.check_circle,
                            color: Colors.green,
                            size: 50,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    '🎉 Battle Joined!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Entering "${battle.name}"...',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );

        // Wait 1.5 seconds to show success, then navigate
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (!mounted) return;
          Navigator.of(context).pop(); // Close success dialog
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => BattleScreen(
                battleId: battle.id,
                subject: battle.subject,
                difficulty: battle.difficulty.name,
              ),
            ),
          );
        });
      } else {
        // ⭐ ERROR: Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(result),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }).catchError((error) {
      if (!mounted) return;
      Navigator.of(context).pop(); // Close loading dialog

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to join battle: $error'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    });
  }

  void _continueBattle(eb.EnhancedBattle battle) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BattleScreen(
          battleId: battle.id,
          subject: battle.subject,
          difficulty: battle.difficulty.name,
        ),
      ),
    );
  }

  void _createNewBattle() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const CreateBattleWizardScreen(), // ⭐ P1.1: New wizard
      ),
    );
  }

  /// ⭐ P3.1: Start quick match
  void _startQuickMatch() {
    // Show subject selection dialog first
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quick Match'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select a subject for quick match:'),
            const SizedBox(height: 16),
            _buildSubjectOption('Mathematics'),
            _buildSubjectOption('Science'),
            _buildSubjectOption('History'),
            _buildSubjectOption('English'),
            _buildSubjectOption('Geography'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectOption(String subject) {
    return ListTile(
      title: Text(subject),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: () {
        Navigator.pop(context); // Close dialog
        _navigateToQuickMatch(subject);
      },
    );
  }

  void _navigateToQuickMatch(String subject) {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to use Quick Match'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MatchmakingQueueScreen(
          subject: subject,
          difficulty: eb.BattleDifficulty.medium, // Default to medium
          userId: userId,
        ),
      ),
    );
  }
}
