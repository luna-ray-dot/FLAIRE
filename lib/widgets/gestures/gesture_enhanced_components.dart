import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/design/mobile_first_design_system.dart';
import '../../theme/app_theme.dart';
import 'gesture_navigation.dart';
import '../ui/enhanced_components.dart';

/// Gesture-Enhanced Components
///
/// Provides gesture-enabled versions of common components
/// with haptic feedback and modern interactions
class GestureEnhancedComponents {
  /// Gesture-Enhanced Card with Swipe Actions
  static Widget swipeableCard({
    required Widget child,
    required List<SwipeAction> leftActions,
    required List<SwipeAction> rightActions,
    VoidCallback? onTap,
    VoidCallback? onLongPress,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
  }) {
    return SwipeableCard(
      leftActions: leftActions,
      rightActions: rightActions,
      child: HapticGestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,
        hapticType: HapticFeedbackType.light,
        child: EnhancedCard(
          padding: padding,
          margin: margin,
          isInteractive: onTap != null,
          child: child,
        ),
      ),
    );
  }

  /// Gesture-Enhanced List Tile
  static Widget swipeableListTile({
    required String title,
    String? subtitle,
    Widget? leading,
    Widget? trailing,
    VoidCallback? onTap,
    List<SwipeAction>? swipeActions,
    bool isSelected = false,
  }) {
    Widget listTile = EnhancedListTile(
      title: title,
      subtitle: subtitle,
      leading: leading,
      trailing: trailing,
      onTap: onTap,
      isSelected: isSelected,
    );

    if (swipeActions != null && swipeActions.isNotEmpty) {
      return SwipeableCard(
        rightActions: swipeActions,
        child: listTile,
      );
    }

    return HapticGestureDetector(
      onTap: onTap,
      hapticType: HapticFeedbackType.light,
      child: listTile,
    );
  }

  /// Gesture-Enhanced Button
  static Widget hapticButton({
    required String text,
    required VoidCallback? onPressed,
    IconData? icon,
    ButtonType type = ButtonType.primary,
    ButtonSize size = ButtonSize.medium,
    bool isLoading = false,
    bool isFullWidth = false,
    HapticFeedbackType hapticType = HapticFeedbackType.medium,
  }) {
    return HapticGestureDetector(
      onTap: onPressed,
      hapticType: hapticType,
      enableHaptic: onPressed != null,
      child: EnhancedButton(
        text: text,
        onPressed: onPressed,
        icon: icon,
        type: type,
        size: size,
        isLoading: isLoading,
        isFullWidth: isFullWidth,
      ),
    );
  }

  /// Gesture-Enhanced Floating Action Button
  static Widget hapticFAB({
    required VoidCallback? onPressed,
    required IconData icon,
    String? tooltip,
    HapticFeedbackType hapticType = HapticFeedbackType.medium,
  }) {
    return HapticGestureDetector(
      onTap: onPressed,
      hapticType: hapticType,
      enableHaptic: onPressed != null,
      child: FloatingActionButton(
        onPressed: onPressed,
        tooltip: tooltip,
        backgroundColor: AppTheme.primaryColor,
        child: Icon(icon, color: Colors.white),
      ),
    );
  }

  /// Gesture-Enhanced Icon Button
  static Widget hapticIconButton({
    required IconData icon,
    required VoidCallback? onPressed,
    String? tooltip,
    Color? color,
    double? iconSize,
    HapticFeedbackType hapticType = HapticFeedbackType.light,
  }) {
    return HapticGestureDetector(
      onTap: onPressed,
      hapticType: hapticType,
      enableHaptic: onPressed != null,
      child: IconButton(
        icon: Icon(icon, color: color, size: iconSize),
        onPressed: onPressed,
        tooltip: tooltip,
      ),
    );
  }

  /// Gesture-Enhanced List Tile
  static Widget hapticListTile({
    required String title,
    String? subtitle,
    Widget? leading,
    Widget? trailing,
    required VoidCallback? onTap,
    VoidCallback? onLongPress,
    bool enabled = true,
    HapticFeedbackType hapticType = HapticFeedbackType.light,
  }) {
    return HapticGestureDetector(
      onTap: enabled ? onTap : null,
      onLongPress: enabled ? onLongPress : null,
      hapticType: hapticType,
      enableHaptic: enabled && onTap != null,
      child: ListTile(
        title: Text(title),
        subtitle: subtitle != null ? Text(subtitle) : null,
        leading: leading,
        trailing: trailing,
        onTap: enabled ? onTap : null,
        onLongPress: enabled ? onLongPress : null,
        enabled: enabled,
      ),
    );
  }

  /// Gesture-Enhanced Switch
  static Widget hapticSwitch({
    required bool value,
    required ValueChanged<bool> onChanged,
    String? semanticLabel,
    String? semanticHint,
    HapticFeedbackType hapticType = HapticFeedbackType.light,
  }) {
    return HapticGestureDetector(
      onTap: () => onChanged(!value),
      hapticType: hapticType,
      child: Switch(
        value: value,
        onChanged: (newValue) {
          HapticFeedback.lightImpact();
          onChanged(newValue);
        },
        activeColor: AppTheme.primaryColor,
      ),
    );
  }

  /// Gesture-Enhanced Checkbox
  static Widget hapticCheckbox({
    required bool value,
    required ValueChanged<bool?> onChanged,
    String? semanticLabel,
    String? semanticHint,
    HapticFeedbackType hapticType = HapticFeedbackType.light,
  }) {
    return HapticGestureDetector(
      onTap: () => onChanged(!value),
      hapticType: hapticType,
      child: Checkbox(
        value: value,
        onChanged: (newValue) {
          HapticFeedback.lightImpact();
          onChanged(newValue);
        },
        activeColor: AppTheme.primaryColor,
      ),
    );
  }

  /// Gesture-Enhanced Slider
  static Widget hapticSlider({
    required double value,
    required ValueChanged<double> onChanged,
    required double min,
    required double max,
    int? divisions,
    String? semanticLabel,
    String? semanticHint,
    HapticFeedbackType hapticType = HapticFeedbackType.light,
  }) {
    return Slider(
      value: value,
      onChanged: (newValue) {
        HapticFeedback.lightImpact();
        onChanged(newValue);
      },
      min: min,
      max: max,
      divisions: divisions,
      activeColor: AppTheme.primaryColor,
    );
  }

  /// Gesture-Enhanced Tab Bar
  static Widget hapticTabBar({
    required TabController controller,
    required List<Widget> tabs,
    HapticFeedbackType hapticType = HapticFeedbackType.light,
  }) {
    return TabBar(
      controller: controller,
      tabs: tabs,
      onTap: (index) {
        HapticFeedback.lightImpact();
      },
      indicatorColor: AppTheme.primaryColor,
      labelColor: AppTheme.primaryColor,
      unselectedLabelColor: AppTheme.textSecondary,
    );
  }

  /// Gesture-Enhanced Bottom Navigation
  static Widget hapticBottomNavigation({
    required int currentIndex,
    required ValueChanged<int> onIndexChanged,
    required List<BottomNavigationBarItem> items,
    HapticFeedbackType hapticType = HapticFeedbackType.light,
  }) {
    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: (index) {
        HapticFeedback.lightImpact();
        onIndexChanged(index);
      },
      type: BottomNavigationBarType.fixed,
      items: items,
      selectedItemColor: AppTheme.primaryColor,
      unselectedItemColor: AppTheme.textSecondary,
    );
  }

  /// Gesture-Enhanced Drawer Item
  static Widget hapticDrawerItem({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
    bool isSelected = false,
    Widget? trailing,
    HapticFeedbackType hapticType = HapticFeedbackType.light,
  }) {
    return HapticGestureDetector(
      onTap: onTap,
      hapticType: hapticType,
      child: ListTile(
        leading: Icon(
          icon,
          color: isSelected ? AppTheme.primaryColor : AppTheme.textPrimary,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isSelected ? AppTheme.primaryColor : AppTheme.textPrimary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        trailing: trailing,
        selected: isSelected,
        selectedTileColor: AppTheme.primaryColor.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
        ),
      ),
    );
  }

  /// Gesture-Enhanced Chip
  static Widget hapticChip({
    required String label,
    required VoidCallback onTap,
    bool isSelected = false,
    IconData? icon,
    Color? backgroundColor,
    Color? textColor,
    HapticFeedbackType hapticType = HapticFeedbackType.light,
  }) {
    return HapticGestureDetector(
      onTap: onTap,
      hapticType: hapticType,
      child: FilterChip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16),
              const SizedBox(width: 4),
            ],
            Text(label),
          ],
        ),
        selected: isSelected,
        onSelected: (selected) {
          HapticFeedback.lightImpact();
          onTap();
        },
        backgroundColor: backgroundColor ?? Colors.grey[100],
        selectedColor: AppTheme.primaryColor.withValues(alpha: 0.2),
        checkmarkColor: AppTheme.primaryColor,
        labelStyle: TextStyle(
          color: isSelected
              ? AppTheme.primaryColor
              : textColor ?? AppTheme.textPrimary,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
          side: BorderSide(
            color: isSelected ? AppTheme.primaryColor : Colors.grey[300]!,
            width: 1,
          ),
        ),
      ),
    );
  }

  /// Gesture-Enhanced Expansion Tile
  static Widget hapticExpansionTile({
    required String title,
    required Widget children,
    Widget? leading,
    Widget? trailing,
    bool initiallyExpanded = false,
    HapticFeedbackType hapticType = HapticFeedbackType.light,
  }) {
    return ExpansionTile(
      title: Text(title),
      leading: leading,
      trailing: trailing,
      initiallyExpanded: initiallyExpanded,
      onExpansionChanged: (expanded) {
        HapticFeedback.lightImpact();
      },
      children: [children],
    );
  }

  /// Gesture-Enhanced Stepper
  static Widget hapticStepper({
    required List<Step> steps,
    required int currentStep,
    required ValueChanged<int> onStepTapped,
    required ValueChanged<int> onStepContinue,
    required VoidCallback? onStepCancel,
    HapticFeedbackType hapticType = HapticFeedbackType.light,
  }) {
    return Stepper(
      steps: steps,
      currentStep: currentStep,
      onStepTapped: (step) {
        HapticFeedback.lightImpact();
        onStepTapped(step);
      },
      onStepContinue: () {
        HapticFeedback.lightImpact();
        onStepContinue(currentStep);
      },
      onStepCancel: () {
        HapticFeedback.lightImpact();
        onStepCancel?.call();
      },
    );
  }
}

