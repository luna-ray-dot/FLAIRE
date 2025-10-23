// ignore_for_file: duplicate_import
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/enhanced_gamification_service.dart';
import '../../models/gamification.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../widgets/ui/error_widget.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class SkillTreesScreen extends StatefulWidget {
  const SkillTreesScreen({super.key});

  @override
  State<SkillTreesScreen> createState() => _SkillTreesScreenState();
}

class _SkillTreesScreenState extends State<SkillTreesScreen> {
  String _selectedTree = 'all';

  @override
  void initState() {
    super.initState();
    _loadSkillTrees();
  }

  Future<void> _loadSkillTrees() async {
    final service = context.read<EnhancedGamificationService>();
    await service.getSkillTrees();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Skill Trees',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadSkillTrees,
          ),
        ],
      ),
      body: Column(
        children: [
            // Frosted info banner (uses dart:ui ImageFilter.blur)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.24),
                    ),
                  ),
                  child: Text(
                    'Track your progress and explore features.',
                    style: glassTextStyle(
                      ResponsiveTypography.body1(context),
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

          _buildTreeSelector(),
          Expanded(
            child: Consumer<EnhancedGamificationService>(
              builder: (context, service, child) {
                if (service.isLoading) {
                  return const LoadingWidget();
                }

                if (service.hasError) {
                  return ErrorDisplay(
                    message:
                        service.errorMessage ?? 'Failed to load skill trees',
                    onRetry: _loadSkillTrees,
                  );
                }

                final trees = _selectedTree == 'all'
                    ? service.skillTrees
                    : service.skillTrees
                        .where((tree) => tree.id == _selectedTree)
                        .toList();

                if (trees.isEmpty) {
                  return _buildEmptyState();
                }

                return RefreshIndicator(
                  onRefresh: _loadSkillTrees,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: trees.length,
                    itemBuilder: (context, index) {
                      final tree = trees[index];
                      return _buildSkillTreeCard(tree);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTreeSelector() {
    return Consumer<EnhancedGamificationService>(
      builder: (context, service, child) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: DropdownButtonFormField<String>(
            initialValue: _selectedTree,
            decoration: const InputDecoration(
              labelText: 'Select Skill Tree',
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(
                  value: 'all', child: Text('All Skill Trees')),
              ...service.skillTrees.map((tree) => DropdownMenuItem(
                    value: tree.id,
                    child: Text(tree.name),
                  )),
            ],
            onChanged: (value) {
              setState(() {
                _selectedTree = value ?? 'all';
              });
            },
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.account_tree_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Skill Trees Available',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Skill trees will be available soon to help you track your learning progress',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[500],
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkillTreeCard(SkillTree tree) {
    final progress = _calculateTreeProgress(tree);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _openSkillTree(tree),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: _getTreeColor(tree.category).withValues(alpha: 0.1),
                    ),
                    child: Icon(
                      _getTreeIcon(tree.category),
                      size: 30,
                      color: _getTreeColor(tree.category),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tree.name,
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        Text(
                          tree.description,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Colors.grey[600],
                                  ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _getTreeColor(tree.category).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      tree.category.toUpperCase(),
                      style: TextStyle(
                        color: _getTreeColor(tree.category),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Progress bar
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Progress',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                      Text(
                        '${progress.toInt()}%',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: _getTreeColor(tree.category),
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: progress / 100,
                    backgroundColor: Colors.grey[300],
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _getTreeColor(tree.category),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Skills summary
              Row(
                children: [
                  _buildSkillStat(
                    'Total Skills',
                    tree.skills.length.toString(),
                    Icons.star_outline,
                  ),
                  const SizedBox(width: 16),
                  _buildSkillStat(
                    'Unlocked',
                    tree.skills
                        .where((skill) => skill.isUnlocked)
                        .length
                        .toString(),
                    Icons.star,
                    Colors.green,
                  ),
                  const SizedBox(width: 16),
                  _buildSkillStat(
                    'Points Spent',
                    tree.skills
                        .where((skill) => skill.isUnlocked)
                        .fold(0, (sum, skill) => sum + skill.cost)
                        .toString(),
                    Icons.monetization_on,
                    Colors.amber,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSkillStat(String label, String value, IconData icon,
      [Color? color]) {
    return Expanded(
      child: Column(
        children: [
          Icon(
            icon,
            size: 20,
            color: color ?? Colors.grey[600],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey[600],
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _openSkillTree(SkillTree tree) {
    // Navigate to detailed skill tree view
    Navigator.of(context).pushNamed('/skill-tree-detail', arguments: tree);
  }

  double _calculateTreeProgress(SkillTree tree) {
    if (tree.skills.isEmpty) return 0.0;

    final unlockedSkills =
        tree.skills.where((skill) => skill.isUnlocked).length;
    return (unlockedSkills / tree.skills.length) * 100;
  }

  Color _getTreeColor(String category) {
    switch (category.toLowerCase()) {
      case 'academic':
        return Colors.blue;
      case 'social':
        return Colors.green;
      case 'creative':
        return Colors.purple;
      case 'technical':
        return Colors.orange;
      case 'leadership':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getTreeIcon(String category) {
    switch (category.toLowerCase()) {
      case 'academic':
        return Icons.school;
      case 'social':
        return Icons.people;
      case 'creative':
        return Icons.palette;
      case 'technical':
        return Icons.code;
      case 'leadership':
        return Icons.leaderboard;
      default:
        return Icons.star;
    }
  }
}
