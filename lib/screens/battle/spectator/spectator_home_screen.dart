// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/animations/animated_card.dart';
import '../../../widgets/ui/glass_card.dart';
import '../../../models/enhanced_battle.dart';
import '../../spectator/spectator_battle_screen.dart';

class SpectatorHomeScreen extends StatefulWidget {
  const SpectatorHomeScreen({super.key});

  @override
  State<SpectatorHomeScreen> createState() => _SpectatorHomeScreenState();
}

class _SpectatorHomeScreenState extends State<SpectatorHomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(
            'Spectate Battles',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!,
              color: Colors.white,
            ),
          ),
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
          backgroundColor: AppTheme.primaryColor),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Live Battles',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                children: [
                  _buildBattleCard(
                    title: 'Math Championship Final',
                    participants: ['Alice', 'Bob', 'Charlie'],
                    subject: 'Mathematics',
                    difficulty: 'Hard',
                    timeRemaining: '5:23',
                    viewers: 1247,
                  ),
                  _buildBattleCard(
                    title: 'Science Showdown',
                    participants: ['David', 'Eve'],
                    subject: 'Physics',
                    difficulty: 'Medium',
                    timeRemaining: '12:45',
                    viewers: 892,
                  ),
                  _buildBattleCard(
                    title: 'History Battle',
                    participants: ['Frank', 'Grace', 'Henry', 'Ivy'],
                    subject: 'World History',
                    difficulty: 'Easy',
                    timeRemaining: '8:12',
                    viewers: 456,
                  ),
                  _buildBattleCard(
                    title: 'Chemistry Challenge',
                    participants: ['Jack', 'Kate'],
                    subject: 'Chemistry',
                    difficulty: 'Hard',
                    timeRemaining: '3:56',
                    viewers: 678,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBattleCard({
    required String title,
    required List<String> participants,
    required String subject,
    required String difficulty,
    required String timeRemaining,
    required int viewers,
  }) {
    return AnimatedCard(
      onTap: () => _spectateBattle(title),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.blue.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'LIVE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Participants: ${participants.join(', ')}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.school, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(subject),
                  ],
                ),
                Row(
                  children: [
                    const Icon(Icons.timer, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(timeRemaining),
                  ],
                ),
                Row(
                  children: [
                    const Icon(Icons.visibility, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text('$viewers'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _getDifficultyColor(difficulty).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                difficulty,
                style: TextStyle(
                  color: _getDifficultyColor(difficulty),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'hard':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  void _spectateBattle(String battleName) {
    // Navigate to spectator view with battle details
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Spectate: $battleName'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Live Battle Information',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              const Text('Status: Round 3 of 5'),
              const Text('Viewers: 142'),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              const Text('Current Scores:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Player 1: 850 pts'),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text('Leading',
                        style: TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text('Player 2: 720 pts'),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              const Text(
                'Features:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text('✓ Real-time score updates'),
              const Text('✓ Live question feed'),
              const Text('✓ Spectator chat'),
              const Text('✓ Player statistics'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);

              // Create a mock battle object for spectating
              final mockBattle = EnhancedBattle(
                id: 'spectator_${DateTime.now().millisecondsSinceEpoch}',
                name: battleName,
                type: BattleType.quick,
                creatorId: 'mock_creator',
                subject: 'Mixed Subjects',
                questionCount: 10,
                difficulty: BattleDifficulty.medium,
                timePerQuestion: 30,
                maxPlayers: 4,
                access: BattleAccess.public,
                status: BattleStatus.active,
                mode: BattleMode.simultaneous,
                questions: const [],
                participants: const [],
                settings: const BattleSettings(
                  enableGrading: true,
                  modifiers: [BattleModifier.lifelines],
                  allowLateJoins: false,
                  enableHandicap: false,
                ),
                createdAt: DateTime.now(),
                startedAt: DateTime.now(),
              );

              // Navigate to spectator battle screen
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      SpectatorBattleScreen(battle: mockBattle),
                ),
              );
            },
            child: const Text('Join as Spectator'),
          ),
        ],
      ),
    );
  }
}
