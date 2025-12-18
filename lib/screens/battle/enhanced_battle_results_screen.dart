import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:math';
// Removed unnecessary dart:ui import
import '../../models/enhanced_battle.dart';
import 'create_battle_wizard_screen.dart'; // ⭐ P1.1: Updated to new wizard
import 'waiting_room_screen.dart'; // ⭐ P0-6: For rematch navigation
import '../../services/enhanced_battle_service.dart';
import '../../services/battle_invitation_service.dart'; // ⭐ P0-6: For rematch invitations
import '../../providers/auth_provider.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../utils/logger.dart'; // ⭐ P0-6: For error logging

class EnhancedBattleResultsScreen extends StatefulWidget {
  const EnhancedBattleResultsScreen({
    super.key,
    required this.battleId,
  });
  final String battleId;

  @override
  State<EnhancedBattleResultsScreen> createState() =>
      _EnhancedBattleResultsScreenState();
}

class _EnhancedBattleResultsScreenState
    extends State<EnhancedBattleResultsScreen> with TickerProviderStateMixin {
  final EnhancedBattleService _battleService = EnhancedBattleService();
  late TabController _tabController;
  late AnimationController _celebrationController;
  late Animation<double> _celebrationAnimation;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _celebrationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _celebrationAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _celebrationController,
      curve: Curves.elasticOut,
    ));

    _celebrationController.forward();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _celebrationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final currentUser = authProvider.user;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Battle Results',
          style: glassTextStyle(
            ResponsiveTypography.headline2(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Results', icon: Icon(Icons.emoji_events)),
            Tab(text: 'XP', icon: Icon(Icons.star)),
            Tab(text: 'Review', icon: Icon(Icons.quiz)),
            Tab(text: 'Analytics', icon: Icon(Icons.analytics)),
          ],
        ),
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF6B46C1), Color(0xFFEC4899)],
          ),
        ),
        child: StreamBuilder<EnhancedBattle>(
          stream: _battleService.watchBattle(widget.battleId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data!.results == null) {
              return const Center(child: Text('Results not available'));
            }

            final battle = snapshot.data!;
            final results = battle.results!;
            final currentUserResult = results.participants.firstWhere(
              (p) => p.userId == currentUser?.id,
              orElse: () => results.participants.first,
            );

            return TabBarView(
              controller: _tabController,
              children: [
                _buildResultsTab(battle, results, currentUserResult),
                _buildXPTab(currentUserResult),
                _buildReviewTab(battle, currentUserResult),
                _buildAnalyticsTab(battle, results, currentUserResult),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildResultsTab(EnhancedBattle battle, BattleResult results,
      ParticipantResult currentUserResult) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Winner Celebration
          _buildWinnerCelebration(results.winner),

          const SizedBox(height: 24),

          // Your Performance
          _buildYourPerformanceCard(currentUserResult),

          const SizedBox(height: 16),

          // Full Rankings
          _buildFullRankings(results),

          const SizedBox(height: 16),

          // Battle Summary
          _buildBattleSummary(battle, results),

          const SizedBox(height: 16),

          // Action Buttons
          _buildActionButtons(battle),
        ],
      ),
    );
  }

  Widget _buildWinnerCelebration(ParticipantResult? winner) {
    if (winner == null) return const SizedBox.shrink();

    return AnimatedBuilder(
      animation: _celebrationAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _celebrationAnimation.value,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.grey.shade400, Colors.grey.shade600],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.amber.withValues(alpha: 0.3),
                  spreadRadius: 2,
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.emoji_events,
                  size: 48,
                  color: Colors.white,
                ),
                const SizedBox(height: 12),
                const Text(
                  'AND THE WINNER IS...',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  winner.username,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${winner.score} points • ${winner.percentage.toStringAsFixed(1)}%',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildYourPerformanceCard(ParticipantResult result) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Rank and Grade
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.rankDisplay,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.deepPurple,
                    ),
                  ),
                  Text(
                    'Your Performance',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              if (result.grade.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: _getGradeColor(result.grade),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    result.grade,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 16),

          // Score and Stats
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  'Score',
                  '${result.score}',
                  Icons.score,
                  Colors.blue,
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  'Percentage',
                  '${result.percentage.toStringAsFixed(1)}%',
                  Icons.percent,
                  Colors.green,
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  'Correct',
                  '${result.correctAnswers}/${result.totalQuestions}',
                  Icons.check_circle,
                  Colors.orange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
      String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildFullRankings(BattleResult results) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Final Rankings',
            style: ResponsiveTypography.headline2(context).copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ...results.participants.asMap().entries.map((entry) {
            final index = entry.key;
            final participant = entry.value;
            return _buildRankingItem(participant, index + 1);
          }),
        ],
      ),
    );
  }

  Widget _buildRankingItem(ParticipantResult participant, int rank) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: rank <= 3
            ? _getRankColor(rank).withValues(alpha: 0.1)
            : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: rank <= 3 ? _getRankColor(rank) : Colors.grey.shade300,
          width: rank <= 3 ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          // Rank
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: _getRankColor(rank),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                rank.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Username
          Expanded(
            child: Text(
              participant.username,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          // Score and Grade
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${participant.score} pts',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (participant.grade.isNotEmpty)
                Text(
                  participant.grade,
                  style: TextStyle(
                    fontSize: 12,
                    color: _getGradeColor(participant.grade),
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBattleSummary(EnhancedBattle battle, BattleResult results) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Battle Summary',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildSummaryItem(
                  'Duration',
                  _formatDuration(battle.duration),
                  Icons.timer,
                ),
              ),
              Expanded(
                child: _buildSummaryItem(
                  'Questions',
                  '${battle.questionCount}',
                  Icons.quiz,
                ),
              ),
              Expanded(
                child: _buildSummaryItem(
                  'Players',
                  '${results.totalParticipants}',
                  Icons.people,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildSummaryItem(
                  'Average Score',
                  results.averageScore.toStringAsFixed(1),
                  Icons.analytics,
                ),
              ),
              Expanded(
                child: _buildSummaryItem(
                  'Average Grade',
                  results.averageGrade,
                  Icons.grade,
                ),
              ),
              Expanded(
                child: _buildSummaryItem(
                  'Subject',
                  battle.subject,
                  Icons.subject,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.deepPurple, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildXPTab(ParticipantResult result) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // XP Earned Card
          _buildXPEarnedCard(result),

          const SizedBox(height: 16),

          // Coins Earned Card
          _buildCoinsEarnedCard(result),

          const SizedBox(height: 16),

          // XP Breakdown
          _buildXPBreakdown(result),

          const SizedBox(height: 16),

          // Level Progress
          _buildLevelProgress(result),
        ],
      ),
    );
  }

  Widget _buildXPEarnedCard(ParticipantResult result) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.grey.shade400, Colors.grey.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withValues(alpha: 0.3),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Icon(
            Icons.star,
            size: 48,
            color: Colors.white,
          ),
          const SizedBox(height: 12),
          Text(
            '+${result.xpEarned} XP',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Text(
            'Experience Earned',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoinsEarnedCard(ParticipantResult result) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.amber.shade400, Colors.orange.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.amber.withValues(alpha: 0.3),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Icon(
            Icons.monetization_on,
            size: 48,
            color: Colors.white,
          ),
          const SizedBox(height: 12),
          Text(
            '+${result.coinsEarned} Coins',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Text(
            'Currency Earned',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildXPBreakdown(ParticipantResult result) {
    final breakdown = result.xpBreakdown ?? {};

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'XP Breakdown',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          ...breakdown.entries.map((entry) {
            return _buildXPBreakdownItem(entry.key, entry.value);
          }),
        ],
      ),
    );
  }

  Widget _buildXPBreakdownItem(String category, dynamic value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            _formatXPCategory(category),
            style: const TextStyle(fontSize: 14),
          ),
          Text(
            '+$value XP',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.deepPurple,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelProgress(ParticipantResult result) {
    // Calculate level progress based on user's current level and XP
    final currentLevel = _calculateLevel(result.xpEarned);
    final nextLevelXP = _getXPForLevel(currentLevel + 1);
    final currentLevelXP = _getXPForLevel(currentLevel);
    final progressXP = result.xpEarned - currentLevelXP;
    final requiredXP = nextLevelXP - currentLevelXP;
    final progressPercentage =
        requiredXP > 0 ? (progressXP / requiredXP) * 100 : 100.0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Level Progress',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          // Level progress bar
          LinearProgressIndicator(
            value: progressPercentage / 100,
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.deepPurple),
          ),
          const SizedBox(height: 8),
          Text(
            'Level $currentLevel • $progressXP/$requiredXP XP to next level',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
          const Text('Level progress will be shown here'),
        ],
      ),
    );
  }

  Widget _buildReviewTab(EnhancedBattle battle, ParticipantResult result) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Question Review Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withValues(alpha: 0.1),
                  spreadRadius: 1,
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Question Review',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Review all questions and learn from your mistakes',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Questions List
          ...battle.questions.asMap().entries.map((entry) {
            final index = entry.key;
            final question = entry.value;
            final userAnswer = _getUserAnswerForQuestion(index, battle);
            return _buildQuestionReviewItem(question, index + 1, userAnswer);
          }),
        ],
      ),
    );
  }

  Widget _buildQuestionReviewItem(
      BattleQuestion question, int questionNumber, String userAnswer) {
    final isCorrect = userAnswer == question.correctAnswer;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Question Header
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isCorrect ? Colors.green : Colors.red,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    isCorrect ? Icons.check : Icons.close,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Question $questionNumber',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Question Text
          Text(
            question.question,
            style: const TextStyle(
              fontSize: 16,
              height: 1.4,
            ),
          ),

          const SizedBox(height: 16),

          // Answer Options
          ...question.options.asMap().entries.map((entry) {
            final index = entry.key;
            final option = entry.value;
            final optionLetter = String.fromCharCode(65 + index);
            final isUserAnswer = optionLetter == userAnswer;
            final isCorrectAnswer = optionLetter == question.correctAnswer;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _getReviewOptionColor(isUserAnswer, isCorrectAnswer),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _getReviewOptionBorderColor(
                      isUserAnswer, isCorrectAnswer),
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: _getReviewOptionLetterColor(
                          isUserAnswer, isCorrectAnswer),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        optionLetter,
                        style: TextStyle(
                          color: _getReviewOptionTextColor(
                              isUserAnswer, isCorrectAnswer),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      option,
                      style: TextStyle(
                        color: _getReviewOptionTextColor(
                            isUserAnswer, isCorrectAnswer),
                        fontWeight: isUserAnswer || isCorrectAnswer
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                  if (isUserAnswer || isCorrectAnswer)
                    Icon(
                      isCorrectAnswer ? Icons.check_circle : Icons.cancel,
                      color: _getReviewOptionTextColor(
                          isUserAnswer, isCorrectAnswer),
                      size: 20,
                    ),
                ],
              ),
            );
          }),

          // Explanation
          if (question.explanation.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lightbulb,
                    color: Colors.grey.shade600,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      question.explanation,
                      style: TextStyle(
                        color: Colors.grey.shade800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAnalyticsTab(EnhancedBattle battle, BattleResult results,
      ParticipantResult currentUserResult) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Performance Chart
          _buildPerformanceChart(results),

          const SizedBox(height: 16),

          // Subject Performance
          _buildSubjectPerformance(battle),

          const SizedBox(height: 16),

          // Recommendations
          _buildRecommendations(currentUserResult),
        ],
      ),
    );
  }

  Widget _buildPerformanceChart(BattleResult results) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Performance Distribution',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: PieChart(
              PieChartData(
                sections: _buildPieChartSections(results),
                centerSpaceRadius: 40,
                sectionsSpace: 2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<PieChartSectionData> _buildPieChartSections(BattleResult results) {
    final gradeCounts = <String, int>{};
    for (final participant in results.participants) {
      gradeCounts[participant.grade] =
          (gradeCounts[participant.grade] ?? 0) + 1;
    }

    final colors = [
      Colors.green,
      Colors.blue,
      Colors.orange,
      Colors.red,
      Colors.grey
    ];
    int colorIndex = 0;

    return gradeCounts.entries.map((entry) {
      final color = colors[colorIndex % colors.length];
      colorIndex++;

      return PieChartSectionData(
        color: color,
        value: entry.value.toDouble(),
        title: '${entry.key}\n${entry.value}',
        radius: 60,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();
  }

  Widget _buildSubjectPerformance(EnhancedBattle battle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Subject Performance',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.subject, color: Colors.deepPurple),
              const SizedBox(width: 8),
              Text(
                battle.subject,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'This battle focused on ${battle.subject.toLowerCase()} concepts.',
            style: TextStyle(
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendations(ParticipantResult result) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recommendations',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          _buildRecommendationItem(
            'Practice More',
            'Focus on areas where you struggled to improve your performance.',
            Icons.school,
            Colors.blue,
          ),
          const SizedBox(height: 12),
          _buildRecommendationItem(
            'Study Materials',
            'Review the source materials to reinforce your understanding.',
            Icons.library_books,
            Colors.green,
          ),
          const SizedBox(height: 12),
          _buildRecommendationItem(
            'Join More Battles',
            'Practice regularly to maintain and improve your skills.',
            Icons.emoji_events,
            Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationItem(
      String title, String description, IconData icon, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(EnhancedBattle battle) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _rematch(battle),
                child: const Text('Rematch'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: OutlinedButton(
                onPressed: () => _shareResults(),
                child: const Text('Share'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.history),
                label: const Text('View History'),
                onPressed: () => _viewBattleHistory(),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.play_circle_outline),
                label: const Text('Replays'),
                onPressed: () {
                  Navigator.pushNamed(context, '/battles/replays');
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => _newBattle(),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
            ),
            child: const Text('New Battle'),
          ),
        ),
      ],
    );
  }

  // Helper methods
  Color _getRankColor(int rank) {
    switch (rank) {
      case 1:
        return Colors.amber;
      case 2:
        return Colors.grey.shade400;
      case 3:
        return Colors.grey.shade300;
      default:
        return Colors.grey.shade300;
    }
  }

  Color _getGradeColor(String grade) {
    if (grade.startsWith('A')) return Colors.green;
    if (grade.startsWith('B')) return Colors.blue;
    if (grade.startsWith('C')) return Colors.orange;
    if (grade.startsWith('D')) return Colors.red;
    return Colors.grey;
  }

  String _formatDuration(Duration? duration) {
    if (duration == null) return 'Unknown';
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes}m ${seconds}s';
  }

  String _formatXPCategory(String category) {
    switch (category) {
      case 'participation':
        return 'Participation';
      case 'correctAnswers':
        return 'Correct Answers';
      case 'completion':
        return 'Completion Bonus';
      case 'rank':
        return 'Rank Bonus';
      case 'performance':
        return 'Performance Bonus';
      case 'speed':
        return 'Speed Bonus';
      case 'streak':
        return 'Streak Bonus';
      default:
        return category;
    }
  }

  Color _getReviewOptionColor(bool isUserAnswer, bool isCorrectAnswer) {
    if (isCorrectAnswer) return Colors.grey.shade100;
    if (isUserAnswer) return Colors.grey.shade100;
    return Colors.grey.shade50;
  }

  Color _getReviewOptionBorderColor(bool isUserAnswer, bool isCorrectAnswer) {
    if (isCorrectAnswer) return Colors.green;
    if (isUserAnswer) return Colors.red;
    return Colors.grey.shade300;
  }

  Color _getReviewOptionLetterColor(bool isUserAnswer, bool isCorrectAnswer) {
    if (isCorrectAnswer) return Colors.green;
    if (isUserAnswer) return Colors.red;
    return Colors.grey.shade400;
  }

  Color _getReviewOptionTextColor(bool isUserAnswer, bool isCorrectAnswer) {
    if (isCorrectAnswer) return Colors.grey.shade800;
    if (isUserAnswer) return Colors.grey.shade800;
    return Colors.grey.shade600;
  }

  // Action methods
  Future<void> _rematch(EnhancedBattle battle) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.user?.id;

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: User not found')),
      );
      return;
    }

    // Get opponent list (exclude self)
    final opponents =
        battle.participants.where((p) => p.userId != userId).toList();

    if (opponents.isEmpty) {
      // Solo battle - just create new one
      _createRematch(battle);
      return;
    }

    // Show confirmation dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.refresh, color: Colors.blue.shade700),
            const SizedBox(width: 8),
            const Text('Challenge to Rematch?'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Send rematch invitation to:'),
            const SizedBox(height: 8),
            ...opponents.take(3).map((p) => Padding(
                  padding: const EdgeInsets.only(left: 16, bottom: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.person, size: 16),
                      const SizedBox(width: 4),
                      Text(p.username,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                )),
            if (opponents.length > 3)
              Padding(
                padding: const EdgeInsets.only(left: 16, top: 4),
                child: Text('...and ${opponents.length - 3} more'),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.send),
            label: const Text('Send Invitations'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(
              'Creating rematch...',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    );

    try {
      // Create new battle with same settings based on battle type
      String newBattleId;

      if (battle.type == BattleType.quick) {
        // Quick battle - need to recreate with uploaded content
        if (battle.uploadedContentText == null ||
            battle.uploadedContentText!.isEmpty) {
          throw Exception('No content available for rematch');
        }

        final result = await _battleService.createQuickBattle(
          name: '${battle.name} - Rematch',
          documentText: battle.uploadedContentText!,
          subject: battle.subject,
          questionCount: battle.questionCount,
          difficulty: battle.difficulty,
          timePerQuestion: battle.timePerQuestion,
          maxPlayers: battle.maxPlayers,
          access: battle.access,
          enableGrading: battle.settings.enableGrading,
          modifiers: battle.settings.modifiers,
          mode: battle.mode,
        );

        if (result.error != null) {
          throw Exception(result.error);
        }
        newBattleId = result.battleId;
      } else {
        // Library battle - would need material IDs
        // For now, just redirect to create wizard
        if (mounted) {
          Navigator.pop(context); // Hide loading
        }
        _createRematch(battle);
        return;
      }

      if (newBattleId.isEmpty) {
        throw Exception('Failed to create battle');
      }

      // Send invitations to all opponents using REMATCH method
      final invitationService = BattleInvitationService();
      final opponentIds = opponents.map((p) => p.userId).toList();

      final invitationId = await invitationService.sendRematchInvitation(
        battleId: newBattleId,
        recipientIds: opponentIds,
        message: 'Rematch challenge! 🎮',
      );

      // Hide loading
      if (mounted) Navigator.pop(context);

      if (invitationId != null) {
        // Show success
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 8),
                  Text('Rematch invitations sent!'),
                ],
              ),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );

          // Wait a moment then navigate
          await Future.delayed(const Duration(milliseconds: 500));

          // Navigate to new battle waiting room
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => WaitingRoomScreen(
                  battleId: newBattleId,
                ),
              ),
            );
          }
        }
      } else {
        throw Exception('Failed to send invitations');
      }
    } catch (e) {
      // Hide loading if still showing
      if (mounted) {
        Navigator.of(context).popUntil(
            (route) => route.isFirst || !Navigator.of(context).canPop());

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to create rematch: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }

      Logger.error('Error creating rematch: $e');
    }
  }

  void _shareResults() {
    // Implement share results functionality
    _shareBattleResults();
  }

  void _viewBattleHistory() {
    // Navigate to battle lobby history tab
    Navigator.of(context).pushReplacementNamed(
      '/battle/lobby',
      arguments: {'initialTab': 1}, // Index 1 = History tab
    );
  }

  void _newBattle() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    // Navigate to battle creation screen
    Navigator.pushNamed(context, '/create-battle');
  }

  // Helper methods
  int _calculateLevel(int totalXP) {
    return (sqrt(totalXP / 50) + 1).floor();
  }

  int _getXPForLevel(int level) {
    return pow(level - 1, 2).toInt() * 50;
  }

  String _getUserAnswerForQuestion(int questionIndex, EnhancedBattle battle) {
    // Get the current user's participant data
    final userId = context.read<AuthProvider>().user?.id;
    if (userId == null) return '';

    final participant = battle.participants.firstWhere(
      (p) => p.userId == userId,
      orElse: () => battle.participants.first,
    );

    // Return the user's answer for this question if available
    if (questionIndex >= 0 && questionIndex < participant.answers.length) {
      return participant.answers[questionIndex];
    }

    return ''; // No answer recorded
  }

  // Keep this as fallback for solo battles
  void _createRematch(EnhancedBattle battle) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const CreateBattleWizardScreen(), // ⭐ P1.1: New wizard
      ),
    );
  }

  void _shareBattleResults() {
    // Share battle results
    Share.share(
      'I just completed a battle in FLAIRE! Check out my results!',
      subject: 'My FLAIRE Battle Results',
    );
  }
}
