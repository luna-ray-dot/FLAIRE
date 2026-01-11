import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/enhanced_battle_provider.dart';
import '../../services/tournament_service.dart';
import 'create_tournament_screen.dart';
import 'tournament_detail_screen.dart';
import 'tournament_bracket_screen.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class TournamentHomeScreen extends StatefulWidget {
  const TournamentHomeScreen({super.key});

  @override
  State<TournamentHomeScreen> createState() => _TournamentHomeScreenState();
}

class _TournamentHomeScreenState extends State<TournamentHomeScreen>
    with SingleTickerProviderStateMixin {
  int _selectedTab = 0;
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(length: 3, vsync: this, initialIndex: _selectedTab);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EnhancedBattleProvider>().loadActiveTournaments();
      context.read<EnhancedBattleProvider>().loadUserTournaments();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Stack(
      children: [
        // 🎨 Onboarding-style gradient background
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                theme.colorScheme.primary.withValues(alpha: 0.15),
                theme.colorScheme.secondary.withValues(alpha: 0.12),
                theme.colorScheme.tertiary.withValues(alpha: 0.1),
              ],
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: Text(
              'Tournaments',
              style: glassTextStyle(
                ResponsiveTypography.headline1(context),
                color: theme.colorScheme.onSurface,
              ),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
            foregroundColor: theme.colorScheme.onSurface,
            actions: [
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CreateTournamentScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          body: Column(
            children: [
              _buildTabBar(),
              Expanded(
                child: _buildTabContent(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTabBar() {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        onTap: (index) {
          if (!mounted) return;
          setState(() {
            _selectedTab = index;
          });
        },
        labelColor: theme.colorScheme.primary,
        unselectedLabelColor:
            theme.colorScheme.onSurface.withValues(alpha: 0.6),
        indicatorColor: theme.colorScheme.primary,
        indicator: BoxDecoration(
          color: theme.colorScheme.primary.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        tabs: const [
          Tab(text: 'Active'),
          Tab(text: 'My Tournaments'),
          Tab(text: 'Create'),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    switch (_selectedTab) {
      case 0:
        return _buildActiveTournaments();
      case 1:
        return _buildMyTournaments();
      case 2:
        return _buildCreateTournament();
      default:
        return _buildActiveTournaments();
    }
  }

  Widget _buildActiveTournaments() {
    return Consumer<EnhancedBattleProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (provider.activeTournaments.isEmpty) {
          return _buildEmptyState(
            'No Active Tournaments',
            'There are no active tournaments at the moment. Create one to get started!',
            Icons.emoji_events,
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: provider.activeTournaments.length,
          itemBuilder: (context, index) {
            final tournament = provider.activeTournaments[index];
            return _buildTournamentCard(tournament, provider);
          },
        );
      },
    );
  }

  Widget _buildMyTournaments() {
    return Consumer<EnhancedBattleProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (provider.userTournaments.isEmpty) {
          return _buildEmptyState(
            'No Tournaments',
            'You haven\'t joined any tournaments yet. Join an active tournament to get started!',
            Icons.person,
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: provider.userTournaments.length,
          itemBuilder: (context, index) {
            final tournament = provider.userTournaments[index];
            return _buildTournamentCard(tournament, provider);
          },
        );
      },
    );
  }

  Widget _buildCreateTournament() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Create a Tournament',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Organize competitive battles with your friends and other players.',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CreateTournamentScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Create Tournament'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          _buildTournamentTypes(),
        ],
      ),
    );
  }

  Widget _buildTournamentTypes() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tournament Types',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        _buildTournamentTypeCard(
          'Single Elimination',
          'Classic knockout tournament. Lose once and you\'re out!',
          Icons.sports_esports,
          Colors.red,
        ),
        const SizedBox(height: 12),
        _buildTournamentTypeCard(
          'Double Elimination',
          'Get a second chance! Lose twice before elimination.',
          Icons.refresh,
          Colors.orange,
        ),
        const SizedBox(height: 12),
        _buildTournamentTypeCard(
          'Round Robin',
          'Everyone plays everyone. Most wins takes the crown!',
          Icons.group,
          Colors.blue,
        ),
        const SizedBox(height: 12),
        _buildTournamentTypeCard(
          'Swiss System',
          'Pair players with similar records. Fair and competitive!',
          Icons.balance,
          Colors.green,
        ),
      ],
    );
  }

  Widget _buildTournamentTypeCard(
      String title, String description, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTournamentCard(
      Tournament tournament, EnhancedBattleProvider provider) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  TournamentDetailScreen(tournament: tournament),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getStatusColor(tournament.status),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _getStatusText(tournament.status),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.deepPurple.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      tournament.type.name.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.deepPurple,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                tournament.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tournament.description,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.people, color: Colors.grey[600], size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '${tournament.participants.length}/${tournament.maxParticipants}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.quiz, color: Colors.grey[600], size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '${tournament.questionsPerMatch} questions',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  const Spacer(),
                  if (tournament.status == TournamentStatus.registration)
                    ElevatedButton(
                      onPressed: () => _joinTournament(tournament, provider),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                      ),
                      child: const Text('Join'),
                    )
                  else if (tournament.status == TournamentStatus.active)
                    ElevatedButton(
                      onPressed: () => _viewBracket(tournament),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                      ),
                      child: const Text('View Bracket'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(String title, String message, IconData icon) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[500],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(TournamentStatus status) {
    switch (status) {
      case TournamentStatus.registration:
        return Colors.blue;
      case TournamentStatus.active:
        return Colors.green;
      case TournamentStatus.completed:
        return Colors.grey;
      case TournamentStatus.cancelled:
        return Colors.red;
    }
  }

  String _getStatusText(TournamentStatus status) {
    switch (status) {
      case TournamentStatus.registration:
        return 'REGISTRATION';
      case TournamentStatus.active:
        return 'ACTIVE';
      case TournamentStatus.completed:
        return 'COMPLETED';
      case TournamentStatus.cancelled:
        return 'CANCELLED';
    }
  }

  void _joinTournament(Tournament tournament, EnhancedBattleProvider provider) {
    final messenger = ScaffoldMessenger.of(context);
    provider.joinTournament(tournament.id).then((error) {
      if (error == null) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Successfully joined tournament!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: Colors.red,
          ),
        );
      }
    });
  }

  void _viewBracket(Tournament tournament) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TournamentBracketScreen(tournament: tournament),
      ),
    );
  }
}
