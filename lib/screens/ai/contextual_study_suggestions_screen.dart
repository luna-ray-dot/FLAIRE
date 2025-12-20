import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/advanced_analytics_service.dart';
import '../../models/learning_analytics.dart';
import '../../widgets/common/app_background.dart';

/// Contextual Study Suggestions Screen
///
/// Provides AI-powered, context-aware study recommendations based on:
/// - Current performance and weak areas
/// - Learning style preferences
/// - Time of day and energy levels
/// - Study patterns and history
/// - Subject-specific needs
class ContextualStudySuggestionsScreen extends StatefulWidget {
  const ContextualStudySuggestionsScreen({super.key});

  @override
  State<ContextualStudySuggestionsScreen> createState() =>
      _ContextualStudySuggestionsScreenState();
}

class _ContextualStudySuggestionsScreenState
    extends State<ContextualStudySuggestionsScreen> {
  final AdvancedAnalyticsService _analyticsService = AdvancedAnalyticsService();

  bool _isLoading = true;
  List<StudyRecommendation> _recommendations = [];
  String? _selectedSubject;
  String _selectedTimeOfDay = 'any';
  String _selectedEnergyLevel = 'medium';
  String _filterPriority = 'all';

  @override
  void initState() {
    super.initState();
    _loadRecommendations();
  }

  Future<void> _loadRecommendations() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id ?? '';

      final recommendations =
          await _analyticsService.getPersonalizedStudyRecommendations(
        userId: userId,
        subject: _selectedSubject,
      );

      setState(() {
        _recommendations = _applyFilters(recommendations);
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading recommendations: $e')),
        );
      }
    }
  }

  List<StudyRecommendation> _applyFilters(
      List<StudyRecommendation> recommendations) {
    var filtered = recommendations;

    // Filter by priority
    if (_filterPriority != 'all') {
      filtered = filtered
          .where((r) => r.priority.toLowerCase() == _filterPriority)
          .toList();
    }

    // Context-aware filtering
    final now = DateTime.now();
    final hour = now.hour;

    // Time of day filtering
    if (_selectedTimeOfDay != 'any') {
      filtered = _filterByTimeOfDay(filtered, hour);
    }

    // Energy level filtering
    filtered = _filterByEnergyLevel(filtered);

    return filtered;
  }

  List<StudyRecommendation> _filterByTimeOfDay(
      List<StudyRecommendation> recommendations, int hour) {
    if (_selectedTimeOfDay == 'morning' && hour >= 6 && hour < 12) {
      // Prioritize high-concentration tasks in the morning
      return recommendations
          .where((r) => r.type != 'break' && r.type != 'review')
          .toList();
    } else if (_selectedTimeOfDay == 'afternoon' && hour >= 12 && hour < 18) {
      // Balanced mix for afternoon
      return recommendations;
    } else if (_selectedTimeOfDay == 'evening' && hour >= 18) {
      // Lighter tasks for evening
      return recommendations
          .where((r) => r.estimatedTime <= 45 || r.type == 'review')
          .toList();
    }
    return recommendations;
  }

  List<StudyRecommendation> _filterByEnergyLevel(
      List<StudyRecommendation> recommendations) {
    if (_selectedEnergyLevel == 'low') {
      // Easy, short tasks for low energy
      return recommendations.where((r) => r.estimatedTime <= 30).toList();
    } else if (_selectedEnergyLevel == 'high') {
      // Challenging tasks for high energy
      return recommendations
          .where((r) => r.priority == 'high' || r.estimatedTime >= 30)
          .toList();
    }
    // Medium energy - all tasks
    return recommendations;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Suggestions'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadRecommendations,
            tooltip: 'Refresh suggestions',
          ),
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: _showHelpDialog,
            tooltip: 'Help',
          ),
        ],
      ),
      body: AppBackground(
        child: Column(
          children: [
            // Context Filters
            _buildContextFilters(),

            // Priority Filter
            _buildPriorityFilter(),

            // Recommendations List
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _recommendations.isEmpty
                      ? _buildEmptyState()
                      : RefreshIndicator(
                          onRefresh: _loadRecommendations,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _recommendations.length + 1,
                            itemBuilder: (context, index) {
                              // Show integration button at top
                              if (index == 0) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: _buildPerformanceMetricsButton(),
                                );
                              }
                              // Show recommendations
                              return _buildRecommendationCard(
                                  _recommendations[index - 1]);
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContextFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Context Settings',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          // Time of Day
          Row(
            children: [
              const Icon(Icons.access_time, size: 20),
              const SizedBox(width: 8),
              const Text('Time:',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(width: 12),
              Expanded(
                child: Wrap(
                  spacing: 8,
                  children: [
                    _buildContextChip('Any', 'any', _selectedTimeOfDay,
                        (value) {
                      setState(() {
                        _selectedTimeOfDay = value;
                        _recommendations = _applyFilters(_recommendations);
                      });
                    }),
                    _buildContextChip('Morning', 'morning', _selectedTimeOfDay,
                        (value) {
                      setState(() {
                        _selectedTimeOfDay = value;
                        _recommendations = _applyFilters(_recommendations);
                      });
                    }),
                    _buildContextChip(
                        'Afternoon', 'afternoon', _selectedTimeOfDay, (value) {
                      setState(() {
                        _selectedTimeOfDay = value;
                        _recommendations = _applyFilters(_recommendations);
                      });
                    }),
                    _buildContextChip('Evening', 'evening', _selectedTimeOfDay,
                        (value) {
                      setState(() {
                        _selectedTimeOfDay = value;
                        _recommendations = _applyFilters(_recommendations);
                      });
                    }),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Energy Level
          Row(
            children: [
              const Icon(Icons.battery_charging_full, size: 20),
              const SizedBox(width: 8),
              const Text('Energy:',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(width: 12),
              Expanded(
                child: Wrap(
                  spacing: 8,
                  children: [
                    _buildContextChip('Low', 'low', _selectedEnergyLevel,
                        (value) {
                      setState(() {
                        _selectedEnergyLevel = value;
                        _recommendations = _applyFilters(_recommendations);
                      });
                    }),
                    _buildContextChip('Medium', 'medium', _selectedEnergyLevel,
                        (value) {
                      setState(() {
                        _selectedEnergyLevel = value;
                        _recommendations = _applyFilters(_recommendations);
                      });
                    }),
                    _buildContextChip('High', 'high', _selectedEnergyLevel,
                        (value) {
                      setState(() {
                        _selectedEnergyLevel = value;
                        _recommendations = _applyFilters(_recommendations);
                      });
                    }),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContextChip(String label, String value, String currentValue,
      Function(String) onSelected) {
    final isSelected = currentValue == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          onSelected(value);
        }
      },
      selectedColor:
          Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
      checkmarkColor: Theme.of(context).colorScheme.primary,
    );
  }

  Widget _buildPriorityFilter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          const Text(
            'Priority:',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildPriorityChip('All', 'all'),
                  const SizedBox(width: 8),
                  _buildPriorityChip('High', 'high'),
                  const SizedBox(width: 8),
                  _buildPriorityChip('Medium', 'medium'),
                  const SizedBox(width: 8),
                  _buildPriorityChip('Low', 'low'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriorityChip(String label, String value) {
    final isSelected = _filterPriority == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _filterPriority = value;
            _loadRecommendations();
          });
        }
      },
      selectedColor:
          Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
    );
  }

  Widget _buildPerformanceMetricsButton() {
    return Card(
      elevation: 4,
      color: Colors.teal.shade50,
      child: InkWell(
        onTap: () {
          Navigator.of(context).pushNamed('/analytics/performance-metrics');
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.teal,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.bar_chart,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'View Performance Metrics',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'See detailed analytics and track your progress',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[700],
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                color: Colors.teal,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecommendationCard(StudyRecommendation recommendation) {
    final priorityColor = _getPriorityColor(recommendation.priority);
    final typeIcon = _getTypeIcon(recommendation.type);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: priorityColor.withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: priorityColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    typeIcon,
                    color: priorityColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recommendation.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _buildPriorityBadge(
                              recommendation.priority, priorityColor),
                          const SizedBox(width: 8),
                          _buildTimeBadge(recommendation.estimatedTime),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Description
            Text(
              recommendation.description,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
              ),
            ),

            // Reasoning (if available)
            if (recommendation.reasoning.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline,
                        size: 20, color: Colors.blue.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        recommendation.reasoning,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.blue.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Expected Improvement
            if (recommendation.expectedImprovement > 0) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.trending_up,
                      size: 18, color: Colors.green.shade700),
                  const SizedBox(width: 4),
                  Text(
                    'Expected improvement: ${(recommendation.expectedImprovement * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.green.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],

            // Resources
            if (recommendation.resources.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Recommended Resources:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: recommendation.resources
                    .take(5)
                    .map((resource) => Chip(
                          label: Text(
                            resource,
                            style: const TextStyle(fontSize: 11),
                          ),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                        ))
                    .toList(),
              ),
            ],

            // Action Button
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  _startRecommendedActivity(recommendation);
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start This Activity'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: priorityColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriorityBadge(String priority, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        priority.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _buildTimeBadge(int minutes) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.schedule, size: 12, color: Colors.grey),
          const SizedBox(width: 4),
          Text(
            '${minutes}min',
            style: const TextStyle(
              fontSize: 11,
              color: Colors.grey,
            ),
          ),
        ],
      ),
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
              Icons.lightbulb_outline,
              size: 80,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'No Suggestions Available',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try adjusting your filters or start studying to get personalized recommendations',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade500,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _selectedTimeOfDay = 'any';
                  _selectedEnergyLevel = 'medium';
                  _filterPriority = 'all';
                });
                _loadRecommendations();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Reset Filters'),
            ),
          ],
        ),
      ),
    );
  }

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.blue;
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'weak_area_focus':
      case 'focus_area':
        return Icons.flag;
      case 'learning_style':
        return Icons.school;
      case 'spaced_repetition':
      case 'review':
        return Icons.repeat;
      case 'break':
        return Icons.coffee;
      case 'practice':
        return Icons.fitness_center;
      case 'concept_mastery':
        return Icons.emoji_objects;
      case 'time_management':
        return Icons.schedule;
      case 'study_technique':
        return Icons.psychology;
      default:
        return Icons.star;
    }
  }

  void _startRecommendedActivity(StudyRecommendation recommendation) {
    // Show confirmation dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(recommendation.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Duration: ${recommendation.estimatedTime} minutes'),
            const SizedBox(height: 8),
            Text('Priority: ${recommendation.priority}'),
            const SizedBox(height: 16),
            const Text(
              'This will navigate you to the appropriate study screen.',
              style: TextStyle(fontSize: 13),
            ),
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

              // Navigate to appropriate screen based on recommendation type
              _handleRecommendationAction(recommendation);
            },
            child: const Text('Start'),
          ),
        ],
      ),
    );
  }

  /// Handle navigation based on recommendation type
  void _handleRecommendationAction(StudyRecommendation recommendation) {
    // Extract subject/topic from title or description if available
    final subject = recommendation.title.split(' ').first;

    switch (recommendation.type) {
      case 'weak_area_focus':
        // Navigate to focused study session on weak topic
        Navigator.of(context).pushNamed(
          '/study/flashcard_session',
          arguments: {
            'subject': subject,
            'topic': recommendation.title,
            'duration': recommendation.estimatedTime,
            'focusMode': 'weak_areas',
            'resources': recommendation.resources,
          },
        );
        break;

      case 'learning_style':
        // Navigate to learning style optimized content
        if (recommendation.description.toLowerCase().contains('video')) {
          // Video learning
          Navigator.of(context).pushNamed(
            '/study/video',
            arguments: {
              'subject': subject,
              'topic': recommendation.title,
            },
          );
        } else if (recommendation.description.toLowerCase().contains('quiz') ||
            recommendation.description.toLowerCase().contains('practice')) {
          // Practice quiz
          Navigator.of(context).pushNamed(
            '/exams/practice',
            arguments: {
              'subject': subject,
              'mode': 'practice',
            },
          );
        } else {
          // Default to flashcard session
          Navigator.of(context).pushNamed(
            '/study/flashcard_session',
            arguments: {
              'subject': subject,
              'topic': recommendation.title,
              'duration': recommendation.estimatedTime,
            },
          );
        }
        break;

      case 'study_pattern':
        // Navigate to AI scheduler to optimize study pattern
        Navigator.of(context).pushNamed(
          '/ai/scheduler',
          arguments: {
            'recommendation': recommendation.toMap(),
            'optimizeFor': 'study_pattern',
          },
        );
        break;

      case 'goal_focused':
        // Navigate to goal-specific study session
        Navigator.of(context).pushNamed(
          '/study/flashcard_session',
          arguments: {
            'subject': subject,
            'topic': recommendation.title,
            'duration': recommendation.estimatedTime,
            'goalOriented': true,
          },
        );
        break;

      default:
        // Generic study session
        Navigator.of(context).pushNamed(
          '/study/flashcard_session',
          arguments: {
            'subject': subject,
            'topic': recommendation.title,
            'duration': recommendation.estimatedTime,
          },
        );
    }

    // Show feedback
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Starting ${recommendation.title}...'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Study Suggestions Help'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'What are Study Suggestions?',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'AI-powered recommendations tailored to your learning needs, '
                'performance, and current context.',
              ),
              const SizedBox(height: 16),
              const Text(
                'Context Settings:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _buildHelpItem(
                'Time of Day',
                'Suggestions adapt based on when you study. Morning: high-concentration tasks, Evening: lighter review tasks.',
              ),
              _buildHelpItem(
                'Energy Level',
                'Low: short, easy tasks (≤30min). High: challenging, longer tasks. Medium: balanced mix.',
              ),
              const SizedBox(height: 16),
              const Text(
                'Priority Levels:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              _buildHelpItem(
                'High',
                'Critical areas needing immediate attention',
              ),
              _buildHelpItem(
                'Medium',
                'Important but not urgent improvements',
              ),
              _buildHelpItem(
                'Low',
                'Nice-to-have enhancements',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpItem(String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(fontSize: 16)),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: Theme.of(context).textTheme.bodyMedium,
                children: [
                  TextSpan(
                    text: '$title: ',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: description),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
