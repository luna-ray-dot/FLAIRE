// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/enhanced_battle_provider.dart';
import '../../models/enhanced_battle.dart';
import 'spectator_battle_screen.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/ui/glass_card.dart';

class SpectatorHomeScreen extends StatefulWidget {
  const SpectatorHomeScreen({super.key});

  @override
  State<SpectatorHomeScreen> createState() => _SpectatorHomeScreenState();
}

class _SpectatorHomeScreenState extends State<SpectatorHomeScreen> {
  String _selectedFilter = 'all';
  String _selectedSort = 'recent';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EnhancedBattleProvider>().loadPublicBattles();
    });
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Spectate Battles',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              setState(() {
                _selectedSort = value;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'recent',
                child: Text('Most Recent'),
              ),
              const PopupMenuItem(
                value: 'popular',
                child: Text('Most Popular'),
              ),
              const PopupMenuItem(
                value: 'players',
                child: Text('Most Players'),
              ),
            ],
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Column(
          children: [
            _buildFilterChips(),
            Expanded(
              child: Consumer<EnhancedBattleProvider>(
                builder: (context, provider, child) {
                  if (provider.isLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final spectatableBattles =
                      _filterAndSortBattles(provider.publicBattles);

                  if (spectatableBattles.isEmpty) {
                    return _buildEmptyState();
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: spectatableBattles.length,
                    itemBuilder: (context, index) {
                      final battle = spectatableBattles[index];
                      return _buildBattleCard(battle, provider);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildFilterChip('all', 'All Battles'),
            const SizedBox(width: 8),
            _buildFilterChip('active', 'Active'),
            const SizedBox(width: 8),
            _buildFilterChip('waiting', 'Waiting'),
            const SizedBox(width: 8),
            _buildFilterChip('popular', 'Popular'),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _selectedFilter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = value;
        });
      },
      selectedColor: Colors.deepPurple.withValues(alpha: 0.2),
      checkmarkColor: Colors.deepPurple,
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.visibility_off,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 24),
            Text(
              'No Battles to Spectate',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'There are no active public battles at the moment. Check back later!',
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

  Widget _buildBattleCard(
      EnhancedBattle battle, EnhancedBattleProvider provider) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _spectateBattle(battle, provider),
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
                      color: _getStatusColor(battle.status),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _getStatusText(battle.status),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Icon(Icons.people, color: Colors.grey[600], size: 16),
                      const SizedBox(width: 4),
                      Text(
                        '${battle.participants.length}/${battle.maxPlayers}',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                battle.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                battle.subject,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.quiz, color: Colors.grey[600], size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '${battle.questionCount} questions',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.timer, color: Colors.grey[600], size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '${battle.timePerQuestion}s per question',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.visibility, color: Colors.grey[600], size: 16),
                  const SizedBox(width: 4),
                  Text(
                    'Spectate',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: () => _spectateBattle(battle, provider),
                    icon: const Icon(Icons.visibility, size: 16),
                    label: const Text('Watch'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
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

  List<EnhancedBattle> _filterAndSortBattles(List<EnhancedBattle> battles) {
    List<EnhancedBattle> filtered = battles;

    // Apply filter
    switch (_selectedFilter) {
      case 'active':
        filtered =
            battles.where((b) => b.status == BattleStatus.active).toList();
        break;
      case 'waiting':
        filtered =
            battles.where((b) => b.status == BattleStatus.waiting).toList();
        break;
      case 'popular':
        filtered = battles.where((b) => b.participants.length >= 4).toList();
        break;
      default:
        filtered = battles;
    }

    // Apply sorting
    switch (_selectedSort) {
      case 'recent':
        filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case 'popular':
        filtered.sort(
            (a, b) => b.participants.length.compareTo(a.participants.length));
        break;
      case 'players':
        filtered.sort(
            (a, b) => b.participants.length.compareTo(a.participants.length));
        break;
    }

    return filtered;
  }

  Color _getStatusColor(BattleStatus status) {
    switch (status) {
      case BattleStatus.waiting:
        return Colors.blue;
      case BattleStatus.active:
        return Colors.green;
      case BattleStatus.completed:
        return Colors.grey;
      case BattleStatus.cancelled:
        return Colors.red;
    }
  }

  String _getStatusText(BattleStatus status) {
    switch (status) {
      case BattleStatus.waiting:
        return 'WAITING';
      case BattleStatus.active:
        return 'ACTIVE';
      case BattleStatus.completed:
        return 'COMPLETED';
      case BattleStatus.cancelled:
        return 'CANCELLED';
    }
  }

  void _spectateBattle(EnhancedBattle battle, EnhancedBattleProvider provider) {
    provider.joinAsSpectator(battle.id).then((error) {
      if (error == null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SpectatorBattleScreen(battle: battle),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: Colors.red,
          ),
        );
      }
    });
  }
}
