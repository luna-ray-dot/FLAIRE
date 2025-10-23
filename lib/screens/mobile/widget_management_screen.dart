// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/mobile_first_service.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../widgets/ui/error_widget.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class WidgetManagementScreen extends StatefulWidget {
  const WidgetManagementScreen({super.key});

  @override
  State<WidgetManagementScreen> createState() => _WidgetManagementScreenState();
}

class _WidgetManagementScreenState extends State<WidgetManagementScreen> {
  @override
  void initState() {
    super.initState();
    _loadWidgets();
  }

  Future<void> _loadWidgets() async {
    final service = context.read<MobileFirstService>();
    await service.getAvailableWidgets();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Widget Management',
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
            onPressed: _loadWidgets,
          ),
        ],
      ),
      body: Consumer<MobileFirstService>(
        builder: (context, service, child) {
          if (service.isLoading) {
            return const LoadingWidget();
          }

          if (service.hasError) {
            return ErrorDisplay(
              message: service.errorMessage ?? 'Failed to load widgets',
              onRetry: _loadWidgets,
            );
          }

          final widgets = service.availableWidgets;

          if (widgets.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: _loadWidgets,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildWidgetCategory('Study Widgets',
                    widgets.where((w) => w.category == 'study').toList()),
                _buildWidgetCategory('Battle Widgets',
                    widgets.where((w) => w.category == 'battle').toList()),
                _buildWidgetCategory('Progress Widgets',
                    widgets.where((w) => w.category == 'progress').toList()),
                _buildWidgetCategory('Quick Actions',
                    widgets.where((w) => w.category == 'actions').toList()),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.widgets_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Widgets Available',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Widgets will be available soon to provide quick access to app features',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[500],
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildWidgetCategory(String title, List<AppWidget> widgets) {
    if (widgets.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
        ),
        ...widgets.map((widget) => _buildWidgetCard(widget)),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildWidgetCard(AppWidget widget) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: _getWidgetColor(widget.category).withValues(alpha: 0.1),
                  ),
                  child: Icon(
                    _getWidgetIcon(widget.type),
                    color: _getWidgetColor(widget.category),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.name,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      Text(
                        widget.description,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: widget.isEnabled,
                  onChanged: (value) => _toggleWidget(widget, value),
                ),
              ],
            ),

            if (widget.isEnabled) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.green.withValues(alpha: 0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 16,
                          color: Colors.green[600],
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Widget Preview:',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green[700],
                                  ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _buildWidgetPreview(widget),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Widget settings
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _configureWidget(widget),
                    icon: const Icon(Icons.settings, size: 16),
                    label: const Text('Configure'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _previewWidget(widget),
                    icon: const Icon(Icons.visibility, size: 16),
                    label: const Text('Preview'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWidgetPreview(AppWidget widget) {
    switch (widget.type) {
      case 'study_timer':
        return _buildStudyTimerPreview();
      case 'flashcard_quick':
        return _buildFlashcardPreview();
      case 'battle_status':
        return _buildBattleStatusPreview();
      case 'progress_chart':
        return _buildProgressChartPreview();
      case 'quick_actions':
        return _buildQuickActionsPreview();
      default:
        return Text(
          'Preview not available for ${widget.type}',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
              ),
        );
    }
  }

  Widget _buildStudyTimerPreview() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.timer, color: Colors.blue[600], size: 20),
          const SizedBox(width: 8),
          Text(
            'Study Timer: 25:00',
            style: TextStyle(
              color: Colors.blue[700],
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFlashcardPreview() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.purple.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.quiz, color: Colors.purple[600], size: 20),
          const SizedBox(width: 8),
          Text(
            'Next: Math Flashcards',
            style: TextStyle(
              color: Colors.purple[700],
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBattleStatusPreview() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.sports_esports, color: Colors.orange[600], size: 20),
          const SizedBox(width: 8),
          Text(
            'Active Battles: 2',
            style: TextStyle(
              color: Colors.orange[700],
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressChartPreview() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.trending_up, color: Colors.green[600], size: 20),
          const SizedBox(width: 8),
          Text(
            'Weekly Progress: 85%',
            style: TextStyle(
              color: Colors.green[700],
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsPreview() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.flash_on, color: Colors.red[600], size: 20),
          const SizedBox(width: 8),
          Text(
            'Quick Start Study',
            style: TextStyle(
              color: Colors.red[700],
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleWidget(AppWidget widget, bool enabled) async {
    final service = context.read<MobileFirstService>();

    try {
      await service.toggleWidget(widget.id, enabled);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(enabled
                ? '${widget.name} widget enabled!'
                : '${widget.name} widget disabled!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to toggle widget: $e')),
        );
      }
    }
  }

  void _configureWidget(AppWidget widget) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Configure ${widget.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              title: const Text('Show on Home Screen'),
              value: widget.showOnHome,
              onChanged: (value) {
                // Update widget setting
              },
            ),
            SwitchListTile(
              title: const Text('Auto-refresh'),
              value: widget.autoRefresh,
              onChanged: (value) {
                // Update widget setting
              },
            ),
            if (widget.type == 'study_timer') ...[
              const SizedBox(height: 16),
              const Text('Default Timer Duration:'),
              Slider(
                value: 25.0, // This would come from widget settings
                min: 5,
                max: 60,
                divisions: 11,
                label: '25 minutes',
                onChanged: (value) {
                  // Update timer duration
                },
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${widget.name} configured!')),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _previewWidget(AppWidget widget) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${widget.name} Preview'),
        content: SizedBox(
          width: double.maxFinite,
          height: 200,
          child: Center(
            child: _buildWidgetPreview(widget),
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

  Color _getWidgetColor(String category) {
    switch (category.toLowerCase()) {
      case 'study':
        return Colors.blue;
      case 'battle':
        return Colors.orange;
      case 'progress':
        return Colors.green;
      case 'actions':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getWidgetIcon(String type) {
    switch (type.toLowerCase()) {
      case 'study_timer':
        return Icons.timer;
      case 'flashcard_quick':
        return Icons.quiz;
      case 'battle_status':
        return Icons.sports_esports;
      case 'progress_chart':
        return Icons.trending_up;
      case 'quick_actions':
        return Icons.flash_on;
      default:
        return Icons.widgets;
    }
  }
}
