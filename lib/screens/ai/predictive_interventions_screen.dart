import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/predictive_intervention_service.dart';
import '../../providers/user_provider.dart';

class PredictiveInterventionsScreen extends StatefulWidget {
  const PredictiveInterventionsScreen({Key? key}) : super(key: key);

  @override
  State<PredictiveInterventionsScreen> createState() =>
      _PredictiveInterventionsScreenState();
}

class _PredictiveInterventionsScreenState
    extends State<PredictiveInterventionsScreen> {
  late final PredictiveInterventionService _interventionService;
  bool isLoading = false;
  bool isChecking = false;
  List<Intervention> interventions = [];
  String filterType = 'all'; // all, high, medium, low

  @override
  void initState() {
    super.initState();
    _interventionService = PredictiveInterventionService();
    _loadInterventions();
  }

  Future<void> _loadInterventions() async {
    setState(() => isLoading = true);

    try {
      final userId = Provider.of<UserProvider>(context, listen: false).user?.id;
      if (userId == null) throw Exception('User not logged in');

      final activeInterventions =
          await _interventionService.getActiveInterventions(userId);

      if (mounted) {
        setState(() {
          interventions = activeInterventions;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading interventions: $e')),
        );
      }
    }
  }

  Future<void> _checkForNewInterventions() async {
    setState(() => isChecking = true);

    try {
      final userId = Provider.of<UserProvider>(context, listen: false).user?.id;
      if (userId == null) throw Exception('User not logged in');

      final newInterventions =
          await _interventionService.checkAndCreateInterventions(
        userId: userId,
      );

      if (mounted) {
        setState(() => isChecking = false);

        if (newInterventions.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No new interventions. You\'re doing great!'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text('Found ${newInterventions.length} new intervention(s)'),
            ),
          );
        }

        await _loadInterventions();
      }
    } catch (e) {
      if (mounted) {
        setState(() => isChecking = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error checking interventions: $e')),
        );
      }
    }
  }

  Future<void> _dismissIntervention(Intervention intervention) async {
    try {
      await _interventionService.dismissIntervention(intervention.id);
      await _loadInterventions();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Intervention dismissed')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error dismissing: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final filteredInterventions = _getFilteredInterventions();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Predictive Interventions'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: isLoading ? null : _loadInterventions,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
              setState(() => filterType = value);
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'all', child: Text('All Priorities')),
              const PopupMenuItem(value: 'high', child: Text('High Priority')),
              const PopupMenuItem(
                  value: 'medium', child: Text('Medium Priority')),
              const PopupMenuItem(value: 'low', child: Text('Low Priority')),
            ],
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadInterventions,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Info Card
                    _buildInfoCard(primaryColor),
                    const SizedBox(height: 24),

                    // Statistics Card
                    _buildStatisticsCard(primaryColor),
                    const SizedBox(height: 24),

                    // Check for New Button
                    _buildCheckButton(primaryColor),
                    const SizedBox(height: 24),

                    // Interventions List
                    _buildInterventionsList(
                        filteredInterventions, primaryColor),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildInfoCard(Color primaryColor) {
    return Card(
      color: primaryColor.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.auto_awesome, color: primaryColor, size: 40),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AI-Powered Interventions',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Get proactive alerts and recommendations based on your '
                    'study patterns, performance trends, and learning goals.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[700],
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

  Widget _buildStatisticsCard(Color primaryColor) {
    final highPriority =
        interventions.where((i) => i.priority == 'high').length;
    final mediumPriority =
        interventions.where((i) => i.priority == 'medium').length;
    final lowPriority = interventions.where((i) => i.priority == 'low').length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Active Interventions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatBox(
                    'High',
                    highPriority.toString(),
                    Colors.red,
                    Icons.priority_high,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatBox(
                    'Medium',
                    mediumPriority.toString(),
                    Colors.orange,
                    Icons.warning,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatBox(
                    'Low',
                    lowPriority.toString(),
                    Colors.blue,
                    Icons.info,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatBox(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckButton(Color primaryColor) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: isChecking ? null : _checkForNewInterventions,
        icon: isChecking
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(Colors.white),
                ),
              )
            : const Icon(Icons.search),
        label: Text(isChecking ? 'Checking...' : 'Check for New Interventions'),
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }

  Widget _buildInterventionsList(
      List<Intervention> filteredList, Color primaryColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              filterType == 'all'
                  ? 'All Interventions'
                  : '${_capitalize(filterType)} Priority',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            if (filteredList.isNotEmpty)
              Text(
                '${filteredList.length} item${filteredList.length != 1 ? 's' : ''}',
                style: TextStyle(color: Colors.grey[600]),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (filteredList.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.check_circle,
                    size: 64,
                    color: Colors.green[300],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No interventions!',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You\'re on track with your studies. Keep up the great work!',
                    style: TextStyle(color: Colors.grey[600]),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          ...filteredList.map((intervention) => _buildInterventionCard(
                intervention,
                primaryColor,
              )),
      ],
    );
  }

  Widget _buildInterventionCard(Intervention intervention, Color primaryColor) {
    final priorityColor = _getPriorityColor(intervention.priority);
    final typeIcon = _getTypeIcon(intervention.type);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: CircleAvatar(
            backgroundColor: priorityColor,
            child: Icon(typeIcon, color: Colors.white, size: 20),
          ),
          title: Text(
            intervention.title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: priorityColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      _capitalize(intervention.priority),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: priorityColor,
                      ),
                    ),
                  ),
                  if (intervention.subject != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      intervention.subject!,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _formatTimestamp(intervention.createdAt),
                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
              ),
            ],
          ),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Description
                  Text(
                    intervention.description,
                    style: const TextStyle(fontSize: 15),
                  ),
                  const SizedBox(height: 16),

                  // Action Items
                  if (intervention.actionItems.isNotEmpty) ...[
                    const Text(
                      'Recommended Actions:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...intervention.actionItems.asMap().entries.map((entry) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: primaryColor,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  '${entry.key + 1}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                entry.value,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 16),
                  ],

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _dismissIntervention(intervention),
                          icon: const Icon(Icons.check, size: 18),
                          label: const Text('Dismiss'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.grey[700],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _takeAction(intervention),
                          icon: const Icon(Icons.play_arrow, size: 18),
                          label: const Text('Take Action'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Integration: Schedule This Intervention
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pushNamed(
                          '/ai/scheduler',
                          arguments: {
                            'title': intervention.title,
                            'description': intervention.description,
                            'priority': intervention.priority,
                          },
                        );
                      },
                      icon: const Icon(Icons.schedule, size: 18),
                      label: const Text('Schedule This'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.green,
                        side: const BorderSide(color: Colors.green),
                      ),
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

  List<Intervention> _getFilteredInterventions() {
    if (filterType == 'all') return interventions;
    return interventions.where((i) => i.priority == filterType).toList();
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  IconData _getTypeIcon(InterventionType type) {
    switch (type) {
      case InterventionType.fallingBehind:
        return Icons.trending_down;
      case InterventionType.forgettingRisk:
        return Icons.memory;
      case InterventionType.strugglingTopic:
        return Icons.warning;
      case InterventionType.recommendReview:
        return Icons.schedule;
      case InterventionType.motivationalBoost:
        return Icons.emoji_events;
    }
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 7) {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
    } else {
      return 'Just now';
    }
  }

  void _takeAction(Intervention intervention) {
    // Navigate to relevant screen based on intervention type
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Take Action'),
        content: Text(
          'This will navigate you to the appropriate screen to address:\n\n'
          '${intervention.title}\n\n'
          'Ready to take action?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);

              // Navigate based on intervention type
              _navigateToIntervention(intervention);
            },
            child: const Text('Go'),
          ),
        ],
      ),
    );
  }

  /// Navigate to appropriate screen based on intervention type
  void _navigateToIntervention(Intervention intervention) {
    switch (intervention.type) {
      case InterventionType.fallingBehind:
        // Navigate to AI scheduler to catch up on study plan
        Navigator.of(context).pushNamed(
          '/ai/scheduler',
          arguments: {
            'intervention': intervention.toMap(),
            'mode': 'catch_up',
          },
        );
        break;

      case InterventionType.forgettingRisk:
        // Navigate to review session for neglected topics
        Navigator.of(context).pushNamed(
          '/study/flashcard_session',
          arguments: {
            'subject': intervention.subject ?? 'General',
            'topic': intervention.topic ?? 'Review',
            'mode': 'review',
            'priority': 'high',
          },
        );
        break;

      case InterventionType.strugglingTopic:
        // Navigate to focused study session on difficult topic
        Navigator.of(context).pushNamed(
          '/study/flashcard_session',
          arguments: {
            'subject': intervention.subject ?? 'General',
            'topic': intervention.topic ?? intervention.title,
            'mode': 'focused_practice',
            'difficulty': 'high',
          },
        );
        break;

      case InterventionType.recommendReview:
        // Navigate to spaced repetition review
        Navigator.of(context).pushNamed(
          '/ceat/memory-graph',
          arguments: {
            'highlightDue': true,
            'startReview': true,
          },
        );
        break;

      case InterventionType.motivationalBoost:
        // Navigate to CEAT motivation profile
        Navigator.of(context).pushNamed(
          '/ceat/motivation-profile',
        );
        break;
    }

    // Show feedback
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Taking action on: ${intervention.title}'),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
