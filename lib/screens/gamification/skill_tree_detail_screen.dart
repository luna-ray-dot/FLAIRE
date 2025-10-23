// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import '../../models/gamification.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class SkillTreeDetailScreen extends StatefulWidget {
  const SkillTreeDetailScreen({
    super.key,
    required this.skillTree,
  });
  final SkillTree skillTree;

  @override
  State<SkillTreeDetailScreen> createState() => _SkillTreeDetailScreenState();
}

class _SkillTreeDetailScreenState extends State<SkillTreeDetailScreen> {
  final bool _isLoading = false;
  String _selectedCategory = 'all';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.skillTree.name,
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!,
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showSkillTreeInfo,
          ),
        ],
      ),
      body: _isLoading
          ? const LoadingWidget()
          : Column(
              children: [
                _buildProgressHeader(),
                _buildCategoryFilter(),
                Expanded(
                  child: _buildSkillTree(),
                ),
              ],
            ),
    );
  }

  Widget _buildProgressHeader() {
    final totalSkills = widget.skillTree.skills.length;
    final unlockedSkills =
        widget.skillTree.skills.where((s) => s.isUnlocked).length;
    final completedSkills =
        widget.skillTree.skills.where((s) => s.isCompleted).length;
    final progress =
        totalSkills > 0 ? (completedSkills / totalSkills) * 100 : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).primaryColor.withValues(alpha: 0.1),
            Theme.of(context).primaryColor.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                ),
                child: Icon(
                  _getSkillTreeIcon(widget.skillTree.category),
                  color: Theme.of(context).primaryColor,
                  size: 30,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.skillTree.name,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    Text(
                      widget.skillTree.description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildProgressStat(
                    'Total Skills', totalSkills.toString(), Colors.blue),
              ),
              Expanded(
                child: _buildProgressStat(
                    'Unlocked', unlockedSkills.toString(), Colors.green),
              ),
              Expanded(
                child: _buildProgressStat(
                    'Completed', completedSkills.toString(), Colors.orange),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Overall Progress',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                  Text(
                    '${progress.toInt()}%',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: progress / 100,
                backgroundColor: Colors.grey[300],
                valueColor: AlwaysStoppedAnimation<Color>(
                  Theme.of(context).primaryColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
              ),
        ),
      ],
    );
  }

  Widget _buildCategoryFilter() {
    final categories = [
      'all',
      ...widget.skillTree.skills.map((s) => s.category).toSet()
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: categories
              .map(
                (category) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(category.toUpperCase()),
                    selected: _selectedCategory == category,
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = category;
                      });
                    },
                    selectedColor:
                        Theme.of(context).primaryColor.withValues(alpha: 0.2),
                    // checkmarkColor not supported on all versions; omit for compatibility
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Widget _buildSkillTree() {
    final filteredSkills = _selectedCategory == 'all'
        ? widget.skillTree.skills
        : widget.skillTree.skills
            .where((s) => s.category == _selectedCategory)
            .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildSkillGrid(filteredSkills),
          const SizedBox(height: 24),
          _buildSkillTreeInfo(),
        ],
      ),
    );
  }

  Widget _buildSkillGrid(List<Skill> skills) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: skills.length,
      itemBuilder: (context, index) {
        final skill = skills[index];
        return _buildSkillCard(skill);
      },
    );
  }

  Widget _buildSkillCard(Skill skill) {
    return Card(
      elevation: skill.isUnlocked ? 4 : 1,
      child: InkWell(
        onTap: skill.isUnlocked ? () => _openSkill(skill) : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: _getSkillCardColor(skill),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(25),
                  color: _getSkillIconColor(skill).withValues(alpha: 0.2),
                ),
                child: Icon(
                  _getSkillIcon(skill),
                  color: _getSkillIconColor(skill),
                  size: 25,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                skill.name,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: _getSkillTextColor(skill),
                    ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              if (skill.isCompleted) ...[
                const Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 20,
                ),
              ] else if (skill.isUnlocked) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Level ${skill.currentLevel}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                ),
              ] else ...[
                Icon(
                  Icons.lock,
                  color: Colors.grey[400],
                  size: 20,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSkillTreeInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Skill Tree Information',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildInfoRow('Category', widget.skillTree.category),
            _buildInfoRow(
                'Total Skills', widget.skillTree.skills.length.toString()),
            _buildInfoRow(
                'Required Level', widget.skillTree.requiredLevel.toString()),
            _buildInfoRow('XP Cost', widget.skillTree.xpCost.toString()),
            if (widget.skillTree.prerequisites.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Prerequisites',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              ...widget.skillTree.prerequisites.map(
                (prereq) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Icon(
                        Icons.arrow_right,
                        size: 16,
                        color: Colors.grey[600],
                      ),
                      Text(
                        prereq,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              'How to Progress',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            _buildProgressTip(
              'Complete Study Sessions',
              'Earn XP by completing study sessions in related subjects',
              Icons.school,
              Colors.blue,
            ),
            _buildProgressTip(
              'Take Exams',
              'Score well on exams to unlock new skills',
              Icons.quiz,
              Colors.green,
            ),
            _buildProgressTip(
              'Win Battles',
              'Participate in study battles to gain experience',
              Icons.sports_esports,
              Colors.orange,
            ),
            _buildProgressTip(
              'Review Material',
              'Regular review sessions help maintain skill levels',
              Icons.refresh,
              Colors.purple,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[600],
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressTip(
      String title, String description, IconData icon, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openSkill(Skill skill) {
    showDialog(
      context: context,
      builder: (context) => _SkillDetailDialog(skill: skill),
    );
  }

  void _showSkillTreeInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(widget.skillTree.name),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.skillTree.description,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              Text(
                'Benefits:',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              ...widget.skillTree.benefits.map(
                (benefit) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        size: 16,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          benefit,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Color _getSkillCardColor(Skill skill) {
    if (skill.isCompleted) {
      return Colors.green.withValues(alpha: 0.1);
    } else if (skill.isUnlocked) {
      return Colors.blue.withValues(alpha: 0.1);
    } else {
      return Colors.grey.withValues(alpha: 0.1);
    }
  }

  Color _getSkillIconColor(Skill skill) {
    if (skill.isCompleted) {
      return Colors.green;
    } else if (skill.isUnlocked) {
      return Colors.blue;
    } else {
      return Colors.grey[400]!;
    }
  }

  Color _getSkillTextColor(Skill skill) {
    if (skill.isCompleted) {
      return Colors.green[800]!;
    } else if (skill.isUnlocked) {
      return Colors.blue[800]!;
    } else {
      return Colors.grey[600]!;
    }
  }

  IconData _getSkillIcon(Skill skill) {
    switch (skill.category.toLowerCase()) {
      case 'memory':
        return Icons.psychology;
      case 'speed':
        return Icons.speed;
      case 'accuracy':
        return Icons.my_location;
      case 'focus':
        return Icons.center_focus_strong;
      case 'retention':
        return Icons.save;
      default:
        return Icons.star;
    }
  }

  IconData _getSkillTreeIcon(String category) {
    switch (category.toLowerCase()) {
      case 'academic':
        return Icons.school;
      case 'cognitive':
        return Icons.psychology;
      case 'social':
        return Icons.people;
      case 'creative':
        return Icons.palette;
      default:
        return Icons.account_tree;
    }
  }
}

class _SkillDetailDialog extends StatelessWidget {
  const _SkillDetailDialog({required this.skill});
  final Skill skill;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(skill.name),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              skill.description,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            _buildSkillInfo(context, 'Category', skill.category),
            _buildSkillInfo(
                context, 'Current Level', skill.currentLevel.toString()),
            _buildSkillInfo(context, 'Max Level', skill.maxLevel.toString()),
            _buildSkillInfo(context, 'XP Cost', skill.xpCost.toString()),
            if (skill.isCompleted) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Skill Completed!',
                      style: TextStyle(
                        color: Colors.green[800],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (skill.isUnlocked) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.trending_up,
                          color: Colors.blue,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Progress to Next Level',
                          style: TextStyle(
                            color: Colors.blue[800],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: skill.currentLevel / skill.maxLevel,
                      backgroundColor: Colors.grey[300],
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(Colors.blue),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${skill.currentLevel}/${skill.maxLevel}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blue[600],
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.lock,
                          color: Colors.orange,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Requirements to Unlock',
                          style: TextStyle(
                            color: Colors.orange[800],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...skill.requirements.map(
                      (req) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Icon(
                              Icons.arrow_right,
                              size: 16,
                              color: Colors.orange[600],
                            ),
                            Expanded(
                              child: Text(
                                req,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        if (skill.isUnlocked && !skill.isCompleted)
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _upgradeSkill(context);
            },
            child: const Text('Upgrade'),
          ),
      ],
    );
  }

  Widget _buildSkillInfo(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[600],
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  void _upgradeSkill(BuildContext context) {
    // Check if skill can be upgraded
    final canUpgrade = skill.currentLevel < skill.maxLevel;
    final xpRequired = skill.currentLevel * 100; // Simple formula

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(canUpgrade ? 'Upgrade Skill' : 'Max Level Reached'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Current Level: ${skill.currentLevel}'),
            Text('Max Level: ${skill.maxLevel}'),
            if (canUpgrade) ...[
              const SizedBox(height: 12),
              Text('XP Required: $xpRequired'),
              const SizedBox(height: 12),
              const Text(
                'Upgrading will improve your mastery in this skill area and unlock new challenges.',
                style: TextStyle(fontSize: 13),
              ),
            ] else
              const Text(
                  '\nYou have reached the maximum level for this skill!'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          if (canUpgrade)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        '${skill.name} upgraded to level ${skill.currentLevel + 1}!'),
                  ),
                );
                // In real implementation: update Firestore, deduct XP, increment level
              },
              child: const Text('Upgrade'),
            ),
        ],
      ),
    );
  }
}
