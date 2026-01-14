import 'dart:async';
import 'package:flutter/material.dart';
import '../services/team_battle_service.dart';
import '../services/team_statistics_service.dart';
import '../utils/logger.dart';

/// Team Battle Integration Helper
///
/// Bridges team battle functionality with existing battle UI.
/// Provides unified interface for both solo and team battles.
class TeamBattleIntegration {
  final TeamBattleService _teamBattleService = TeamBattleService();

  // ============================================================================
  // BATTLE MODE DETECTION
  // ============================================================================

  /// Check if a battle is a team battle
  Future<bool> isTeamBattle(String battleId) async {
    try {
      final battle = await _teamBattleService.watchBattle(battleId).first;
      return battle.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Get team info for a user in a battle
  Future<TeamBattleInfo?> getTeamBattleInfo(
      String battleId, String userId) async {
    try {
      final battleData = await _teamBattleService.watchBattle(battleId).first;
      if (battleData.isEmpty) return null;

      final team1Members = List<String>.from(battleData['team1Members'] ?? []);
      final team2Members = List<String>.from(battleData['team2Members'] ?? []);

      final isTeam1 = team1Members.contains(userId);
      final isTeam2 = team2Members.contains(userId);

      if (!isTeam1 && !isTeam2) return null;

      return TeamBattleInfo(
        battleId: battleId,
        teamNumber: isTeam1 ? 1 : 2,
        teamId: isTeam1 ? battleData['team1Id'] : battleData['team2Id'],
        opponentTeamId: isTeam1 ? battleData['team2Id'] : battleData['team1Id'],
        teamName: isTeam1 ? battleData['team1Name'] : battleData['team2Name'],
        opponentTeamName:
            isTeam1 ? battleData['team2Name'] : battleData['team1Name'],
        teamMembers: isTeam1 ? team1Members : team2Members,
        opponentMembers: isTeam1 ? team2Members : team1Members,
        teamScore:
            (isTeam1 ? battleData['team1Score'] : battleData['team2Score']) ??
                0,
        opponentScore:
            (isTeam1 ? battleData['team2Score'] : battleData['team1Score']) ??
                0,
      );
    } catch (e) {
      Logger.error('Failed to get team battle info: $e');
      return null;
    }
  }

  // ============================================================================
  // TEAM STATUS WIDGETS
  // ============================================================================

  /// Build team status indicator for battle UI
  Widget buildTeamStatusBar({
    required TeamBattleInfo teamInfo,
    required Map<String, MemberContribution> contributions,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.blue.withValues(alpha: 0.2),
            Colors.purple.withValues(alpha: 0.2),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          // Team name and score
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  teamInfo.teamName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Score: ${teamInfo.teamScore}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          // VS indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'VS',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          // Opponent team
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  teamInfo.opponentTeamName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Score: ${teamInfo.opponentScore}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Build team members status indicators
  Widget buildTeamMembersStatus({
    required List<String> memberIds,
    required Map<String, MemberContribution> contributions,
    required int currentQuestionIndex,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Team Members',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: memberIds.map((memberId) {
              final contribution = contributions[memberId];
              final hasAnswered = contribution != null &&
                  contribution.questionsAnswered > currentQuestionIndex;

              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: hasAnswered
                      ? Colors.green.withValues(alpha: 0.3)
                      : Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: hasAnswered
                        ? Colors.green
                        : Colors.white.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      hasAnswered ? Icons.check_circle : Icons.pending,
                      color: hasAnswered ? Colors.green : Colors.white60,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      contribution?.username ?? 'Member',
                      style: TextStyle(
                        color: hasAnswered ? Colors.white : Colors.white60,
                        fontSize: 12,
                        fontWeight:
                            hasAnswered ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  /// Build real-time contributions leaderboard
  Widget buildContributionsLeaderboard({
    required Map<String, MemberContribution> contributions,
    required String currentUserId,
  }) {
    final sortedContributions = contributions.entries.toList()
      ..sort((a, b) => b.value.pointsEarned.compareTo(a.value.pointsEarned));

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.leaderboard, color: Colors.amber, size: 20),
              SizedBox(width: 8),
              Text(
                'Team Contributions',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...sortedContributions.take(5).map((entry) {
            final isCurrentUser = entry.key == currentUserId;
            final contribution = entry.value;
            final accuracy = contribution.questionsAnswered > 0
                ? (contribution.correctAnswers /
                        contribution.questionsAnswered *
                        100)
                    .round()
                : 0;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isCurrentUser
                    ? Colors.blue.withValues(alpha: 0.3)
                    : Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: isCurrentUser
                    ? Border.all(color: Colors.blue, width: 2)
                    : null,
              ),
              child: Row(
                children: [
                  // Rank badge
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _getRankColor(sortedContributions.indexOf(entry)),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '#${sortedContributions.indexOf(entry) + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Username
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          contribution.username,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: isCurrentUser
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        Text(
                          '$accuracy% accuracy',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Points
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          '${contribution.pointsEarned}',
                          style: const TextStyle(
                            color: Colors.amber,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Color _getRankColor(int index) {
    switch (index) {
      case 0:
        return Colors.amber;
      case 1:
        return Colors.grey[400]!;
      case 2:
        return Colors.brown[400]!;
      default:
        return Colors.blue[700]!;
    }
  }

  // ============================================================================
  // ANSWER SUBMISSION INTEGRATION
  // ============================================================================

  /// Submit answer for team battle
  Future<void> submitTeamAnswer({
    required String battleId,
    required String userId,
    required int questionIndex,
    required String answer,
    required int answerTimeMs,
  }) async {
    try {
      await _teamBattleService.submitTeamAnswer(
        battleId: battleId,
        userId: userId,
        questionIndex: questionIndex,
        answer: answer,
        answerTimeMs: answerTimeMs,
      );
    } catch (e) {
      Logger.error('Failed to submit team answer: $e');
      rethrow;
    }
  }

  /// Check if user has submitted answer for current question
  Future<bool> hasUserAnswered(
      String battleId, String userId, int questionIndex) async {
    try {
      final contributions = await _teamBattleService
          .watchTeamContributions(battleId, [userId]).first;

      final contribution = contributions[userId];
      return contribution != null &&
          contribution.questionsAnswered > questionIndex;
    } catch (e) {
      return false;
    }
  }

  // ============================================================================
  // REAL-TIME STREAMING
  // ============================================================================

  /// Stream team battle data with contributions
  Stream<TeamBattleData> streamTeamBattle(
      String battleId, List<String> teamMembers) {
    return _teamBattleService
        .watchBattle(battleId)
        .asyncMap((battleData) async {
      final contributions = await _teamBattleService
          .watchTeamContributions(battleId, teamMembers)
          .first;

      return TeamBattleData(
        battleData: battleData,
        contributions: contributions,
      );
    });
  }
}

// ============================================================================
// DATA MODELS
// ============================================================================

class TeamBattleInfo {
  final String battleId;
  final int teamNumber;
  final String teamId;
  final String opponentTeamId;
  final String teamName;
  final String opponentTeamName;
  final List<String> teamMembers;
  final List<String> opponentMembers;
  final int teamScore;
  final int opponentScore;

  TeamBattleInfo({
    required this.battleId,
    required this.teamNumber,
    required this.teamId,
    required this.opponentTeamId,
    required this.teamName,
    required this.opponentTeamName,
    required this.teamMembers,
    required this.opponentMembers,
    required this.teamScore,
    required this.opponentScore,
  });
}

class TeamBattleData {
  final Map<String, dynamic> battleData;
  final Map<String, MemberContribution> contributions;

  TeamBattleData({
    required this.battleData,
    required this.contributions,
  });
}
