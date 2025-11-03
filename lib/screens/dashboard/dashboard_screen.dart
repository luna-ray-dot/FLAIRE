// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import '../../providers/auth_provider.dart' as app_auth;
import '../../providers/user_provider.dart';
import '../../providers/study_provider.dart';
import '../../providers/exam_provider.dart';
import '../../providers/review_provider.dart';
import '../../providers/analytics_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';
import '../../widgets/dashboard/dashboard_header.dart';
import '../../widgets/dashboard/quick_actions_grid.dart';
import '../../widgets/dashboard/progress_overview_card.dart';
import '../../widgets/dashboard/recent_activity_card.dart';
import '../../widgets/dashboard/upcoming_exams_card.dart';
import '../../widgets/dashboard/study_streak_card.dart';
import '../../widgets/dashboard/ai_recommendations_card.dart';
import '../../widgets/dashboard/xp_level_card.dart';
import '../../widgets/dashboard/upcoming_battles_card.dart';
import '../../widgets/dashboard/ai_study_plan_card_simple.dart';
import '../../widgets/dashboard/interventions_alert_card.dart';
import '../../widgets/dashboard/performance_charts_card.dart';
import '../../widgets/dashboard/ceat_quick_access_card.dart';
// import '../../services/subscription_service.dart'; // COMMENTED: For testing mode
import '../../config/payment_config.dart';
// import '../../models/subscription_models.dart'; // COMMENTED: For testing mode
import '../pricing_page.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../widgets/journal/floating_journal_button.dart';

