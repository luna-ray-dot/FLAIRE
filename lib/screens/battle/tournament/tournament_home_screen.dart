// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../theme/app_theme.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/animations/animated_card.dart';
import '../../../widgets/ui/glass_card.dart';

class TournamentHomeScreen extends StatefulWidget {
  const TournamentHomeScreen({super.key});

  @override
  State<TournamentHomeScreen> createState() => _TournamentHomeScreenState();
}

class _TournamentHomeScreenState extends State<TournamentHomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(
            'Tournaments',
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
              'Active Tournaments',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                children: [
                  _buildTournamentCard(
                    title: 'Weekly Championship',
                    subtitle: 'Starts in 2 days',
                    participants: 156,
                    prize: '1000 Study Coins',
                    status: 'Upcoming',
                    color: AppTheme.accentColor,
                  ),
                  _buildTournamentCard(
                    title: 'Math Masters',
                    subtitle: 'Mathematics focused',
                    participants: 89,
                    prize: '500 Study Coins',
                    status: 'Active',
                    color: Colors.blue,
                  ),
                  _buildTournamentCard(
                    title: 'Science Challenge',
                    subtitle: 'All science subjects',
                    participants: 234,
                    prize: '750 Study Coins',
                    status: 'Active',
                    color: Colors.green,
                  ),
                  _buildTournamentCard(
                    title: 'History Heroes',
                    subtitle: 'World history',
                    participants: 67,
                    prize: '300 Study Coins',
                    status: 'Upcoming',
                    color: Colors.purple,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTournamentCard({
    required String title,
    required String subtitle,
    required int participants,
    required String prize,
    required String status,
    required Color color,
  }) {
    return AnimatedCard(
      onTap: () => _joinTournament(title),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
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
                    color: status == 'Active' ? Colors.green : Colors.orange,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    status,
                    style: const TextStyle(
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
              subtitle,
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
                    const Icon(Icons.people, size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text('$participants participants'),
                  ],
                ),
                Row(
                  children: [
                    const Icon(Icons.monetization_on,
                        size: 16, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(prize),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _joinTournament(String tournamentName) {
    final authProvider = context.read<AuthProvider>();

    // Check if user is authenticated
    if (authProvider.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to join tournaments'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Show confirmation dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Join $tournamentName?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Are you sure you want to join this tournament?'),
            const SizedBox(height: 16),
            const Text(
              'Tournament Details:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('• Compete against other players'),
            const Text('• Win study coins and badges'),
            const Text('• Climb the leaderboard'),
            const Text('• Track your tournament progress'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _confirmJoinTournament(tournamentName, authProvider.user!.id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
            ),
            child: const Text('Join Tournament'),
          ),
        ],
      ),
    );
  }

  void _confirmJoinTournament(String tournamentName, String userId) {
    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    // Simulate API call
    Future.delayed(const Duration(seconds: 1), () {
      Navigator.pop(context); // Close loading

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Successfully joined $tournamentName!'),
          backgroundColor: Colors.green,
          action: SnackBarAction(
            label: 'View',
            textColor: Colors.white,
            onPressed: () {
              // Navigate to tournament details
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(tournamentName),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Tournament Information',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      const Text('Status: In Progress'),
                      const Text('Participants: 16/32'),
                      const Text('Format: Single Elimination'),
                      const Text('Prize Pool: 1000 XP'),
                      const SizedBox(height: 12),
                      const Text('Next Match: In 15 minutes'),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    'Tournament bracket viewer coming in next update!')),
                          );
                        },
                        icon: const Icon(Icons.view_list),
                        label: const Text('View Bracket'),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );
    });
  }
}
