import 'package:flutter/material.dart';
import '../../core/design/mobile_first_design_system.dart';
import '../../theme/app_theme.dart';

/// Progressive Disclosure System
/// 
/// Provides:
/// - Smart feature discovery
/// - Contextual help and guidance
/// - Onboarding tours
/// - Feature introduction overlays
/// - Progressive feature unlocking
class ProgressiveDisclosure {
  /// Show feature introduction overlay
  static void showFeatureIntroduction({
    required BuildContext context,
    required GlobalKey targetKey,
    required String title,
    required String description,
    required VoidCallback onComplete,
    String? actionText,
    VoidCallback? onAction,
  }) {
    final RenderBox renderBox = targetKey.currentContext!.findRenderObject() as RenderBox;
    final position = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => FeatureIntroductionOverlay(
        targetPosition: position,
        targetSize: size,
        title: title,
        description: description,
        onComplete: onComplete,
        actionText: actionText,
        onAction: onAction,
      ),
    );
  }

  /// Show contextual help
  static void showContextualHelp({
    required BuildContext context,
    required String title,
    required String content,
    List<HelpAction>? actions,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => ContextualHelpSheet(
        title: title,
        content: content,
        actions: actions ?? [],
      ),
    );
  }

  /// Show onboarding tour
  static void showOnboardingTour({
    required BuildContext context,
    required List<TourStep> steps,
    required VoidCallback onComplete,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => OnboardingTour(
        steps: steps,
        onComplete: onComplete,
      ),
    );
  }

  /// Show feature unlock celebration
  static void showFeatureUnlock({
    required BuildContext context,
    required String featureName,
    required String description,
    required IconData icon,
    required VoidCallback onComplete,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => FeatureUnlockDialog(
        featureName: featureName,
        description: description,
        icon: icon,
        onComplete: onComplete,
      ),
    );
  }
}

/// Feature Introduction Overlay
class FeatureIntroductionOverlay extends StatefulWidget {
  final Offset targetPosition;
  final Size targetSize;
  final String title;
  final String description;
  final VoidCallback onComplete;
  final String? actionText;
  final VoidCallback? onAction;

  const FeatureIntroductionOverlay({
    super.key,
    required this.targetPosition,
    required this.targetSize,
    required this.title,
    required this.description,
    required this.onComplete,
    this.actionText,
    this.onAction,
  });

  @override
  State<FeatureIntroductionOverlay> createState() => _FeatureIntroductionOverlayState();
}