/// Main Dashboard Screen with Subscription Integration
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // final _subscriptionService = SubscriptionService(); // COMMENTED: For testing mode
  // UserSubscription? _subscription; // Used for subscription state tracking
  bool _isCheckingSubscription = true;
  bool _showTrialBanner = false;
  int _trialDaysRemaining = 0;

  @override
  void initState() {
    super.initState();
    _initializeSubscription();
    // Schedule data loading after the first frame to avoid setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadDashboardData();
      }
    });
  }

  Future<void> _initializeSubscription() async {
    final user = firebase_auth.FirebaseAuth.instance.currentUser;
    if (user == null) {
      // User not logged in, redirect to login
      if (mounted) {
        Navigator.pushReplacementNamed(context, AppRouter.loginRoute);
      }
      return;
    }

    // ==========================================
    // 🔓 SUBSCRIPTION CHECKING DISABLED FOR DEVELOPMENT
    // ==========================================
    // Skip all subscription checks - allow free access
    if (mounted) {
      setState(() {
        _isCheckingSubscription = false;
      });
    }
    return;
    // ==========================================

    /* COMMENTED OUT - SUBSCRIPTION CHECKING
    try {
      // Initialize subscription service
      await _subscriptionService.initialize();

      // Check if user has any subscription
      final subscription =
          await _subscriptionService.getCurrentSubscription(user.uid);

      if (subscription == null) {
        // NEW USER - Start free trial automatically
        final isEligible =
            await _subscriptionService.isEligibleForTrial(user.uid);

        if (isEligible) {
          // Auto-start 7-day trial
          final newTrial = await _subscriptionService.startFreeTrial(user.uid);

          if (mounted) {
            setState(() {
              _subscription = newTrial;
              _isCheckingSubscription = false;
            });

            // Show welcome message
            _showTrialWelcomeDialog();
          }
        } else {
          // User already had trial, show paywall
          if (mounted) {
            setState(() => _isCheckingSubscription = false);
            _showSubscriptionRequired();
          }
        }
      } else {
        // Existing user - check subscription status
        if (mounted) {
          setState(() {
            _subscription = subscription;
            _isCheckingSubscription = false;
          });

          // Log subscription info for debugging
          debugPrint(
              'Subscription loaded: ${_subscription?.duration} (Active: ${_subscription?.isActive})');
        }

        // Check if trial/subscription is expired
        if (!subscription.isActive) {
          if (mounted) {
            _showSubscriptionRequired();
          }
        } else if (subscription.isTrial && subscription.daysRemaining <= 2) {
          // Show trial ending warning
          if (mounted) {
            setState(() {
              _showTrialBanner = true;
              _trialDaysRemaining = subscription.daysRemaining;
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error checking subscription: $e');
      if (mounted) {
        setState(() => _isCheckingSubscription = false);
      }
    }
    */ // END COMMENTED OUT SUBSCRIPTION CHECKING
  }

  Future<void> _loadDashboardData() async {
    // Load all dashboard data in parallel
    await Future.wait([
      context.read<UserProvider>().loadUserProfile(
          context.read<app_auth.AuthProvider>().user?.id ?? ''),
      context.read<StudyProvider>().loadRecentSessions(),
      context.read<ExamProvider>().loadUpcomingExams(),
      context.read<ReviewProvider>().loadFailedQuestions(),
      context.read<AnalyticsProvider>().loadPerformanceData(),
    ]);
  }

  /* COMMENTED: For testing mode - subscription dialogs disabled
  void _showTrialWelcomeDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.celebration, color: Colors.green, size: 32),
            SizedBox(width: 12),
            Text('Welcome to FLAIRE!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '🎉 Your 7-day free trial has started!',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text('Enjoy full access to:'),
            const SizedBox(height: 8),
            _bulletPoint('Unlimited AI tutoring'),
            _bulletPoint('Advanced analytics'),
            _bulletPoint('Battle mode & gamification'),
            _bulletPoint('Group study features'),
            _bulletPoint('All premium content'),
            const SizedBox(height: 12),
            const Text(
              'No credit card required!',
              style:
                  TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Start Exploring'),
          ),
        ],
      ),
    );
  }

  void _showSubscriptionRequired() {
    // Show BLOCKING dialog - user MUST subscribe
    showDialog(
      context: context,
      barrierDismissible: false, // Can't dismiss
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Row(
            children: const [
              Icon(Icons.lock, color: Colors.red, size: 32),
              SizedBox(width: 12),
              Expanded(child: Text('Subscription Required')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Text(
                'Your free trial has ended.',
                style: TextStyle(fontSize: 16),
              ),
              SizedBox(height: 12),
              Text(
                'Subscribe to continue using FLAIRE and unlock all premium features!',
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: _showPricingPage,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
              ),
              child: const Text('View Plans'),
            ),
          ],
        ),
      ),
    );
  }
  */ // END COMMENTED subscription dialogs (except _showPricingPage which is still used)

  void _showPricingPage() {
    final user = firebase_auth.FirebaseAuth.instance.currentUser!;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PricingPage(
          userId: user.uid,
          userEmail: user.email ?? '',
          userName: user.displayName ?? 'User',
        ),
      ),
    ).then((_) {
      // Recheck subscription after returning
      _initializeSubscription();
    });
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    // Show loading screen while checking subscription
    if (_isCheckingSubscription) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          decoration: BoxDecoration(
            gradient: gradientProvider.currentGradient,
          ),
          child: const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: Colors.white),
                SizedBox(height: 16),
                Text(
                  'Checking subscription...',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppTheme.backgroundColor,
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            decoration: BoxDecoration(
              gradient: gradientProvider.currentGradient,
            ),
            child: RefreshIndicator(
              onRefresh: () async {
                await _initializeSubscription();
                await _loadDashboardData();
              },
              child: CustomScrollView(
                slivers: [
                  // App Bar
                  SliverAppBar(
                    expandedHeight: 120,
                    floating: false,
                    pinned: true,
                    backgroundColor: Colors.transparent,
                    leading: IconButton(
                      icon: const Icon(Icons.storefront_outlined,
                          color: Colors.white),
                      onPressed: () {
                        AppRouter.pushNamed(
                            context, AppRouter.marketplaceRoute);
                      },
                    ),
                    flexibleSpace: FlexibleSpaceBar(
                      title: AppTheme.gradientText(
                        'Dashboard',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      background: Container(
                        decoration: BoxDecoration(
                          gradient: gradientProvider.currentGradient,
                        ),
                      ),
                    ),
                    actions: [
                      // Study Rooms Quick Access
                      IconButton(
                        icon: const Icon(Icons.groups_outlined,
                            color: Colors.white),
                        tooltip: 'Study Rooms',
                        onPressed: () {
                          AppRouter.pushNamed(
                              context, AppRouter.studyRoomsRoute);
                        },
                      ),
                      // Research Tools Quick Access
                      IconButton(
                        icon: const Icon(Icons.menu_book_outlined,
                            color: Colors.white),
                        tooltip: 'Research Tools',
                        onPressed: () {
                          AppRouter.pushNamed(
                              context, AppRouter.researchToolsRoute);
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.notifications_outlined,
                            color: Colors.white),
                        onPressed: () {
                          AppRouter.pushNamed(
                              context, AppRouter.notificationsRoute);
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.settings_outlined,
                            color: Colors.white),
                        onPressed: () {
                          AppRouter.pushNamed(context, AppRouter.settingsRoute);
                        },
                      ),
                    ],
                  ),

                  // Dashboard Content
                  SliverPadding(
                    padding: const EdgeInsets.all(AppTheme.spacingM),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // Trial Warning Banner (if applicable)
                        if (_showTrialBanner)
                          Container(
                            margin: const EdgeInsets.only(
                                bottom: AppTheme.spacingM),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.orange.shade700,
                                  Colors.red.shade700
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.orange.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.warning_amber_rounded,
                                    color: Colors.white, size: 32),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _trialDaysRemaining == 0
                                            ? 'Trial ends today!'
                                            : 'Trial ends in $_trialDaysRemaining day${_trialDaysRemaining > 1 ? 's' : ''}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Subscribe now to keep access',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                ElevatedButton(
                                  onPressed: _showPricingPage,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: Colors.orange.shade700,
                                  ),
                                  child: const Text('Upgrade'),
                                ),
                              ],
                            ),
                          ),

                        // Testing Mode Banner
                        if (!PaymentConfig.isPaymentsEnabled)
                          Container(
                            margin: const EdgeInsets.only(
                                bottom: AppTheme.spacingM),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.deepOrange.shade600,
                                  Colors.orange.shade500,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.orange.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.science_outlined,
                                    color: Colors.white, size: 32),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: const [
                                      Text(
                                        '🧪 TESTING MODE',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        'No payments required • Free premium access for testing',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // Header with Greeting
                        const DashboardHeader(),

                        const SizedBox(height: AppTheme.spacingL),

                        // Quick Actions
                        const QuickActionsGrid(),

                        const SizedBox(height: AppTheme.spacingL),

                        // CEAT Quick Access
                        const CEATQuickAccessCard(),

                        const SizedBox(height: AppTheme.spacingL),

                        // Smart Alerts (Interventions)
                        const InterventionsAlertCard(),

                        const SizedBox(height: AppTheme.spacingL),

                        // XP and Level Progress
                        const XPLevelCard(),

                        const SizedBox(height: AppTheme.spacingL),

                        // Progress Overview
                        const ProgressOverviewCard(),

                        const SizedBox(height: AppTheme.spacingL),

                        // Performance Charts
                        const PerformanceChartsCard(),

                        const SizedBox(height: AppTheme.spacingL),

                        // Study Streak
                        const StudyStreakCard(),

                        const SizedBox(height: AppTheme.spacingL),

                        // Upcoming Battles
                        const UpcomingBattlesCard(),

                        const SizedBox(height: AppTheme.spacingL),

                        // AI Study Plan
                        const AIStudyPlanCard(),

                        const SizedBox(height: AppTheme.spacingL),

                        // AI Recommendations
                        const AIRecommendationsCard(),

                        const SizedBox(height: AppTheme.spacingL),

                        // Upcoming Exams
                        const UpcomingExamsCard(),

                        const SizedBox(height: AppTheme.spacingL),

                        // Recent Activity
                        const RecentActivityCard(),

                        // Bottom padding for glassmorphic nav bar
                        const SizedBox(height: 100),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // Glassmorphic Bottom Navigation
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassmorphicBottomNav(
            currentRoute: AppRouter.dashboardRoute,
          ),
        ),
        // Floating Journal Button
        const FloatingJournalButton(),
      ],
    );
  }
}