/// Gesture-Enhanced Study Card
class GestureStudyCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final List<SwipeAction>? swipeActions;
  final bool isCompleted;
  final double progress;

  const GestureStudyCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    this.swipeActions,
    this.isCompleted = false,
    this.progress = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    Widget cardContent = EnhancedCard(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingS),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius:
                      BorderRadius.circular(MobileFirstDesignSystem.radiusM),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),
              const SizedBox(width: MobileFirstDesignSystem.spacingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: MobileFirstTypography.headlineMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: MobileFirstTypography.bodyMedium.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isCompleted)
                Icon(
                  Icons.check_circle,
                  color: AppTheme.successColor,
                  size: 24,
                ),
            ],
          ),
          if (progress > 0) ...[
            const SizedBox(height: MobileFirstDesignSystem.spacingM),
            LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ],
        ],
      ),
    );

    if (swipeActions != null && swipeActions!.isNotEmpty) {
      return SwipeableCard(
        rightActions: swipeActions!,
        child: HapticGestureDetector(
          onTap: onTap,
          hapticType: HapticFeedbackType.light,
          child: cardContent,
        ),
      );
    }

    return HapticGestureDetector(
      onTap: onTap,
      hapticType: HapticFeedbackType.light,
      child: cardContent,
    );
  }
}

