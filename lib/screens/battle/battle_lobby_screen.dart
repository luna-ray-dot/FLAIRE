// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../theme/app_theme.dart';
import '../../providers/enhanced_battle_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../models/enhanced_battle.dart' as eb;
import '../../widgets/animations/animated_card.dart';
import 'battle_screen.dart';
import '../battle/create_enhanced_battle_screen.dart';

class BattleLobbyScreen extends StatefulWidget {
  const BattleLobbyScreen({super.key});

  @override
  State<BattleLobbyScreen> createState() => _BattleLobbyScreenState();
}

class _BattleLobbyScreenState extends State<BattleLobbyScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EnhancedBattleProvider>().initialize();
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
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CreateEnhancedBattleScreen(),
                ),
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white.withValues(alpha: 0.7),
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
    if (availableBattles.isEmpty) {
      return _buildEmptyState(
        'No Available Battles',
        'Create a new battle or wait for others to join!',
        Icons.sports_esports_outlined,
        () => _createNewBattle(),
      );
    }

    return RefreshIndicator(
      onRefresh: () => provider.loadPublicBattles(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: availableBattles.length,
        itemBuilder: (context, index) {
          final battle = availableBattles[index];
          return AnimatedCard(
            child: _buildBattleCard(battle, index, isAvailable: true),
          ).animate().fadeIn(delay: Duration(milliseconds: index * 100));
        },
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
          return AnimatedCard(
            child: _buildBattleCard(battle, index, isAvailable: false),
          ).animate().fadeIn(delay: Duration(milliseconds: index * 100));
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
          return AnimatedCard(
            child: _buildBattleHistoryCard(battle, index),
          ).animate().fadeIn(delay: Duration(milliseconds: index * 100));
        },
      ),
    );
  }

  Widget _buildBattleCard(eb.EnhancedBattle battle, int index,
      {required bool isAvailable}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          onTap: () => _joinBattle(battle),
          borderRadius: BorderRadius.circular(12),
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
                        style: const TextStyle(
                          color: Colors.white,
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
                        style: const TextStyle(
                          color: Colors.white,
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
                          foregroundColor: Colors.white,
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
                          foregroundColor: Colors.white,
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
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isWinner ? Icons.emoji_events : Icons.sports_esports,
                    color: isWinner ? AppTheme.accentColor : Colors.grey,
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
                      style: const TextStyle(
                        color: Colors.white,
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
          ? Colors.grey.withValues(alpha: 0.3)
          : isCurrentUser
              ? AppTheme.primaryColor
              : Colors.grey,
      child: Text(
        isEmpty
            ? '?'
            : name.isNotEmpty
                ? name[0].toUpperCase()
                : '?',
        style: const TextStyle(
          color: Colors.white,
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
            color: Colors.grey.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.grey,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey.withValues(alpha: 0.7),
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
                foregroundColor: Colors.white,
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
        return Colors.grey;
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
    context.read<EnhancedBattleProvider>().joinBattle(battle.id).then((result) {
      if (!mounted) return;
      if (result == null) {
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
        builder: (context) => const CreateEnhancedBattleScreen(),
      ),
    );
  }
}