class _FeatureIntroductionOverlayState extends State<FeatureIntroductionOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    ));

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // Dark overlay
          Positioned.fill(
            child: GestureDetector(
              onTap: () {
                _animationController.reverse().then((_) {
                  widget.onComplete();
                });
              },
              child: Container(
                color: Colors.black.withValues(alpha: 0.5),
              ),
            ),
          ),
          
          // Highlighted target
          Positioned(
            left: widget.targetPosition.dx - 8,
            top: widget.targetPosition.dy - 8,
            child: Container(
              width: widget.targetSize.width + 16,
              height: widget.targetSize.height + 16,
              decoration: BoxDecoration(
                border: Border.all(
                  color: AppTheme.primaryColor,
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withValues(alpha: 0.3),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
          ),
          
          // Tooltip
          Positioned(
            left: widget.targetPosition.dx + widget.targetSize.width + 16,
            top: widget.targetPosition.dy,
            child: AnimatedBuilder(
              animation: _animationController,
              builder: (context, child) {
                return FadeTransition(
                  opacity: _fadeAnimation,
                  child: ScaleTransition(
                    scale: _scaleAnimation,
                    child: Container(
                      width: 280,
                      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 20,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.title,
                            style: MobileFirstTypography.headlineMedium.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: MobileFirstDesignSystem.spacingS),
                          Text(
                            widget.description,
                            style: MobileFirstTypography.bodyMedium.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: MobileFirstDesignSystem.spacingM),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (widget.actionText != null && widget.onAction != null) ...[
                                TextButton(
                                  onPressed: () {
                                    widget.onAction!();
                                    widget.onComplete();
                                  },
                                  child: Text(widget.actionText!),
                                ),
                                const SizedBox(width: MobileFirstDesignSystem.spacingS),
                              ],
                              ElevatedButton(
                                onPressed: () {
                                  _animationController.reverse().then((_) {
                                    widget.onComplete();
                                  });
                                },
                                style: MobileFirstButtonStyles.primary,
                                child: const Text('Got it'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Contextual Help Sheet
class ContextualHelpSheet extends StatelessWidget {
  final String title;
  final String content;
  final List<HelpAction> actions;

  const ContextualHelpSheet({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          const SizedBox(height: 20),
          
          // Title
          Text(
            title,
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Content
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              content,
              style: MobileFirstTypography.bodyMedium.copyWith(
                color: AppTheme.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          
          const SizedBox(height: 20),
          
          // Actions
          if (actions.isNotEmpty) ...[
            ...actions.map((action) => ListTile(
              leading: Icon(action.icon),
              title: Text(action.title),
              subtitle: action.subtitle != null ? Text(action.subtitle!) : null,
              onTap: () {
                Navigator.pop(context);
                action.onTap();
              },
            )),
          ],
          
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

/// Onboarding Tour
class OnboardingTour extends StatefulWidget {
  final List<TourStep> steps;
  final VoidCallback onComplete;

  const OnboardingTour({
    super.key,
    required this.steps,
    required this.onComplete,
  });

  @override
  State<OnboardingTour> createState() => _OnboardingTourState();
}

class _OnboardingTourState extends State<OnboardingTour>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  int _currentStep = 0;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentStep = widget.steps[_currentStep];
    
    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // Dark overlay
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.5),
            ),
          ),
          
          // Step content
          Positioned.fill(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Center(
                child: Container(
                  margin: const EdgeInsets.all(20),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Step indicator
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(widget.steps.length, (index) {
                          return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: index == _currentStep
                                  ? AppTheme.primaryColor
                                  : Colors.grey[300],
                              shape: BoxShape.circle,
                            ),
                          );
                        }),
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Step content
                      if (currentStep.icon != null) ...[
                        Icon(
                          currentStep.icon,
                          size: 48,
                          color: AppTheme.primaryColor,
                        ),
                        const SizedBox(height: 16),
                      ],
                      
                      Text(
                        currentStep.title,
                        style: MobileFirstTypography.headlineMedium.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      
                      const SizedBox(height: 12),
                      
                      Text(
                        currentStep.description,
                        style: MobileFirstTypography.bodyMedium.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Navigation buttons
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (_currentStep > 0)
                            TextButton(
                              onPressed: _previousStep,
                              child: const Text('Previous'),
                            )
                          else
                            const SizedBox(width: 80),
                          
                          ElevatedButton(
                            onPressed: _nextStep,
                            style: MobileFirstButtonStyles.primary,
                            child: Text(
                              _currentStep == widget.steps.length - 1
                                  ? 'Finish'
                                  : 'Next',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
      _animationController.reset();
      _animationController.forward();
    }
  }

  void _nextStep() {
    if (_currentStep < widget.steps.length - 1) {
      setState(() {
        _currentStep++;
      });
      _animationController.reset();
      _animationController.forward();
    } else {
      widget.onComplete();
    }
  }
}

/// Feature Unlock Dialog
class FeatureUnlockDialog extends StatefulWidget {
  final String featureName;
  final String description;
  final IconData icon;
  final VoidCallback onComplete;

  const FeatureUnlockDialog({
    super.key,
    required this.featureName,
    required this.description,
    required this.icon,
    required this.onComplete,
  });

  @override
  State<FeatureUnlockDialog> createState() => _FeatureUnlockDialogState();
}

class _FeatureUnlockDialogState extends State<FeatureUnlockDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotationAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    ));
    
    _rotationAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Center(
        child: AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return ScaleTransition(
              scale: _scaleAnimation,
              child: Container(
                margin: const EdgeInsets.all(20),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Celebration icon
                    RotationTransition(
                      turns: _rotationAnimation,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          widget.icon,
                          size: 48,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    Text(
                      '🎉 Feature Unlocked!',
                      style: MobileFirstTypography.headlineMedium.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    
                    const SizedBox(height: 8),
                    
                    Text(
                      widget.featureName,
                      style: MobileFirstTypography.headlineSmall.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    
                    const SizedBox(height: 12),
                    
                    Text(
                      widget.description,
                      style: MobileFirstTypography.bodyMedium.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    
                    const SizedBox(height: 24),
                    
                    ElevatedButton(
                      onPressed: widget.onComplete,
                      style: MobileFirstButtonStyles.primary,
                      child: const Text('Start Using'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// Data Models
class TourStep {
  final String title;
  final String description;
  final IconData? icon;

  const TourStep({
    required this.title,
    required this.description,
    this.icon,
  });
}

class HelpAction {
  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const HelpAction({
    required this.title,
    this.subtitle,
    required this.icon,
    required this.onTap,
  });
}