/// Gesture-Enhanced Battle Card
class GestureBattleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String opponent;
  final String timeLeft;
  final VoidCallback onTap;
  final List<SwipeAction>? swipeActions;
  final bool isActive;
  final Color statusColor;

  const GestureBattleCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.opponent,
    required this.timeLeft,
    required this.onTap,
    this.swipeActions,
    this.isActive = false,
    this.statusColor = AppTheme.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    Widget cardContent = EnhancedCard(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingS),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius:
                      BorderRadius.circular(MobileFirstDesignSystem.radiusM),
                ),
                child: Icon(
                  Icons.sports_esports,
                  color: statusColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: MobileFirstDesignSystem.spacingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: MobileFirstTypography.headlineMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: MobileFirstTypography.bodyMedium.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isActive)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: MobileFirstDesignSystem.spacingS,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.successColor,
                    borderRadius:
                        BorderRadius.circular(MobileFirstDesignSystem.radiusS),
                  ),
                  child: Text(
                    'Active',
                    style: MobileFirstTypography.bodySmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'vs $opponent',
                style: MobileFirstTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                timeLeft,
                style: MobileFirstTypography.bodyMedium.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (swipeActions != null && swipeActions!.isNotEmpty) {
      return SwipeableCard(
        rightActions: swipeActions!,
        child: HapticGestureDetector(
          onTap: onTap,
          hapticType: HapticFeedbackType.light,
          child: cardContent,
        ),
      );
    }

    return HapticGestureDetector(
      onTap: onTap,
      hapticType: HapticFeedbackType.light,
      child: cardContent,
    );
  }
}
