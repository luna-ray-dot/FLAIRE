import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:ui';
import '../../controllers/onboarding_controller.dart';
import '../../models/onboarding/onboarding_question.dart';
import '../../services/user_session_service.dart';
import '../../services/sound_service.dart';
import '../../widgets/navigation/main_navigation_wrapper.dart';
import '../../l10n/app_localizations.dart';

/// Beautiful onboarding screen with card-based glassmorphism design
/// Creates personalized learning profile through 10 essential questions
/// Shows ONLY on first login after signup, cannot be skipped
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({Key? key}) : super(key: key);

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late PageController _pageController;

  // Celebration animation for after each question
  late AnimationController _celebrationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _celebrationFadeAnimation;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.3, 0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );

    // Celebration animation setup
    _celebrationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.2).animate(
      CurvedAnimation(
        parent: _celebrationController,
        curve: Curves.elasticOut,
      ),
    );

    _celebrationFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _celebrationController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeIn),
      ),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _celebrationController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _onQuestionChanged(int index) {
    _animationController.reset();
    _animationController.forward();
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => OnboardingController(),
      child: Scaffold(
        body: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.1),
                    Theme.of(context)
                        .colorScheme
                        .secondary
                        .withValues(alpha: 0.1),
                    Theme.of(context)
                        .colorScheme
                        .tertiary
                        .withValues(alpha: 0.1),
                  ],
                ),
              ),
              child: SafeArea(
                child: Consumer<OnboardingController>(
                  builder: (context, controller, child) {
                    if (controller.isLoading) {
                      return _buildLoadingScreen();
                    }

                    return Column(
                      children: [
                        _buildHeader(controller),
                        _buildProgressBar(controller),
                        Expanded(
                          child: PageView.builder(
                            physics: const NeverScrollableScrollPhysics(),
                            controller: _pageController,
                            itemCount: controller.questions.length,
                            itemBuilder: (context, index) {
                              return FadeTransition(
                                opacity: _fadeAnimation,
                                child: SlideTransition(
                                  position: _slideAnimation,
                                  child: _buildQuestionCard(
                                    controller,
                                    controller.questions[index],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        _buildNavigationButtons(controller),
                      ],
                    );
                  },
                ),
              ),
            ),
            // Celebration animation overlay
            _buildCelebrationOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(OnboardingController controller) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n?.personalizeYourLearning ?? 'Let\'s Personalize Your Learning',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n?.answerQuestionsForStudyPlan ??
                'Answer these questions to create your optimal study plan',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar(OnboardingController controller) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${l10n?.question ?? 'Question'} ${controller.currentQuestionIndex + 1}/${controller.questions.length}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.primary,
                    ),
              ),
              Text(
                '${(controller.progress * 100).toInt()}%',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.primary,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: controller.progress,
              minHeight: 8,
              backgroundColor:
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation<Color>(
                Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(
    OnboardingController controller,
    OnboardingQuestion question,
  ) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.all(32.0),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.2),
                    Colors.white.withValues(alpha: 0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    question.question,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                  ),
                  if (question.hint != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      question.hint!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.6),
                          ),
                    ),
                  ],
                  const SizedBox(height: 32),
                  _buildAnswerWidget(controller, question),
                  if (controller.errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      controller.errorMessage!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnswerWidget(
    OnboardingController controller,
    OnboardingQuestion question,
  ) {
    switch (question.type) {
      case QuestionType.multiSelect:
        return _buildMultiSelectAnswer(controller, question);
      case QuestionType.singleSelect:
        return _buildSingleSelectAnswer(controller, question);
      case QuestionType.slider:
        return _buildSliderAnswer(controller, question);
      case QuestionType.text:
        return _buildTextAnswer(controller, question);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildMultiSelectAnswer(
    OnboardingController controller,
    OnboardingQuestion question,
  ) {
    final selectedOptions =
        (controller.getAnswer(question.id) as List?)?.cast<String>() ?? [];

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: question.options!.map((option) {
        final isSelected = selectedOptions.contains(option);
        return FilterChip(
          label: Text(option),
          selected: isSelected,
          onSelected: (selected) {
            // Haptic feedback on selection
            HapticFeedback.lightImpact();

            final newSelection = List<String>.from(selectedOptions);
            if (selected) {
              newSelection.add(option);
            } else {
              newSelection.remove(option);
            }
            controller.saveAnswer(newSelection);
          },
          selectedColor:
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
          checkmarkColor: Theme.of(context).colorScheme.primary,
          backgroundColor: Colors.white.withValues(alpha: 0.1),
          side: BorderSide(
            color: isSelected
                ? Theme.of(context).colorScheme.primary
                : Colors.white.withValues(alpha: 0.3),
            width: 1.5,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSingleSelectAnswer(
    OnboardingController controller,
    OnboardingQuestion question,
  ) {
    final selectedOption = controller.getAnswer(question.id) as String?;

    return Column(
      children: question.options!.map((option) {
        final isSelected = selectedOption == option;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: InkWell(
            onTap: () {
              // Haptic feedback on selection
              HapticFeedback.lightImpact();
              controller.saveAnswer(option);
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isSelected
                    ? Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.2)
                    : Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? Theme.of(context).colorScheme.primary
                      : Colors.white.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isSelected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: isSelected
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      option,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSliderAnswer(
    OnboardingController controller,
    OnboardingQuestion question,
  ) {
    final value = (controller.getAnswer(question.id) as num?)?.toDouble() ??
        question.defaultValue!;

    return Column(
      children: [
        Text(
          '${value.toInt()} minutes',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
        ),
        const SizedBox(height: 16),
        Slider(
          value: value,
          min: question.minValue!,
          max: question.maxValue!,
          divisions: ((question.maxValue! - question.minValue!) / 5).toInt(),
          label: '${value.toInt()} min',
          onChanged: (newValue) {
            // Haptic feedback on slider change
            HapticFeedback.selectionClick();
            controller.saveAnswer(newValue);
          },
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${question.minValue!.toInt()} min',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6),
                  ),
            ),
            Text(
              '${question.maxValue!.toInt()} min',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6),
                  ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTextAnswer(
    OnboardingController controller,
    OnboardingQuestion question,
  ) {
    final textController = TextEditingController(
      text: controller.getAnswer(question.id) as String? ?? '',
    );

    return TextField(
      controller: textController,
      maxLines: 3,
      decoration: InputDecoration(
        hintText: question.hint ?? 'Type your answer...',
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.1),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.3),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.3),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.primary,
            width: 2,
          ),
        ),
      ),
      onChanged: (value) => controller.saveAnswer(value),
    );
  }

  Widget _buildNavigationButtons(OnboardingController controller) {
    final hasAnswer = controller.answers.containsKey(
      controller.currentQuestion.id,
    );
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Row(
        children: [
          if (controller.canGoPrevious)
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  controller.previousQuestion();
                  _onQuestionChanged(controller.currentQuestionIndex);
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.primary,
                    width: 2,
                  ),
                ),
                child: Text(l10n?.back ?? 'Back'),
              ),
            ),
          if (controller.canGoPrevious) const SizedBox(width: 16),
          Expanded(
            flex: controller.canGoPrevious ? 1 : 2,
            child: ElevatedButton(
              onPressed: hasAnswer ? () => _handleNext(controller) : null,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                backgroundColor: Theme.of(context).colorScheme.primary,
                disabledBackgroundColor: Theme.of(context)
                    .colorScheme
                    .primary
                    .withValues(alpha: 0.3),
              ),
              child: Text(
                controller.isLastQuestion
                    ? (l10n?.createProfile ?? 'Create Profile')
                    : (l10n?.next ?? 'Next'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleNext(OnboardingController controller) async {
    // Haptic feedback for button press
    HapticFeedback.mediumImpact();

    // Play motivational completion sound
    try {
      await SoundService().playSound('achievement_unlock');
    } catch (e) {
      // Fallback to haptic if sound fails
      await HapticFeedback.heavyImpact();
    }

    // Show celebration animation
    await _celebrationController.forward();

    if (controller.isLastQuestion) {
      // Submit onboarding
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(l10n?.pleaseSignInToContinue ??
                  'Please sign in to continue')),
        );
        return;
      }

      final success = await controller.submitOnboarding(userId);

      if (!mounted) return;

      if (success) {
        // Play completion sound
        try {
          await SoundService().playSound('level_up');
        } catch (e) {
          // Ignore sound errors
        }

        // Mark onboarding as completed in session
        await UserSessionService().markOnboardingCompleted();

        // Navigate to dashboard
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => const MainNavigationWrapper(),
          ),
          (route) => false, // Remove all previous routes
        );
      } else {
        // Show error message and allow retry
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(controller.errorMessage ??
                'Failed to create learning profile. Please try again.'),
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: l10n?.retry ?? 'Retry',
              onPressed: () => _handleNext(controller),
            ),
          ),
        );
      }
    } else {
      // Reset celebration for next question
      await Future.delayed(const Duration(milliseconds: 300));
      _celebrationController.reset();

      controller.nextQuestion();
      _onQuestionChanged(controller.currentQuestionIndex);
    }
  }

  Widget _buildLoadingScreen() {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(48.0),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: 0.2),
                  Colors.white.withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  l10n?.creatingYourLearningProfile ??
                      'Creating Your Learning Profile',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  l10n?.aiAnalyzingResponses ??
                      'AI is analyzing your responses...',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Celebration animation that appears after each question is answered
  Widget _buildCelebrationOverlay() {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _celebrationController,
        builder: (context, child) {
          if (_celebrationController.value == 0) {
            return const SizedBox.shrink();
          }

          return Center(
            child: FadeTransition(
              opacity: _celebrationFadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Theme.of(context)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.8),
                        Theme.of(context)
                            .colorScheme
                            .secondary
                            .withValues(alpha: 0.6),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.5),
                        blurRadius: 40,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.check_circle,
                    size: 60,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
