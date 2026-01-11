import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/theme_helper.dart';
import '../../config/responsive_typography.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../services/gesture_service.dart';
import '../../utils/animation_utils.dart';

/// Screen for configuring gesture controls
class GestureControlsScreen extends StatefulWidget {
  const GestureControlsScreen({super.key});

  @override
  State<GestureControlsScreen> createState() => _GestureControlsScreenState();
}

class _GestureControlsScreenState extends State<GestureControlsScreen> {
  final GestureService _gestureService = GestureService();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeGestures();
  }

  Future<void> _initializeGestures() async {
    await _gestureService.initialize();
    if (mounted) {
      setState(() => _isLoading = false);
    }
    _gestureService.addListener(_onGestureServiceChanged);
  }

  void _onGestureServiceChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _gestureService.removeListener(_onGestureServiceChanged);
    super.dispose();
  }

  Future<void> _resetToDefaults() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Gestures'),
        content: const Text(
          'Reset all gesture settings to defaults? Your custom configurations will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _gestureService.resetToDefaults();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gestures reset to defaults'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();
    final settings = _gestureService.settings;
    final gestures = _gestureService.customGestures;

    return Stack(
      children: [
        // Gradient background matching onboarding
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
              ],
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: AppTheme.gradientText(
              'Gesture Controls',
              style: ResponsiveTypography.headline1(context),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: IconThemeData(color: context.overlayIconColor),
            actions: [
              IconButton(
                icon: Icon(Icons.restore, color: context.overlayIconColor),
                onPressed: _resetToDefaults,
                tooltip: 'Reset to defaults',
              ),
            ],
          ),
          body: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildMasterToggle(gradientProvider, settings),
                      const SizedBox(height: 24),
                      _buildAccessibilitySection(gradientProvider, settings),
                      const SizedBox(height: 24),
                      _buildSensitivitySection(gradientProvider, settings),
                      const SizedBox(height: 24),
                      _buildFeedbackSection(gradientProvider, settings),
                      const SizedBox(height: 24),
                      _buildGesturesList(gradientProvider, gestures),
                      const SizedBox(height: 24),
                      _buildPreviewSection(gradientProvider),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildMasterToggle(
      GradientThemeProvider gradientProvider, GestureSettings settings) {
    return SlideInWidget(
      direction: SlideDirection.top,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              gradientProvider.currentGradient.colors.first
                  .withValues(alpha: 0.15),
              gradientProvider.currentGradient.colors.last
                  .withValues(alpha: 0.15),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: gradientProvider.currentGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.gesture,
                color: Colors.white,
                size: 32,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Gesture Controls',
                    style: ResponsiveTypography.headline2(context),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    settings.gesturesEnabled
                        ? 'Swipe, tap, and pinch to navigate'
                        : 'Gestures are disabled',
                    style: ResponsiveTypography.body2(context).copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              value: settings.gesturesEnabled,
              onChanged: (value) {
                _gestureService.setGesturesEnabled(value);
              },
              activeTrackColor: gradientProvider.currentGradient.colors.first
                  .withValues(alpha: 0.5),
              activeThumbColor: gradientProvider.currentGradient.colors.first,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccessibilitySection(
      GradientThemeProvider gradientProvider, GestureSettings settings) {
    return SlideInWidget(
      direction: SlideDirection.left,
      delay: const Duration(milliseconds: 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Accessibility',
            style: ResponsiveTypography.headline2(context),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.purple.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.accessibility_new,
                        color: Colors.purple,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Accessibility Mode',
                            style: ResponsiveTypography.title2(context),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Simplified gestures for easier use',
                            style: ResponsiveTypography.caption1(context)
                                .copyWith(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: settings.accessibilityMode,
                      onChanged: (value) {
                        _gestureService.setAccessibilityMode(value);
                      },
                      activeTrackColor: Colors.purple.withValues(alpha: 0.5),
                      activeThumbColor: Colors.purple,
                    ),
                  ],
                ),
                if (settings.accessibilityMode) ...[
                  const Divider(height: 24),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.purple.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline,
                            size: 18, color: Colors.purple),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Using simplified gesture set designed for accessibility',
                            style: ResponsiveTypography.caption1(context)
                                .copyWith(color: Colors.purple),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSensitivitySection(
      GradientThemeProvider gradientProvider, GestureSettings settings) {
    return SlideInWidget(
      direction: SlideDirection.left,
      delay: const Duration(milliseconds: 150),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sensitivity',
            style: ResponsiveTypography.headline2(context),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                // Swipe Sensitivity
                Row(
                  children: [
                    const Icon(Icons.swipe, color: Colors.blue),
                    const SizedBox(width: 12),
                    Text(
                      'Swipe Sensitivity',
                      style: ResponsiveTypography.title2(context),
                    ),
                    const Spacer(),
                    Text(
                      '${(settings.swipeSensitivity * 100).round()}%',
                      style: ResponsiveTypography.body2(context).copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: settings.swipeSensitivity,
                  min: 0.2,
                  max: 1.0,
                  divisions: 8,
                  activeColor: Colors.blue,
                  onChanged: (value) {
                    _gestureService.updateSettings(
                      settings.copyWith(swipeSensitivity: value),
                    );
                  },
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Less Sensitive',
                      style: ResponsiveTypography.caption1(context)
                          .copyWith(color: Colors.grey),
                    ),
                    Text(
                      'More Sensitive',
                      style: ResponsiveTypography.caption1(context)
                          .copyWith(color: Colors.grey),
                    ),
                  ],
                ),
                const Divider(height: 32),
                // Long Press Duration
                Row(
                  children: [
                    const Icon(Icons.timer, color: Colors.orange),
                    const SizedBox(width: 12),
                    Text(
                      'Long Press Duration',
                      style: ResponsiveTypography.title2(context),
                    ),
                    const Spacer(),
                    Text(
                      '${settings.longPressDuration}ms',
                      style: ResponsiveTypography.body2(context).copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.orange,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: settings.longPressDuration.toDouble(),
                  min: 300,
                  max: 1000,
                  divisions: 7,
                  activeColor: Colors.orange,
                  onChanged: (value) {
                    _gestureService.updateSettings(
                      settings.copyWith(longPressDuration: value.round()),
                    );
                  },
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Shorter',
                      style: ResponsiveTypography.caption1(context)
                          .copyWith(color: Colors.grey),
                    ),
                    Text(
                      'Longer',
                      style: ResponsiveTypography.caption1(context)
                          .copyWith(color: Colors.grey),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackSection(
      GradientThemeProvider gradientProvider, GestureSettings settings) {
    return SlideInWidget(
      direction: SlideDirection.left,
      delay: const Duration(milliseconds: 200),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Feedback',
            style: ResponsiveTypography.headline2(context),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                _buildFeedbackToggle(
                  icon: Icons.vibration,
                  color: Colors.green,
                  title: 'Haptic Feedback',
                  subtitle: 'Vibrate on gesture recognition',
                  value: settings.hapticFeedback,
                  onChanged: (value) {
                    _gestureService.updateSettings(
                      settings.copyWith(hapticFeedback: value),
                    );
                  },
                ),
                const Divider(height: 24),
                _buildFeedbackToggle(
                  icon: Icons.volume_up,
                  color: Colors.teal,
                  title: 'Sound Feedback',
                  subtitle: 'Play sound on gesture recognition',
                  value: settings.soundFeedback,
                  onChanged: (value) {
                    _gestureService.updateSettings(
                      settings.copyWith(soundFeedback: value),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackToggle({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: ResponsiveTypography.title2(context),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: ResponsiveTypography.caption1(context)
                    .copyWith(color: Colors.grey[600]),
              ),
            ],
          ),
        ),
        Switch.adaptive(
          value: value,
          onChanged: onChanged,
          activeTrackColor: color.withValues(alpha: 0.5),
          activeThumbColor: color,
        ),
      ],
    );
  }

  Widget _buildGesturesList(
      GradientThemeProvider gradientProvider, List<CustomGesture> gestures) {
    return SlideInWidget(
      direction: SlideDirection.left,
      delay: const Duration(milliseconds: 250),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Gesture Mappings',
                style: ResponsiveTypography.headline2(context),
              ),
              TextButton.icon(
                onPressed: () => _showAddGestureDialog(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (gestures.isEmpty)
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.gesture, size: 48, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      'No gestures configured',
                      style: ResponsiveTypography.title2(context),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _resetToDefaults,
                      child: const Text('Load Defaults'),
                    ),
                  ],
                ),
              ),
            )
          else
            ...gestures
                .map((gesture) => _buildGestureCard(gesture, gradientProvider)),
        ],
      ),
    );
  }

  Widget _buildGestureCard(
      CustomGesture gesture, GradientThemeProvider gradientProvider) {
    final gestureInfo = GestureService.getGestureInfo(gesture.gestureType);
    final actionInfo = GestureService.getActionInfo(gesture.action);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: gesture.isEnabled
            ? Colors.white
            : Colors.grey.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: gesture.isEnabled
              ? gradientProvider.currentGradient.colors.first
                  .withValues(alpha: 0.3)
              : Colors.grey.withValues(alpha: 0.2),
        ),
        boxShadow: gesture.isEnabled
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: gesture.isEnabled
                  ? gradientProvider.currentGradient.colors.first
                      .withValues(alpha: 0.1)
                  : Colors.grey.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              gestureInfo['icon'] as IconData,
              color: gesture.isEnabled
                  ? gradientProvider.currentGradient.colors.first
                  : Colors.grey,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  gestureInfo['name'] as String,
                  style: ResponsiveTypography.title2(context).copyWith(
                    color: gesture.isEnabled ? null : Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.arrow_forward,
                      size: 14,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      actionInfo['icon'] as IconData,
                      size: 14,
                      color: gesture.isEnabled ? Colors.blue : Colors.grey[400],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      actionInfo['name'] as String,
                      style: ResponsiveTypography.caption1(context).copyWith(
                        color:
                            gesture.isEnabled ? Colors.blue : Colors.grey[400],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: gesture.isEnabled,
            onChanged: (value) {
              _gestureService.toggleGesture(gesture.id, value);
            },
            activeTrackColor: gradientProvider.currentGradient.colors.first
                .withValues(alpha: 0.5),
            activeThumbColor: gradientProvider.currentGradient.colors.first,
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: Colors.grey[400]),
            onSelected: (value) {
              switch (value) {
                case 'edit':
                  _showEditGestureDialog(gesture);
                  break;
                case 'delete':
                  _gestureService.removeGesture(gesture.id);
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit, size: 18),
                    SizedBox(width: 8),
                    Text('Edit Action'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, size: 18, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Delete', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewSection(GradientThemeProvider gradientProvider) {
    return SlideInWidget(
      direction: SlideDirection.bottom,
      delay: const Duration(milliseconds: 300),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Gesture Preview',
            style: ResponsiveTypography.headline2(context),
          ),
          const SizedBox(height: 12),
          Container(
            height: 200,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  gradientProvider.currentGradient.colors.first
                      .withValues(alpha: 0.1),
                  gradientProvider.currentGradient.colors.last
                      .withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: gradientProvider.currentGradient.colors.first
                    .withValues(alpha: 0.3),
                style: BorderStyle.solid,
              ),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.touch_app,
                    size: 48,
                    color: gradientProvider.currentGradient.colors.first,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Try gestures here',
                    style: ResponsiveTypography.title2(context),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Swipe, tap, or long press to test',
                    style: ResponsiveTypography.body2(context).copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddGestureDialog() {
    showDialog(
      context: context,
      builder: (context) => _GestureConfigDialog(
        onSave: (gesture) {
          _gestureService.setGesture(gesture);
        },
      ),
    );
  }

  void _showEditGestureDialog(CustomGesture gesture) {
    showDialog(
      context: context,
      builder: (context) => _GestureConfigDialog(
        existingGesture: gesture,
        onSave: (updatedGesture) {
          _gestureService.setGesture(updatedGesture);
        },
      ),
    );
  }
}

/// Dialog for configuring a gesture
class _GestureConfigDialog extends StatefulWidget {
  final CustomGesture? existingGesture;
  final Function(CustomGesture) onSave;

  const _GestureConfigDialog({
    this.existingGesture,
    required this.onSave,
  });

  @override
  State<_GestureConfigDialog> createState() => _GestureConfigDialogState();
}

class _GestureConfigDialogState extends State<_GestureConfigDialog> {
  late GestureType _selectedGestureType;
  late GestureAction _selectedAction;

  @override
  void initState() {
    super.initState();
    _selectedGestureType =
        widget.existingGesture?.gestureType ?? GestureType.tap;
    _selectedAction = widget.existingGesture?.action ?? GestureAction.none;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title:
          Text(widget.existingGesture != null ? 'Edit Gesture' : 'Add Gesture'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Gesture Type'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(4),
              ),
              child: DropdownButton<GestureType>(
                value: _selectedGestureType,
                isExpanded: true,
                underline: const SizedBox(),
                items: GestureType.values.map((type) {
                  final info = GestureService.getGestureInfo(type);
                  return DropdownMenuItem(
                    value: type,
                    child: Row(
                      children: [
                        Icon(info['icon'] as IconData, size: 20),
                        const SizedBox(width: 8),
                        Text(info['name'] as String),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedGestureType = value);
                  }
                },
              ),
            ),
            const SizedBox(height: 20),
            const Text('Action'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(4),
              ),
              child: DropdownButton<GestureAction>(
                value: _selectedAction,
                isExpanded: true,
                underline: const SizedBox(),
                items: GestureAction.values.map((action) {
                  final info = GestureService.getActionInfo(action);
                  return DropdownMenuItem(
                    value: action,
                    child: Row(
                      children: [
                        Icon(info['icon'] as IconData, size: 20),
                        const SizedBox(width: 8),
                        Text(info['name'] as String),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedAction = value);
                  }
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final gesture = CustomGesture(
              id: widget.existingGesture?.id ??
                  '${_selectedGestureType.name}_${DateTime.now().millisecondsSinceEpoch}',
              name:
                  '${GestureService.getGestureInfo(_selectedGestureType)['name']} - ${GestureService.getActionInfo(_selectedAction)['name']}',
              gestureType: _selectedGestureType,
              action: _selectedAction,
            );
            widget.onSave(gesture);
            Navigator.pop(context);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
