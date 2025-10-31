import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../theme/flaire_design_system.dart';
import '../../theme/flaire_design_helpers.dart';
import '../../navigation/app_router.dart';
import '../../services/integration_service.dart';

/// Optimized Onboarding Screen
///
/// Reduced from 20 to 10 essential questions
/// Features:
/// - Visual card-based interface
/// - Skip option with dialog
/// - Back button navigation
/// - Progress indicator
/// - Smooth animations
/// - Estimated time display

class OptimizedOnboardingScreen extends StatefulWidget {
  const OptimizedOnboardingScreen({super.key});

  @override
  State<OptimizedOnboardingScreen> createState() =>
      _OptimizedOnboardingScreenState();
}

class _OptimizedOnboardingScreenState extends State<OptimizedOnboardingScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentQuestionIndex = 0;
  final Map<String, String> _answers = {};
  bool _isSubmitting = false;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: FlaireAnimations.normal,
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  // 10 Essential Questions (reduced from 20)
  final List<OnboardingQuestion> _questions = const [
    OnboardingQuestion(
      id: 'learning_style',
      title: 'How do you prefer to learn?',
      subtitle: 'Choose your primary learning style',
      icon: Icons.psychology_outlined,
      iconColor: FlaireColors.primary,
      options: [
        OnboardingOption(
          value: 'visual',
          title: 'Visual Learner',
          subtitle: 'Videos, diagrams, and images',
          icon: Icons.visibility_outlined,
          color: FlaireColors.info,
        ),
        OnboardingOption(
          value: 'reading',
          title: 'Reading/Writing',
          subtitle: 'Textbooks, articles, and notes',
          icon: Icons.menu_book_outlined,
          color: FlaireColors.secondary,
        ),
        OnboardingOption(
          value: 'auditory',
          title: 'Auditory Learner',
          subtitle: 'Lectures and discussions',
          icon: Icons.headphones_outlined,
          color: FlaireColors.accent,
        ),
        OnboardingOption(
          value: 'kinesthetic',
          title: 'Hands-On',
          subtitle: 'Activities and experiments',
          icon: Icons.handyman_outlined,
          color: FlaireColors.success,
        ),
      ],
    ),
    OnboardingQuestion(
      id: 'primary_goal',
      title: 'What\'s your main study goal?',
      subtitle: 'We\'ll personalize your experience',
      icon: Icons.flag_outlined,
      iconColor: FlaireColors.accent,
      options: [
        OnboardingOption(
          value: 'exams',
          title: 'Pass Exams',
          subtitle: 'Maintain good grades',
          icon: Icons.school_outlined,
          color: FlaireColors.primary,
        ),
        OnboardingOption(
          value: 'mastery',
          title: 'Master Subjects',
          subtitle: 'Deep understanding',
          icon: Icons.psychology_outlined,
          color: FlaireColors.secondary,
        ),
        OnboardingOption(
          value: 'test_prep',
          title: 'Test Preparation',
          subtitle: 'SAT, ACT, GRE, etc.',
          icon: Icons.edit_note_outlined,
          color: FlaireColors.info,
        ),
        OnboardingOption(
          value: 'career',
          title: 'Career Prep',
          subtitle: 'College or job ready',
          icon: Icons.work_outline,
          color: FlaireColors.success,
        ),
      ],
    ),
    OnboardingQuestion(
      id: 'available_time',
      title: 'How much time can you dedicate weekly?',
      subtitle: 'Be realistic - we\'ll work with your schedule',
      icon: Icons.schedule_outlined,
      iconColor: FlaireColors.info,
      options: [
        OnboardingOption(
          value: '0-5',
          title: '0-5 hours',
          subtitle: 'Light study schedule',
          icon: Icons.battery_2_bar_outlined,
          color: FlaireColors.warning,
        ),
        OnboardingOption(
          value: '5-10',
          title: '5-10 hours',
          subtitle: 'Moderate commitment',
          icon: Icons.battery_4_bar_outlined,
          color: FlaireColors.info,
        ),
        OnboardingOption(
          value: '10-15',
          title: '10-15 hours',
          subtitle: 'Serious student',
          icon: Icons.battery_5_bar_outlined,
          color: FlaireColors.success,
        ),
        OnboardingOption(
          value: '15+',
          title: '15+ hours',
          subtitle: 'Intensive study mode',
          icon: Icons.battery_full_outlined,
          color: FlaireColors.primary,
        ),
      ],
    ),
    OnboardingQuestion(
      id: 'study_time',
      title: 'When are you most alert?',
      subtitle: 'We\'ll schedule study sessions accordingly',
      icon: Icons.wb_sunny_outlined,
      iconColor: FlaireColors.warning,
      options: [
        OnboardingOption(
          value: 'morning',
          title: 'Morning',
          subtitle: '6 AM - 12 PM',
          icon: Icons.wb_sunny_outlined,
          color: FlaireColors.warning,
        ),
        OnboardingOption(
          value: 'afternoon',
          title: 'Afternoon',
          subtitle: '12 PM - 5 PM',
          icon: Icons.wb_twilight_outlined,
          color: FlaireColors.info,
        ),
        OnboardingOption(
          value: 'evening',
          title: 'Evening',
          subtitle: '5 PM - 9 PM',
          icon: Icons.nights_stay_outlined,
          color: FlaireColors.secondary,
        ),
        OnboardingOption(
          value: 'night',
          title: 'Night',
          subtitle: '9 PM - 12 AM',
          icon: Icons.dark_mode_outlined,
          color: FlaireColors.accent,
        ),
      ],
    ),
    OnboardingQuestion(
      id: 'focus_duration',
      title: 'How long can you focus without a break?',
      subtitle: 'We\'ll create optimal study blocks',
      icon: Icons.timer_outlined,
      iconColor: FlaireColors.success,
      options: [
        OnboardingOption(
          value: '15-30',
          title: '15-30 minutes',
          subtitle: 'Short bursts',
          icon: Icons.timelapse_outlined,
          color: FlaireColors.warning,
        ),
        OnboardingOption(
          value: '30-45',
          title: '30-45 minutes',
          subtitle: 'Standard focus',
          icon: Icons.schedule_outlined,
          color: FlaireColors.info,
        ),
        OnboardingOption(
          value: '45-60',
          title: '45-60 minutes',
          subtitle: 'Extended focus',
          icon: Icons.access_time_outlined,
          color: FlaireColors.success,
        ),
        OnboardingOption(
          value: '60+',
          title: '60+ minutes',
          subtitle: 'Deep work',
          icon: Icons.hourglass_full_outlined,
          color: FlaireColors.primary,
        ),
      ],
    ),
    OnboardingQuestion(
      id: 'primary_subject',
      title: 'Which subject needs most attention?',
      subtitle: 'We\'ll prioritize this in your plan',
      icon: Icons.lightbulb_outline,
      iconColor: FlaireColors.secondary,
      options: [
        OnboardingOption(
          value: 'math',
          title: 'Mathematics',
          subtitle: 'Algebra, Calculus, etc.',
          icon: Icons.calculate_outlined,
          color: FlaireColors.primary,
        ),
        OnboardingOption(
          value: 'science',
          title: 'Science',
          subtitle: 'Physics, Chemistry, Biology',
          icon: Icons.science_outlined,
          color: FlaireColors.info,
        ),
        OnboardingOption(
          value: 'language',
          title: 'Language Arts',
          subtitle: 'Reading, Writing, Literature',
          icon: Icons.menu_book_outlined,
          color: FlaireColors.accent,
        ),
        OnboardingOption(
          value: 'history',
          title: 'History/Social',
          subtitle: 'World events and cultures',
          icon: Icons.public_outlined,
          color: FlaireColors.secondary,
        ),
        OnboardingOption(
          value: 'foreign',
          title: 'Foreign Language',
          subtitle: 'Spanish, French, etc.',
          icon: Icons.translate_outlined,
          color: FlaireColors.success,
        ),
        OnboardingOption(
          value: 'other',
          title: 'Other',
          subtitle: 'Different subject',
          icon: Icons.more_horiz,
          color: FlaireColors.warning,
        ),
      ],
    ),
    OnboardingQuestion(
      id: 'motivation_type',
      title: 'What motivates you most?',
      subtitle: 'We\'ll use this to keep you engaged',
      icon: Icons.emoji_events_outlined,
      iconColor: FlaireColors.warning,
      options: [
        OnboardingOption(
          value: 'grades',
          title: 'Good Grades',
          subtitle: 'Academic recognition',
          icon: Icons.star_outlined,
          color: FlaireColors.accent,
        ),
        OnboardingOption(
          value: 'understanding',
          title: 'Understanding',
          subtitle: 'How things work',
          icon: Icons.psychology_outlined,
          color: FlaireColors.info,
        ),
        OnboardingOption(
          value: 'competition',
          title: 'Competition',
          subtitle: 'Beat my peers',
          icon: Icons.sports_score_outlined,
          color: FlaireColors.error,
        ),
        OnboardingOption(
          value: 'curiosity',
          title: 'Curiosity',
          subtitle: 'Personal interest',
          icon: Icons.explore_outlined,
          color: FlaireColors.success,
        ),
      ],
    ),
    OnboardingQuestion(
      id: 'study_method',
      title: 'Which method works best for you?',
      subtitle: 'Choose your preferred approach',
      icon: Icons.create_outlined,
      iconColor: FlaireColors.info,
      options: [
        OnboardingOption(
          value: 'reading',
          title: 'Reading & Notes',
          subtitle: 'Traditional study',
          icon: Icons.edit_note_outlined,
          color: FlaireColors.secondary,
        ),
        OnboardingOption(
          value: 'flashcards',
          title: 'Flashcards',
          subtitle: 'Active recall',
          icon: Icons.library_books_outlined,
          color: FlaireColors.primary,
        ),
        OnboardingOption(
          value: 'practice',
          title: 'Practice Problems',
          subtitle: 'Learn by doing',
          icon: Icons.assignment_outlined,
          color: FlaireColors.success,
        ),
        OnboardingOption(
          value: 'group',
          title: 'Group Study',
          subtitle: 'Learn together',
          icon: Icons.groups_outlined,
          color: FlaireColors.accent,
        ),
        OnboardingOption(
          value: 'teaching',
          title: 'Teaching Others',
          subtitle: 'Explain to learn',
          icon: Icons.school_outlined,
          color: FlaireColors.info,
        ),
      ],
    ),
    OnboardingQuestion(
      id: 'difficulty_preference',
      title: 'How do you like to start?',
      subtitle: 'Choose your approach to new topics',
      icon: Icons.trending_up_outlined,
      iconColor: FlaireColors.success,
      options: [
        OnboardingOption(
          value: 'easy_first',
          title: 'Start Easy',
          subtitle: 'Build confidence gradually',
          icon: Icons.sentiment_satisfied_outlined,
          color: FlaireColors.success,
        ),
        OnboardingOption(
          value: 'challenge',
          title: 'Jump to Challenge',
          subtitle: 'Learn from difficulty',
          icon: Icons.whatshot_outlined,
          color: FlaireColors.error,
        ),
        OnboardingOption(
          value: 'mixed',
          title: 'Mixed Approach',
          subtitle: 'Balance easy and hard',
          icon: Icons.shuffle_outlined,
          color: FlaireColors.info,
        ),
        OnboardingOption(
          value: 'practical',
          title: 'Practical First',
          subtitle: 'Real-world applications',
          icon: Icons.engineering_outlined,
          color: FlaireColors.accent,
        ),
      ],
    ),
    OnboardingQuestion(
      id: 'reminder_preference',
      title: 'How often should we remind you?',
      subtitle: 'We\'ll send study reminders',
      icon: Icons.notifications_outlined,
      iconColor: FlaireColors.accent,
      options: [
        OnboardingOption(
          value: 'daily',
          title: 'Daily',
          subtitle: 'Every day',
          icon: Icons.today_outlined,
          color: FlaireColors.primary,
        ),
        OnboardingOption(
          value: 'few_times',
          title: 'Few Times a Week',
          subtitle: '2-3 times weekly',
          icon: Icons.event_outlined,
          color: FlaireColors.info,
        ),
        OnboardingOption(
          value: 'weekly',
          title: 'Weekly',
          subtitle: 'Once a week',
          icon: Icons.date_range_outlined,
          color: FlaireColors.success,
        ),
        OnboardingOption(
          value: 'none',
          title: 'No Reminders',
          subtitle: 'I\'ll check myself',
          icon: Icons.notifications_off_outlined,
          color: FlaireColors.warning,
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: FlaireColorHelpers.background(context),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            spaceLg,
            _buildProgressIndicator(),
            spaceLg,
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _questions.length,
                onPageChanged: (index) {
                  setState(() => _currentQuestionIndex = index);
                  _animationController.forward(from: 0);
                },
                itemBuilder: (context, index) {
                  return FadeTransition(
                    opacity: _fadeAnimation,
                    child: _buildQuestionCard(_questions[index]),
                  );
                },
              ),
            ),
            _buildNavigationButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: EdgeInsets.all(FlaireSpacing.md),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Skip button
          Semantics(
            label: 'Skip personalization',
            hint: 'Skip onboarding and use default settings',
            child: TextButton.icon(
              onPressed: _showSkipDialog,
              icon: Icon(Icons.skip_next, size: FlaireIconSizes.md),
              label: Text(
                'Skip',
                style: FlaireTypography.labelLarge,
              ),
              style: TextButton.styleFrom(
                foregroundColor: FlaireColorHelpers.textSecondary(context),
              ),
            ),
          ),

          // Time estimate
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: FlaireSpacing.sm,
              vertical: FlaireSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: FlaireColors.primary.withValues(alpha: 0.1),
              borderRadius: FlaireBorderRadius.fullRadius,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: FlaireIconSizes.sm,
                  color: FlaireColors.primary,
                ),
                hSpaceXs,
                Text(
                  '~2 min left',
                  style: FlaireTypography.labelSmall.copyWith(
                    color: FlaireColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator() {
    final progress = (_currentQuestionIndex + 1) / _questions.length;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: FlaireSpacing.md),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Question ${_currentQuestionIndex + 1} of ${_questions.length}',
                style: FlaireTypography.labelLarge.copyWith(
                  color: FlaireColorHelpers.textSecondary(context),
                ),
              ),
              Text(
                '${(progress * 100).toInt()}%',
                style: FlaireTypography.labelLarge.copyWith(
                  color: FlaireColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          spaceSm,
          ClipRRect(
            borderRadius: FlaireBorderRadius.fullRadius,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: context.isDarkMode
                  ? FlaireColors.neutralDark200
                  : FlaireColors.neutral200,
              valueColor: AlwaysStoppedAnimation<Color>(FlaireColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(OnboardingQuestion question) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: FlaireSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Question header
          Container(
            padding: EdgeInsets.all(FlaireSpacing.lg),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  question.iconColor.withValues(alpha: 0.1),
                  question.iconColor.withValues(alpha: 0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: FlaireBorderRadius.xlRadius,
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(FlaireSpacing.md),
                  decoration: BoxDecoration(
                    color: question.iconColor.withValues(alpha: 0.2),
                    borderRadius: FlaireBorderRadius.mdRadius,
                  ),
                  child: Icon(
                    question.icon,
                    color: question.iconColor,
                    size: FlaireIconSizes.xl,
                  ),
                ),
                hSpaceMd,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        question.title,
                        style: FlaireTypography.h5.copyWith(
                          color: FlaireColorHelpers.textPrimary(context),
                        ),
                      ),
                      spaceXs,
                      Text(
                        question.subtitle,
                        style: FlaireTypography.bodySmall.copyWith(
                          color: FlaireColorHelpers.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          spaceLg,

          // Options
          ...question.options.map((option) => _buildOptionCard(
                question.id,
                option,
              )),

          spaceXl,
        ],
      ),
    );
  }

  Widget _buildOptionCard(String questionId, OnboardingOption option) {
    final isSelected = _answers[questionId] == option.value;

    return Semantics(
      label: option.title,
      hint: option.subtitle,
      selected: isSelected,
      button: true,
      child: AnimatedContainer(
        duration: FlaireAnimations.fast,
        margin: EdgeInsets.only(bottom: FlaireSpacing.sm),
        child: InkWell(
          onTap: () => _selectOption(questionId, option.value),
          borderRadius: FlaireBorderRadius.lgRadius,
          child: Container(
            padding: EdgeInsets.all(FlaireSpacing.md),
            decoration: BoxDecoration(
              color: isSelected
                  ? option.color.withValues(alpha: 0.1)
                  : FlaireColorHelpers.surface(context),
              borderRadius: FlaireBorderRadius.lgRadius,
              border: Border.all(
                color: isSelected
                    ? option.color
                    : FlaireColorHelpers.border(context),
                width: isSelected ? 2 : 1,
              ),
              boxShadow: isSelected ? FlaireElevation.shadowSm : null,
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(FlaireSpacing.sm),
                  decoration: BoxDecoration(
                    color:
                        option.color.withValues(alpha: isSelected ? 0.2 : 0.1),
                    borderRadius: FlaireBorderRadius.smRadius,
                  ),
                  child: Icon(
                    option.icon,
                    color: option.color,
                    size: FlaireIconSizes.lg,
                  ),
                ),
                hSpaceMd,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        option.title,
                        style: FlaireTypography.labelLarge.copyWith(
                          color: FlaireColorHelpers.textPrimary(context),
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                      spaceXs,
                      Text(
                        option.subtitle,
                        style: FlaireTypography.bodySmall.copyWith(
                          color: FlaireColorHelpers.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  Icon(
                    Icons.check_circle,
                    color: option.color,
                    size: FlaireIconSizes.lg,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationButtons() {
    final canGoBack = _currentQuestionIndex > 0;
    final canGoNext =
        _answers.containsKey(_questions[_currentQuestionIndex].id);
    final isLastQuestion = _currentQuestionIndex == _questions.length - 1;

    return Container(
      padding: EdgeInsets.all(FlaireSpacing.md),
      decoration: BoxDecoration(
        color: FlaireColorHelpers.surface(context),
        boxShadow: FlaireElevation.shadowMd,
      ),
      child: Row(
        children: [
          // Back button
          if (canGoBack)
            Semantics(
              label: 'Go back to previous question',
              button: true,
              child: OutlinedButton.icon(
                onPressed: _goToPreviousQuestion,
                icon: Icon(Icons.arrow_back, size: FlaireIconSizes.md),
                label: Text('Back'),
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(
                    horizontal: FlaireSpacing.lg,
                    vertical: FlaireSpacing.md,
                  ),
                  minimumSize: Size(
                    FlaireTouchTargets.comfortable,
                    FlaireTouchTargets.comfortable,
                  ),
                ),
              ),
            ),

          if (canGoBack) hSpaceMd,

          // Next/Finish button
          Expanded(
            child: Semantics(
              label:
                  isLastQuestion ? 'Finish onboarding' : 'Go to next question',
              button: true,
              enabled: canGoNext,
              child: ElevatedButton(
                onPressed: canGoNext
                    ? (isLastQuestion ? _submitOnboarding : _goToNextQuestion)
                    : null,
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: FlaireSpacing.md),
                  minimumSize: Size(
                    double.infinity,
                    FlaireTouchTargets.comfortable,
                  ),
                ),
                child: _isSubmitting
                    ? SizedBox(
                        height: FlaireIconSizes.md,
                        width: FlaireIconSizes.md,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(FlaireColors.white),
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            isLastQuestion ? 'Finish' : 'Next',
                            style: FlaireTypography.button,
                          ),
                          hSpaceSm,
                          Icon(
                            isLastQuestion ? Icons.check : Icons.arrow_forward,
                            size: FlaireIconSizes.md,
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _selectOption(String questionId, String value) {
    setState(() {
      _answers[questionId] = value;
    });

    // Auto-advance after selection (optional, can be removed)
    Future.delayed(FlaireAnimations.fast, () {
      if (mounted && _currentQuestionIndex < _questions.length - 1) {
        _goToNextQuestion();
      }
    });
  }

  void _goToNextQuestion() {
    if (_currentQuestionIndex < _questions.length - 1) {
      _pageController.nextPage(
        duration: FlaireAnimations.normal,
        curve: Curves.easeInOut,
      );
    }
  }

  void _goToPreviousQuestion() {
    if (_currentQuestionIndex > 0) {
      _pageController.previousPage(
        duration: FlaireAnimations.normal,
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _showSkipDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Skip Personalization?',
          style: FlaireTypography.h5,
        ),
        content: Text(
          'We can give you better study recommendations if you complete these questions. '
          'You can always update your preferences later in settings.',
          style: FlaireTypography.bodyMedium.copyWith(
            color: FlaireColorHelpers.textSecondary(context),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Continue Setup'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: FlaireColors.warning,
            ),
            child: Text('Skip for Now'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      _submitOnboarding(useDefaults: true);
    }
  }

  Future<void> _submitOnboarding({bool useDefaults = false}) async {
    print('🚀 ONBOARDING: _submitOnboarding called, useDefaults: $useDefaults');
    setState(() => _isSubmitting = true);

    try {
      final authProvider = context.read<AuthProvider>();
      final integrationService = context.read<IntegrationService>();

      final userId = authProvider.user?.id ?? '';
      print('🔑 ONBOARDING: userId = $userId');

      if (userId.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.fixed,
              content: Text('User not authenticated. Please sign in again.'),
            ),
          );
        }
        return;
      }

      // Use default answers if skipped
      final finalAnswers = useDefaults ? _getDefaultAnswers() : _answers;
      print('📝 ONBOARDING: Final answers = $finalAnswers');

      // Save onboarding answers and check result
      print(
          '💾 ONBOARDING: Calling integrationService.saveOnboardingAnswers...');
      final result = await integrationService.saveOnboardingAnswers(
        userId: userId,
        answers: finalAnswers,
      );
      print('📊 ONBOARDING: Result received - isError: ${result.isError}');

      if (!mounted) return;

      if (result.isError) {
        // Show error message with details
        print('❌ ONBOARDING: Error message = ${result.errorMessage}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.fixed,
            content: Text(result.errorMessage ??
                'Failed to save preferences. Please try again.'),
          ),
        );
        return;
      }

      // Show success message
      print('✅ ONBOARDING: Success! Showing success message and navigating...');

      if (!mounted) return;

      // 🔄 CRITICAL: Refresh user data to update onboardingCompleted flag
      // This ensures the app knows onboarding is complete and won't show it again
      print(
          '🔄 ONBOARDING: Refreshing user data to sync onboardingCompleted flag...');
      await authProvider.refreshUser();
      print('✅ ONBOARDING: User data refreshed successfully');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.fixed,
          content: Text(
            useDefaults
                ? 'Welcome! You can update preferences anytime in settings.'
                : 'Great! Your personalized study plan is ready! 🎉',
          ),
        ),
      );

      // Small delay to show success message
      await Future.delayed(const Duration(milliseconds: 500));

      if (!mounted) return;

      // Navigate to dashboard
      AppRouter.pushNamedAndRemoveUntil(
        context,
        AppRouter.dashboardRoute,
      );
    } catch (e) {
      print('🔥 ONBOARDING: EXCEPTION CAUGHT: $e');
      print('📚 Stack trace: ${StackTrace.current}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.fixed,
            content: Text('Failed to save preferences: ${e.toString()}'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Map<String, String> _getDefaultAnswers() {
    return {
      'learning_style': 'reading',
      'primary_goal': 'exams',
      'available_time': '5-10',
      'study_time': 'afternoon',
      'focus_duration': '30-45',
      'primary_subject': 'math',
      'motivation_type': 'understanding',
      'study_method': 'flashcards',
      'difficulty_preference': 'easy_first',
      'reminder_preference': 'few_times',
    };
  }
}

// Models
class OnboardingQuestion {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final List<OnboardingOption> options;

  const OnboardingQuestion({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.options,
  });
}

class OnboardingOption {
  final String value;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  const OnboardingOption({
    required this.value,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
}
