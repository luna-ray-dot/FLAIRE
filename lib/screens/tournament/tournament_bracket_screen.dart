import 'package:flutter/material.dart';
import '../../services/tournament_service.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../navigation/app_router.dart';

class TournamentBracketScreen extends StatefulWidget {
  const TournamentBracketScreen({
    super.key,
    required this.tournament,
  });
  final Tournament tournament;

  @override
  State<TournamentBracketScreen> createState() =>
      _TournamentBracketScreenState();
}

class _TournamentBracketScreenState extends State<TournamentBracketScreen> {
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
              '${widget.tournament.name} - Bracket',
              style: glassTextStyle(
                ResponsiveTypography.headline1(context),
                color: theme.colorScheme.onSurface,
              ),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: IconThemeData(color: theme.colorScheme.onSurface),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTournamentInfo(),
                const SizedBox(height: 20),
                _buildBracketView(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTournamentInfo() {
    return Card(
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
                    color: _getStatusColor(widget.tournament.status),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _getStatusText(widget.tournament.status),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  'Round ${widget.tournament.currentRound}/${widget.tournament.totalRounds}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              widget.tournament.name,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${widget.tournament.participants.length} participants • ${widget.tournament.type.name}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBracketView() {
    if (widget.tournament.matches.isEmpty) {
      return _buildEmptyBracket();
    }

    switch (widget.tournament.type) {
      case TournamentType.singleElimination:
        return _buildSingleEliminationBracket();
      case TournamentType.doubleElimination:
        return _buildDoubleEliminationBracket();
      case TournamentType.roundRobin:
        return _buildRoundRobinBracket();
      case TournamentType.swiss:
        return _buildSwissBracket();
    }
  }

  Widget _buildEmptyBracket() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(
              Icons.sports_esports,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'Bracket Not Available',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'The tournament bracket will be generated when the tournament starts.',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSingleEliminationBracket() {
    final rounds = _groupMatchesByRound();

    return Column(
      children: [
        const Text(
          'Single Elimination Bracket',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: rounds.entries.map((entry) {
              return _buildRoundColumn(entry.key, entry.value);
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildDoubleEliminationBracket() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBracketHeader('Double Elimination Tournament'),
          const SizedBox(height: 20),
          _buildWinnerBracket(),
          const SizedBox(height: 20),
          _buildLoserBracket(),
          const SizedBox(height: 20),
          _buildGrandFinals(),
        ],
      ),
    );
  }

  Widget _buildRoundRobinBracket() {
    final matches = widget.tournament.matches;

    return Column(
      children: [
        const Text(
          'Round Robin Matches',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ...matches.map((match) => _buildMatchCard(match)),
      ],
    );
  }

  Widget _buildSwissBracket() {
    final rounds = _groupMatchesByRound();

    return Column(
      children: [
        const Text(
          'Swiss System Rounds',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ...rounds.entries.map((entry) {
          return _buildSwissRound(entry.key, entry.value);
        }),
      ],
    );
  }

  Widget _buildRoundColumn(int round, List<TournamentMatch> matches) {
    return Container(
      width: 200,
      margin: const EdgeInsets.only(right: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.deepPurple,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                _getRoundName(round),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...matches.map((match) => _buildMatchCard(match)),
        ],
      ),
    );
  }

  Widget _buildSwissRound(int round, List<TournamentMatch> matches) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Round $round',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...matches.map((match) => _buildMatchCard(match)),
          ],
        ),
      ),
    );
  }

  Widget _buildMatchCard(TournamentMatch match) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
        color: _getMatchColor(match.status),
      ),
      child: Column(
        children: [
          _buildPlayerRow(
              match.player1, match.player1Score, match.winner == match.player1),
          const SizedBox(height: 8),
          Container(
            height: 1,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 8),
          _buildPlayerRow(
              match.player2, match.player2Score, match.winner == match.player2),
          if (match.status == MatchStatus.completed) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Completed',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _viewPlayerProfile(String userId) {
    Navigator.pushNamed(
      context,
      AppRouter.userProfileRoute,
      arguments: {'userId': userId},
    );
  }

  Widget _buildPlayerRow(
      TournamentParticipant? player, int? score, bool isWinner) {
    if (player == null) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.help, size: 16, color: Colors.grey),
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Bye',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return InkWell(
      onTap: () => _viewPlayerProfile(player.userId),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: isWinner ? Colors.green : Colors.deepPurple,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  player.username.substring(0, 1).toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    player.username,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight:
                          isWinner ? FontWeight.bold : FontWeight.normal,
                      color: isWinner ? Colors.green : Colors.black,
                    ),
                  ),
                  Text(
                    'Level ${player.level}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            if (score != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isWinner
                      ? Colors.green.withValues(alpha: 0.1)
                      : Colors.grey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  score.toString(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isWinner ? Colors.green : Colors.grey[600],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Map<int, List<TournamentMatch>> _groupMatchesByRound() {
    final Map<int, List<TournamentMatch>> rounds = {};

    for (final match in widget.tournament.matches) {
      rounds.putIfAbsent(match.round, () => []).add(match);
    }

    return rounds;
  }

  String _getRoundName(int round) {
    if (round == 1) return 'Round 1';
    if (round == 2) return 'Quarterfinals';
    if (round == 3) return 'Semifinals';
    if (round == 4) return 'Finals';
    return 'Round $round';
  }

  Color _getMatchColor(MatchStatus status) {
    switch (status) {
      case MatchStatus.pending:
        return Colors.grey[50]!;
      case MatchStatus.active:
        return Colors.blue[50]!;
      case MatchStatus.completed:
        return Colors.green[50]!;
    }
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

  Widget _buildBracketHeader(String title) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(
              Icons.emoji_events,
              color: Colors.amber,
              size: 32,
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWinnerBracket() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Winner\'s Bracket',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildBracketRound('Round 1', [
              {
                'player1': 'Player A',
                'player2': 'Player B',
                'winner': 'Player A'
              },
              {
                'player1': 'Player C',
                'player2': 'Player D',
                'winner': 'Player C'
              },
              {
                'player1': 'Player E',
                'player2': 'Player F',
                'winner': 'Player E'
              },
              {
                'player1': 'Player G',
                'player2': 'Player H',
                'winner': 'Player G'
              },
            ]),
            const SizedBox(height: 16),
            _buildBracketRound('Round 2', [
              {
                'player1': 'Player A',
                'player2': 'Player C',
                'winner': 'Player A'
              },
              {
                'player1': 'Player E',
                'player2': 'Player G',
                'winner': 'Player E'
              },
            ]),
            const SizedBox(height: 16),
            _buildBracketRound('Winner\'s Final', [
              {
                'player1': 'Player A',
                'player2': 'Player E',
                'winner': 'Player A'
              },
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildLoserBracket() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Loser\'s Bracket',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildBracketRound('Loser\'s Round 1', [
              {
                'player1': 'Player B',
                'player2': 'Player D',
                'winner': 'Player B'
              },
              {
                'player1': 'Player F',
                'player2': 'Player H',
                'winner': 'Player F'
              },
            ]),
            const SizedBox(height: 16),
            _buildBracketRound('Loser\'s Round 2', [
              {
                'player1': 'Player B',
                'player2': 'Player C',
                'winner': 'Player C'
              },
              {
                'player1': 'Player F',
                'player2': 'Player G',
                'winner': 'Player G'
              },
            ]),
            const SizedBox(height: 16),
            _buildBracketRound('Loser\'s Round 3', [
              {
                'player1': 'Player C',
                'player2': 'Player G',
                'winner': 'Player C'
              },
            ]),
            const SizedBox(height: 16),
            _buildBracketRound('Loser\'s Final', [
              {
                'player1': 'Player C',
                'player2': 'Player E',
                'winner': 'Player E'
              },
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildGrandFinals() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Grand Finals',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildBracketRound('Grand Final', [
              {
                'player1': 'Player A',
                'player2': 'Player E',
                'winner': 'Player A'
              },
            ]),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.amber[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.emoji_events,
                    color: Colors.amber[700],
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Champion: Player A',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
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

  Widget _buildBracketRound(
      String roundName, List<Map<String, String>> matches) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          roundName,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.deepPurple,
          ),
        ),
        const SizedBox(height: 8),
        ...matches.map((match) => _buildDemoMatchCard(match)),
      ],
    );
  }

  Widget _buildDemoMatchCard(Map<String, String> match) {
    final isWinner1 = match['winner'] == match['player1'];
    final isWinner2 = match['winner'] == match['player2'];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  match['player1']!,
                  style: TextStyle(
                    fontWeight: isWinner1 ? FontWeight.bold : FontWeight.normal,
                    color: isWinner1 ? Colors.green : Colors.black,
                  ),
                ),
              ),
              if (isWinner1)
                const Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 16,
                ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  match['player2']!,
                  style: TextStyle(
                    fontWeight: isWinner2 ? FontWeight.bold : FontWeight.normal,
                    color: isWinner2 ? Colors.green : Colors.black,
                  ),
                ),
              ),
              if (isWinner2)
                const Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 16,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
