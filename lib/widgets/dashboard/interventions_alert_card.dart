import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/predictive_intervention_service.dart';
import '../../theme/app_theme.dart';
import '../ui/glass_card.dart';

/// Dashboard card showing active interventions (predictive alerts)
class InterventionsAlertCard extends StatefulWidget {
  const InterventionsAlertCard({super.key});

  @override
  State<InterventionsAlertCard> createState() => _InterventionsAlertCardState();
}

class _InterventionsAlertCardState extends State<InterventionsAlertCard> {
  final PredictiveInterventionService _interventionService =
      PredictiveInterventionService();
  List<Intervention> _interventions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInterventions();
  }

  Future<void> _loadInterventions() async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;

      setState(() => _isLoading = true);

      final interventions =
          await _interventionService.getActiveInterventions(userId);

      if (mounted) {
        setState(() {
          _interventions = interventions;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const GlassCard(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(AppTheme.spacingL),
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    if (_interventions.isEmpty) {
      return const SizedBox.shrink(); // Hide card if no interventions
    }

    // Show only high priority interventions on dashboard
    final highPriority =
        _interventions.where((i) => i.priority == 'high').toList();

    // If no high priority, show up to 2 medium priority
    final displayInterventions = highPriority.isNotEmpty
        ? highPriority.take(2).toList()
        : _interventions.take(2).toList();

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(
                Icons.notifications_active,
                color: AppTheme.errorColor,
                size: 24,
              ),
              const SizedBox(width: AppTheme.spacingS),
              Expanded(
                child: AppTheme.gradientText(
                  'Smart Alerts',
                  style: AppTheme.headline6.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (_interventions.length > displayInterventions.length)
                TextButton(
                  onPressed: () {
                    _showAllInterventions(context);
                  },
                  child: Text(
                    'View All (${_interventions.length})',
                    style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: AppTheme.spacingM),

          // Interventions List
          ...displayInterventions.map((intervention) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
              child: _buildInterventionItem(intervention),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildInterventionItem(Intervention intervention) {
    final priorityColor = _getPriorityColor(intervention.priority);
    final priorityIcon = _getPriorityIcon(intervention.type);

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: priorityColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: priorityColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title with icon and dismiss button
          Row(
            children: [
              Icon(
                priorityIcon,
                color: priorityColor,
                size: 20,
              ),
              const SizedBox(width: AppTheme.spacingS),
              Expanded(
                child: Text(
                  intervention.title,
                  style: AppTheme.bodyLarge.copyWith(
                    fontWeight: FontWeight.bold,
                    color: priorityColor,
                  ),
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.close,
                  size: 18,
                  color: AppTheme.textSecondary,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => _dismissIntervention(intervention),
              ),
            ],
          ),

          const SizedBox(height: AppTheme.spacingS),

          // Description
          Text(
            intervention.description,
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),

          if (intervention.actionItems.isNotEmpty) ...[
            const SizedBox(height: AppTheme.spacingS),

            // Action Items (show first 2)
            ...intervention.actionItems.take(2).map((action) {
              return Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 16,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(width: AppTheme.spacingXS),
                    Expanded(
                      child: Text(
                        action,
                        style: AppTheme.bodySmall.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],

          const SizedBox(height: AppTheme.spacingM),

          // Take Action Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _handleInterventionAction(intervention),
              style: ElevatedButton.styleFrom(
                backgroundColor: priorityColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingM,
                  vertical: AppTheme.spacingS,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
              ),
              child: const Text('Take Action'),
            ),
          ),
        ],
      ),
    );
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'high':
        return AppTheme.errorColor;
      case 'medium':
        return AppTheme.warningColor;
      case 'low':
        return AppTheme.infoColor;
      default:
        return AppTheme.primaryColor;
    }
  }

  IconData _getPriorityIcon(InterventionType type) {
    switch (type) {
      case InterventionType.fallingBehind:
        return Icons.schedule_outlined;
      case InterventionType.forgettingRisk:
        return Icons.psychology_outlined;
      case InterventionType.strugglingTopic:
        return Icons.school_outlined;
      case InterventionType.recommendReview:
        return Icons.refresh_outlined;
      case InterventionType.motivationalBoost:
        return Icons.emoji_events_outlined;
    }
  }

  void _handleInterventionAction(Intervention intervention) {
    // Navigate to appropriate screen based on intervention type
    switch (intervention.type) {
      case InterventionType.fallingBehind:
        // Navigate to study plan
        Navigator.pushNamed(context, '/study-plan');
        break;
      case InterventionType.forgettingRisk:
        // Navigate to flashcards for review
        if (intervention.topic != null) {
          Navigator.pushNamed(
            context,
            '/flashcards',
            arguments: {'topic': intervention.topic},
          );
        }
        break;
      case InterventionType.strugglingTopic:
        // Navigate to topic resources
        if (intervention.topic != null) {
          Navigator.pushNamed(
            context,
            '/study',
            arguments: {'topic': intervention.topic},
          );
        }
        break;
      case InterventionType.recommendReview:
        // Navigate to review session
        Navigator.pushNamed(context, '/review');
        break;
      case InterventionType.motivationalBoost:
        // Navigate to battles or achievements
        Navigator.pushNamed(context, '/battles');
        break;
    }
  }

  Future<void> _dismissIntervention(Intervention intervention) async {
    try {
      await _interventionService.dismissIntervention(intervention.id);

      if (mounted) {
        setState(() {
          _interventions.removeWhere((i) => i.id == intervention.id);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alert dismissed'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to dismiss alert'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showAllInterventions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            color: AppTheme.backgroundColor,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppTheme.radiusL),
            ),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.symmetric(vertical: AppTheme.spacingM),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.textSecondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingL,
                ),
                child: Row(
                  children: [
                    AppTheme.gradientText(
                      'All Smart Alerts',
                      style: AppTheme.headline5.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),

              const Divider(),

              // Interventions list
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.all(AppTheme.spacingL),
                  itemCount: _interventions.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
                      child: _buildInterventionItem(_interventions[index]),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
