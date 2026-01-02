import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/gamification.dart';
import '../models/ai_models.dart';
import '../models/podcast/podcast.dart';
import '../models/enhanced_battle.dart'; // For BattleDifficulty enum
import '../models/exam.dart'; // For Exam model
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/study/study_screen.dart';
import '../screens/exams/exams_screen.dart';
import '../screens/retention/retention_review_screen.dart';
import '../screens/analytics/analytics_screen.dart';
import '../screens/chat/chat_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/auth/phone_auth_screen.dart';
import '../screens/auth/otp_verification_screen.dart';
import '../screens/auth/two_factor_verification_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/email_verification_screen.dart';
import '../screens/auth/age_gate_screen.dart';
import '../screens/auth/parental_consent_screen.dart';
import '../screens/auth/pending_consent_screen.dart';
import '../screens/documents/documents_screen.dart';
import '../screens/documents/document_upload_screen.dart';
import '../screens/documents/document_processing_screen.dart'; // Single document processing progress
import '../screens/documents/processing_documents_list_screen.dart'; // All processing documents list
import '../screens/adaptive_learning/course_detail_screen.dart';
import '../screens/study/flashcard_session_screen.dart';
import '../screens/exams/exam_taking_screen.dart';
import '../screens/exams/exam_results_screen.dart';
import '../screens/review/review_session_screen.dart';
import '../screens/battle/battle_lobby_screen.dart';
import '../screens/battle/battle_screen.dart';
import '../screens/battle/battle_results_screen.dart';
import '../screens/battle/battle_main_screen.dart';
import '../screens/battle/battle_discovery_screen.dart';
import '../screens/battle/create_battle_wizard_screen.dart';
import '../screens/battle/enhanced_battle_screen.dart';
import '../screens/battle/enhanced_battle_results_screen.dart';
import '../screens/battle/waiting_room_screen.dart';
import '../screens/battle/live_battle_feed_screen.dart';
import '../screens/battle/spectator_view_screen.dart';
import '../screens/battle_statistics_screen.dart'; // Battle statistics
import '../screens/battle_replay_screen.dart'; // Battle replay viewer
import '../screens/teams/team_formation_screen.dart';
import '../screens/teams/team_lobby_screen.dart';
import '../screens/battles/team_queue_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/edit_profile_screen.dart';
import '../screens/profile/user_profile_screen.dart';
import '../screens/messages/direct_message_screen.dart'; // Direct messaging
import '../screens/messages/direct_messages_list_screen.dart'; // Direct messages list
import '../screens/timetable/timetable_screen.dart';
import '../screens/achievements/achievements_screen.dart';
import '../screens/profile/badge_collection_screen.dart';
import '../screens/battle/battle_replays_list_screen.dart';
import '../screens/help/help_screen.dart';
import '../screens/help/support_screen.dart';
import '../screens/groups/groups_screen.dart';
import '../screens/groups/create_group_screen.dart';
import '../screens/groups/group_chat_screen.dart';
import '../screens/groups/group_search_screen.dart'; // 🔍 MEDIUM #13: Group Search
import '../screens/groups/message_search_screen.dart'; // 🚀 WhatsApp Parity
import '../screens/groups/starred_messages_screen.dart'; // 🚀 WhatsApp Parity
import '../screens/groups/group_invites_screen.dart';
import '../screens/groups/invite_friends_to_group_screen.dart';
import '../screens/notifications/notification_settings_screen.dart';
import '../screens/notifications/notification_list_screen.dart';
import '../screens/offline/offline_study_screen.dart';
import '../screens/social/friends_screen.dart';
import '../screens/social/activity_feed_screen.dart';
import '../screens/study_rooms/study_rooms_screen.dart';
import '../screens/voice/voice_notes_screen.dart';
import '../screens/advanced_study_tools/research_tools_screen.dart'; // 🔬 Research Tools
import '../screens/learning_paths/learning_paths_screen.dart';
import '../screens/gamification/gamification_screen.dart';
import '../screens/search/global_search_screen.dart';
import '../screens/upload/upload_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/legal/privacy_policy_screen.dart';
import '../screens/legal/terms_of_service_screen.dart';
import '../screens/study/add_subject_screen.dart';
import '../screens/marketplace/marketplace_home_screen.dart';
import '../screens/marketplace/pdf_viewer_screen.dart';
import '../screens/study/flashcard_player_screen.dart';
import '../screens/study/subjects_screen.dart';

import '../screens/exams/exam_management_screen.dart';
import '../screens/exams/proctored_exam_screen.dart';
import '../screens/achievements/achievement_detail_screen.dart';
import '../screens/achievements/achievement_sharing_history_screen.dart';
import '../screens/recommendations/recommendations_screen.dart';
import '../screens/groups/group_roles_management_screen.dart';
import '../screens/groups/group_events_calendar_screen.dart';
import '../screens/groups/group_resource_organization_screen.dart';
import '../screens/ai_tutor/ai_tutor_main_screen.dart';
import '../screens/ai_tutor/practice_session_screen.dart';
import '../screens/ai_tutor/unified_ai_chat_screen.dart';
import '../screens/ai/path_review_screen.dart';
import '../screens/ai/path_preview_screen.dart';
import '../screens/ai/learning_path_detail_screen.dart';
import '../screens/ai/learning_module_screen.dart';
import '../screens/ai/weak_spot_practice_screen.dart';
import '../screens/analytics/analytics_dashboard_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/profile/study_stats_screen.dart';
import '../screens/profile/live_chat_screen.dart';
import '../screens/settings/privacy_settings_screen.dart'; // Moved to settings folder
import '../screens/profile/help_support_screen.dart';
import '../screens/settings/about_screen.dart';
import '../screens/settings/account_settings_screen.dart';
import '../screens/settings/appearance_settings_screen.dart';
import '../screens/settings/data_export_screen.dart';
import '../screens/settings/data_management_screen.dart';
import '../screens/settings/offline_mode_screen.dart';
import '../screens/settings/study_goals_screen.dart';
import '../screens/settings/study_preferences_screen.dart';
import '../screens/settings/study_reminders_screen.dart';
import '../screens/accessibility/accessibility_settings_screen.dart';
import '../screens/multilingual/language_settings_screen.dart';
import '../screens/offline/offline_management_screen.dart';
import '../screens/social/virtual_study_rooms_screen.dart';
import '../screens/social/study_buddy_matching_screen.dart';
import '../screens/social/peer_comparison_dashboard.dart';
import '../screens/audio/audio_flashcards_screen.dart';
import '../screens/gamification/skill_trees_screen.dart';
import '../screens/gamification/skill_tree_detail_screen.dart';
import '../screens/ai/smart_study_scheduling_screen.dart';
import '../screens/ai/personalized_learning_paths_screen.dart';
import '../screens/timetable/calendar_integration_screen.dart';
import '../screens/achievements/gamification_enhancements_screen.dart';
import '../screens/analytics/advanced_reports_generation_screen.dart'
    show AdvancedReportsGenerationScreen;
import '../screens/analytics/enhanced_performance_metrics_screen.dart';
import '../screens/analytics/ai_analytics_dashboard.dart';
import '../screens/analytics/knowledge_graph_screen.dart'; // A+ Knowledge Graph Visualization
import '../screens/ai/ai_scheduler_screen.dart';
import '../screens/ai/predictive_interventions_screen.dart';
import '../screens/ai/contextual_study_suggestions_screen.dart';
import '../screens/ceat/emotion_tracking_screen.dart';
import '../screens/ceat/ceat_dashboard_screen.dart';
import '../screens/ceat/memory_graph_screen.dart';
import '../screens/ceat/motivation_profile_screen.dart';
import '../screens/insights/automated_insights_screen.dart';
import '../screens/adaptive/adaptive_difficulty_screen.dart';
import '../screens/settings/connected_devices_screen.dart';
import '../screens/settings/gesture_controls_screen.dart';
import '../screens/ai/ai_schedule_optimizer_screen.dart';
import '../screens/analytics/predictive_intervention_screen.dart';
import '../screens/features/all_features_menu_screen.dart';
import '../screens/podcast/podcast_player_screen.dart';
import '../screens/podcast/podcast_library_screen.dart';
import '../screens/podcast/enhanced_podcast_generator_screen.dart';
import '../screens/podcast/enhanced_podcast_player_screen.dart';
import '../screens/podcast/podcast_analytics_screen.dart';
import '../screens/podcast/podcast_generation_progress_screen.dart';
import '../screens/journal/journal_list_screen.dart';
import '../screens/journal/journal_editor_screen.dart';
import '../screens/practice/practice_home_screen.dart';
import '../screens/practice/practice_history_screen.dart';
import '../screens/practice/practice_stats_screen.dart';
import '../screens/marketplace/item_detail_screen.dart';
import '../screens/marketplace/my_earnings_screen.dart';
import '../screens/marketplace/publish_note_screen.dart';
import '../screens/marketplace/shopping_cart_screen.dart';
import '../screens/marketplace/publish_screen.dart';
import '../screens/marketplace/my_unlocked_notes_screen.dart';
import '../screens/marketplace/bundle_detail_screen.dart';
import '../screens/marketplace/refund_request_screen.dart';
import '../screens/marketplace/seller_dashboard_screen.dart';
import '../screens/marketplace/item_preview_screen.dart';
import '../screens/marketplace/creator_profile_screen.dart';
import '../screens/marketplace/creator_analytics_screen.dart';
import '../screens/marketplace/bundle_wizard_screen.dart';
import '../screens/marketplace/moderation_queue_screen.dart';
import '../screens/marketplace/promo_codes_screen.dart';
import '../screens/marketplace/referral_dashboard_screen.dart';
import '../screens/ai_coach/ai_coach_hub_screen.dart';
// Removed: image_analysis_screen.dart - consolidated into unified AI tutor
// Removed: problem_solving_screen.dart - consolidated into unified AI tutor
import '../screens/tournament/tournament_home_screen.dart';
import '../screens/tournament/create_tournament_screen.dart';
import '../screens/settings/sound_settings_screen.dart';
import '../screens/settings/visual_content_preferences_screen.dart';
import '../screens/admin/super_admin_dashboard.dart'; // 🔐 Super Admin
import '../screens/observer/parent_observer_dashboard_screen.dart'; // 👨‍👩‍👦 Observer Mode
import '../screens/observer/observer_invitations_screen.dart'; // 👨‍👩‍👦 Observer Invitations

// 🎮 Battle Feature Screens (NEW - Phase 2)
import '../screens/battle/matchmaking_queue_screen.dart';

// 📞 Communication Screens (NEW - Phase 1)
import '../screens/groups/voice_call_screen.dart';
import '../screens/groups/video_call_screen.dart';

// 📚 Question Management Screens (NEW - Phase 3)
import '../screens/exams/question_management_screen.dart';
import '../screens/exams/add_edit_question_screen.dart';

// ⚙️ Settings Screens (NEW - Phase 5)
import '../screens/settings/ban_appeal_screen.dart';
import '../screens/settings/cache_management_screen.dart';

// 👥 Social Screens (NEW - Phase 4)
import '../screens/friends/friend_requests_screen.dart';
import '../screens/social/friend_suggestions_screen.dart'; // 🤖 AI Friend Suggestions

import '../models/journal_entry.dart';
import '../models/marketplace/marketplace_item.dart';
import '../models/admin/super_admin.dart'; // 🔐 Super Admin Config

/// Main app router for navigation management
///
/// Enterprise-grade router with:
/// - Authentication guards for protected routes
/// - Public routes accessible without login
/// - Type-safe argument passing
class AppRouter {
  static const String initialRoute = '/';
  static const String loginRoute = '/login';
  static const String allFeaturesRoute = '/all-features';
  static const String signupRoute = '/signup';
  static const String phoneAuthRoute = '/phone-auth';
  static const String otpVerificationRoute = '/otp-verification';
  static const String twoFactorVerificationRoute = '/two-factor-verification';
  static const String forgotPasswordRoute = '/forgot-password';
  static const String emailVerificationRoute = '/email-verification';
  static const String ageGateRoute = '/age-gate';
  static const String parentalConsentRoute = '/parental-consent';
  static const String pendingConsentRoute = '/pending-consent';
  static const String onboardingRoute = '/onboarding';
  static const String dashboardRoute = '/dashboard';
  static const String studyRoute = '/study';
  static const String examsRoute = '/exams';
  static const String reviewRoute = '/review';
  static const String analyticsRoute = '/analytics';
  static const String chatRoute = '/chat';
  static const String settingsRoute = '/settings';
  static const String documentsRoute = '/documents';
  static const String documentUploadRoute = '/documents/upload';
  static const String processingDocumentsRoute =
      '/processing-documents'; // All processing documents list
  static const String processingDocumentDetailRoute =
      '/processing-documents/detail'; // Single document progress
  static const String courseDetailRoute = '/documents/course';
  static const String flashcardSessionRoute = '/study/session';
  static const String examTakingRoute = '/exams/taking';
  static const String examResultsRoute = '/exams/results';
  static const String reviewSessionRoute = '/review/session';
  static const String battleLobbyRoute = '/battle/lobby';
  static const String battleRoute = '/battle/play';
  static const String battleResultsRoute = '/battle/results';
  static const String battleMainRoute = '/battle/main';
  static const String battleDiscoveryRoute = '/battle/discovery';
  static const String createEnhancedBattleRoute = '/battle/create-enhanced';
  static const String enhancedBattleRoute = '/battle/enhanced';
  static const String enhancedBattleResultsRoute = '/battle/enhanced-results';
  static const String waitingRoomRoute = '/battle/waiting-room';

  static const String teamFormationRoute = '/teams/formation';
  static const String teamLobbyRoute = '/teams/lobby';
  static const String teamQueueRoute = '/teams/queue';
  static const String teamBattleRoute = '/teams/battle';

  // 🔐 Super Admin Route
  static const String superAdminRoute = '/admin';

  static const String profileRoute = '/profile';
  static const String editProfileRoute = '/profile/edit';
  static const String userProfileRoute =
      '/profile/user'; // View other user's profile
  static const String timetableRoute = '/timetable';
  static const String achievementsRoute = '/achievements';
  static const String badgeCollectionRoute = '/profile/badges';
  static const String battleReplaysRoute = '/battles/replays';
  static const String helpRoute = '/help';
  static const String supportRoute = '/support';

  // Additional missing routes
  static const String battlesRoute = '/battles';
  static const String createBattleRoute = '/battles/create';
  static const String leaderboardRoute = '/leaderboard';
  static const String groupsRoute = '/groups';
  static const String createGroupRoute = '/groups/create';
  static const String groupChatRoute = '/groups/chat';
  static const String groupSearchRoute =
      '/groups/search-groups'; // 🔍 MEDIUM #13: Group Search
  static const String groupResourceOrganizationRoute =
      '/groups/resources/organize';
  static const String groupMessageSearchRoute =
      '/groups/search'; // 🚀 WhatsApp Parity (message search)
  static const String groupStarredMessagesRoute =
      '/groups/starred'; // 🚀 WhatsApp Parity
  static const String groupInvitesRoute = '/groups/invites';
  static const String inviteFriendsToGroupRoute = '/groups/invite-friends';
  static const String notificationsRoute = '/notifications';
  static const String notificationsListRoute = '/notifications/list';
  static const String notificationDetailRoute = '/notifications/detail';
  static const String offlineRoute = '/offline';
  static const String researchToolsRoute =
      '/research-tools'; // 🔬 Research Tools

  // 🤖 Friend Suggestions AI (CRITICAL FEATURE)
  static const String friendSuggestionsRoute = '/social/friend-suggestions';

  // 🎮 Battle Spectator Mode (ENGAGEMENT FEATURE)
  static const String liveBattleFeedRoute = '/battle/live-feed';
  static const String spectatorViewRoute = '/battle/spectator';

  // ============================================================================
  // ROUTE GUARD CONFIGURATION
  // ============================================================================

  /// Routes that don't require authentication
  static const Set<String> publicRoutes = {
    loginRoute,
    signupRoute,
    phoneAuthRoute,
    otpVerificationRoute,
    forgotPasswordRoute,
    emailVerificationRoute,
    ageGateRoute,
    parentalConsentRoute,
    pendingConsentRoute,
    onboardingRoute,
    splashRoute,
    privacyPolicyRoute,
    termsOfServiceRoute,
  };

  /// Check if user is authenticated
  static bool get isAuthenticated => FirebaseAuth.instance.currentUser != null;

  /// Get current user ID (null if not authenticated)
  static String? get currentUserId => FirebaseAuth.instance.currentUser?.uid;

  /// Check if a route requires authentication
  static bool requiresAuth(String routeName) {
    return !publicRoutes.contains(routeName);
  }

  static const String socialRoute = '/social';
  static const String studyRoomsRoute = '/study-rooms';
  static const String voiceNotesRoute = '/voice-notes';
  static const String learningPathsRoute = '/learning-paths';
  static const String marketplaceRoute = '/marketplace';
  static const String marketplacePdfViewerRoute = '/marketplace/pdf-viewer';
  static const String gamificationRoute = '/gamification';
  static const String searchRoute = '/search';
  static const String uploadRoute = '/upload';
  static const String splashRoute = '/splash';
  static const String privacyPolicyRoute = '/privacy-policy';
  static const String termsOfServiceRoute = '/terms-of-service';
  static const String addSubjectRoute = '/study/add-subject';
  static const String flashcardPlayerRoute = '/study/flashcard-player';
  static const String subjectsRoute = '/study/subjects';
  static const String examCreationRoute = '/exams/create';
  static const String examManagementRoute = '/exams/manage';
  static const String proctoredExamRoute = '/exams/proctored';
  static const String achievementDetailRoute = '/achievements/detail';
  static const String achievementSharingHistoryRoute =
      '/achievements/sharing-history';
  static const String recommendationsRoute = '/recommendations';
  static const String groupRolesManagementRoute = '/groups/roles-management';
  static const String groupEventsCalendarRoute = '/groups/events-calendar';
  static const String aiTutorMainRoute = '/ai-tutor/main';
  static const String organizedAIChatRoute = '/ai/organized-chat';
  static const String practiceSessionRoute = '/practice-session';
  static const String pathReviewRoute = '/ai/path-review';
  static const String pathPreviewRoute = '/ai/path-preview';
  static const String pathDetailRoute = '/ai/path-detail';
  static const String learningModuleRoute = '/ai/learning-module';
  static const String weakSpotPracticeRoute = '/ai/weak-spot-practice';
  static const String analyticsDashboardRoute = '/analytics/dashboard';
  static const String knowledgeGraphRoute =
      '/analytics/knowledge-graph'; // A+ Knowledge Graph Visualization
  static const String registerRoute = '/register';
  static const String studyStatsRoute = '/profile/stats';
  static const String liveChatRoute = '/profile/live-chat';
  static const String privacySettingsRoute = '/profile/privacy';
  static const String helpSupportRoute = '/profile/help-support';
  static const String aboutRoute = '/settings/about';
  static const String accountSettingsRoute = '/settings/account';
  static const String appearanceSettingsRoute = '/settings/appearance';
  static const String dataExportRoute = '/settings/data-export';
  static const String dataManagementRoute = '/settings/data-management';
  static const String offlineModeRoute = '/settings/offline-mode';
  static const String studyGoalsRoute = '/settings/study-goals';
  static const String studyPreferencesRoute = '/settings/study-preferences';
  static const String studyRemindersRoute = '/settings/study-reminders';
  static const String accessibilitySettingsRoute = '/settings/accessibility';
  static const String languageSettingsRoute = '/settings/language';
  static const String offlineManagementRoute = '/offline-management';

  // Social Features
  static const String virtualStudyRoomsRoute = '/social/study-rooms';
  static const String studyBuddyMatchingRoute = '/social/study-buddies';

  // Audio Learning
  static const String audioFlashcardsRoute = '/audio/flashcards';

  // Enhanced Gamification
  static const String skillTreesRoute = '/gamification/skill-trees';
  static const String skillTreeDetailRoute = '/skill-tree-detail';

  // Advanced AI Features
  static const String aiTutoringRoute = '/ai/tutoring';
  static const String smartStudySchedulingRoute = '/ai/study-scheduling';
  static const String personalizedLearningPathsRoute = '/ai/learning-paths';

  // Mobile-First Features
  // (Removed bloated mobile-first features)

  // New Feature Routes (Calendar, Reports, Gamification Enhancements)
  static const String calendarIntegrationRoute =
      '/timetable/calendar-integration';
  static const String gamificationEnhancementsRoute =
      '/achievements/gamification-enhancements';

  // Priority 1 Feature Routes (Days 1-4)
  static const String advancedReportsGenerationRoute =
      '/analytics/advanced-reports';
  static const String aiSchedulerRoute = '/ai/scheduler';
  static const String predictiveInterventionsRoute = '/ai/interventions';
  static const String contextualStudySuggestionsRoute = '/ai/study-suggestions';
  static const String enhancedPerformanceMetricsRoute =
      '/analytics/performance-metrics';
  static const String peerComparisonRoute = '/social/peer-comparison';
  static const String emotionTrackingRoute = '/ceat/emotion-tracking';
  static const String ceatDashboardRoute = '/ceat/dashboard';
  static const String memoryGraphRoute = '/ceat/memory-graph';
  static const String motivationProfileRoute = '/ceat/motivation-profile';
  static const String aiScheduleOptimizerRoute = '/ai/schedule-optimizer';
  static const String automatedInsightsRoute = '/insights/automated';
  static const String predictiveInterventionDashboardRoute =
      '/analytics/predictive-intervention';
  static const String aiAnalyticsDashboardRoute = '/analytics/ai-dashboard';

  // �️ Adaptive & Settings Routes
  static const String adaptiveDifficultyRoute = '/adaptive/difficulty';
  static const String connectedDevicesRoute = '/settings/devices';
  static const String gestureControlsRoute = '/settings/gestures';

  // �🎙️ Podcast Generator Routes
  static const String podcastGeneratorRoute = '/podcast';
  static const String podcastPlayerRoute = '/podcast/player';
  static const String podcastLibraryRoute = '/podcast/library';
  static const String podcastGenerationProgressRoute = '/podcast/progress';

  // 🎙️ Enhanced Podcast Routes
  static const String enhancedPodcastGeneratorRoute =
      '/podcast/enhanced-generator';
  static const String enhancedPodcastPlayerRoute = '/podcast/enhanced-player';
  static const String podcastAnalyticsRoute = '/podcast/analytics';

  // 📓 Journal Routes
  static const String journalListRoute = '/journal';
  static const String journalEditorRoute = '/journal/editor';

  // 🏋️ Practice Routes
  static const String practiceHomeRoute = '/practice/home';
  static const String practiceHistoryRoute = '/practice/history';
  static const String practiceStatsRoute = '/practice/stats';

  // 🛒 Marketplace Additional Routes
  static const String marketplaceItemDetailRoute = '/marketplace/item';
  static const String marketplaceEarningsRoute = '/marketplace/earnings';
  static const String marketplacePublishNoteRoute = '/marketplace/publish-note';
  static const String marketplaceShoppingCartRoute = '/marketplace/cart';
  // Drawer-friendly aliases
  static const String publishRoute = '/marketplace/publish';
  static const String cartRoute = '/marketplace/cart';
  static const String unlockedNotesRoute = '/marketplace/unlocked';
  static const String marketplaceBundleDetailRoute = '/marketplace/bundle';
  static const String marketplaceRefundRequestRoute = '/marketplace/refund';
  static const String marketplaceRefundHistoryRoute =
      '/marketplace/refund-history';
  static const String sellerDashboardRoute = '/marketplace/seller-dashboard';
  static const String itemPreviewRoute = '/marketplace/item-preview';
  static const String creatorAnalyticsRoute = '/marketplace/creator-analytics';
  static const String creatorProfileRoute = '/marketplace/creator-profile';
  static const String bundleWizardRoute = '/marketplace/bundle-wizard';
  static const String moderationQueueRoute = '/marketplace/moderation-queue';
  static const String promoCodesRoute = '/marketplace/promo-codes';
  static const String referralDashboardRoute = '/marketplace/referrals';

  // 🤖 AI Coach & Tutor Routes
  static const String aiCoachHubRoute = '/ai-coach/hub';
  static const String imageAnalysisRoute = '/ai-tutor/image-analysis';
  static const String problemSolvingRoute = '/ai-tutor/problem-solving';
  static const String aiTutorChatRoute =
      '/ai-tutor-chat'; // For notification navigation

  // 🏆 Tournament Routes
  static const String tournamentHomeRoute = '/tournament/home';
  static const String createTournamentRoute = '/tournament/create';

  // ⚙️ Additional Settings Routes
  static const String soundSettingsRoute = '/settings/sound';
  static const String visualContentPreferencesRoute =
      '/settings/visual-content';

  // 👨‍👩‍👦 Observer/Parent Mode Routes
  static const String parentObserverDashboardRoute =
      '/parent-observer-dashboard';
  static const String observerInvitationsRoute = '/observer-invitations';

  // 🎮 Battle Feature Routes (NEW - Phase 2)
  static const String battleReplayRoute = '/battle/replay';
  static const String battleReplaysListRoute = '/battle/replays';
  static const String battleStatisticsRoute = '/battle/statistics';
  static const String matchmakingQueueRoute = '/battle/matchmaking-queue';

  // 📞 Communication Routes (NEW - Phase 1)
  static const String voiceCallRoute = '/groups/voice-call';
  static const String videoCallRoute = '/groups/video-call';
  static const String directMessagesRoute = '/messages/direct';
  static const String directMessageChatRoute = '/messages/dm-chat';

  // 📚 Course & Question Management Routes (NEW - Phase 3)
  static const String questionManagementRoute = '/admin/questions';
  static const String addQuestionRoute = '/admin/questions/add';
  static const String editQuestionRoute = '/admin/questions/edit';
  static const String examEditingRoute = '/admin/exams/edit';
  static const String courseManagementRoute = '/admin/courses';
  static const String createCourseRoute = '/admin/courses/create';
  static const String editCourseRoute = '/admin/courses/edit';

  // ⚙️ Additional Settings Routes (NEW - Phase 5)
  static const String banAppealRoute = '/settings/ban-appeal';
  static const String cacheManagementRoute = '/settings/cache-management';
  static const String verificationApplicationRoute = '/settings/verification';
  static const String emailDigestPreferencesRoute = '/settings/email-digest';
  static const String marketplaceNotificationPreferencesRoute =
      '/settings/marketplace-notifications';

  // 🎓 Learning Feature Routes (NEW - Phase 4)
  static const String aiTimetableGenerationRoute = '/ai/timetable-generation';
  static const String retentionReviewRoute = '/retention/review';
  static const String dailyStudyRoute = '/study/daily';
  static const String sessionReviewRoute = '/study/session-review';
  static const String studySessionDetailRoute = '/study/session-detail';
  static const String createLearningPathRoute = '/learning-paths/create';

  // 🤝 Social Feature Routes (NEW - Phase 4)
  static const String friendsRoute = '/social/friends';
  static const String friendRequestsRoute = '/social/friend-requests';
  static const String activityFeedRoute = '/social/activity-feed';

  // 📊 Analytics Routes (NEW - Phase 3)
  static const String memberAnalyticsRoute = '/groups/member-analytics';

  /// 🔐 Check if an email is a super admin
  static bool isSuperAdmin(String? email) {
    if (email == null) return false;
    return SuperAdminConfig.isAuthorized(email);
  }

  /// 🔐 Get the initial route based on user's role
  static String getInitialRouteForUser(
      String? email, bool onboardingCompleted) {
    if (isSuperAdmin(email)) {
      return superAdminRoute;
    }
    if (!onboardingCompleted) {
      return onboardingRoute;
    }
    return dashboardRoute;
  }

  /// Generate routes for the app
  ///
  /// Automatically applies authentication guards to protected routes.
  /// Public routes (login, signup, etc.) are accessible without authentication.
  static Route<dynamic> generateRoute(RouteSettings settings) {
    // Check auth guard for protected routes
    if (requiresAuth(settings.name ?? '') && !isAuthenticated) {
      // Redirect to login for protected routes when not authenticated
      return MaterialPageRoute(
        builder: (_) => const LoginScreen(),
        settings: const RouteSettings(name: loginRoute),
      );
    }

    switch (settings.name) {
      case initialRoute:
        // Initial route redirects based on auth state
        if (isAuthenticated) {
          return MaterialPageRoute(
            builder: (_) => const DashboardScreen(),
            settings: settings,
          );
        } else {
          return MaterialPageRoute(
            builder: (_) => const LoginScreen(),
            settings: const RouteSettings(name: loginRoute),
          );
        }

      case loginRoute:
        return MaterialPageRoute(
          builder: (_) => const LoginScreen(),
          settings: settings,
        );

      case signupRoute:
        return MaterialPageRoute(
          builder: (_) => const SignupScreen(),
          settings: settings,
        );

      case phoneAuthRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        final isSignUp = args?['isSignUp'] ?? false;
        return MaterialPageRoute(
          builder: (_) => PhoneAuthScreen(isSignUp: isSignUp),
          settings: settings,
        );

      case otpVerificationRoute:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (_) => OTPVerificationScreen(
            phoneNumber: args['phoneNumber'] as String,
            verificationId: args['verificationId'] as String,
            isSignUp: args['isSignUp'] as bool? ?? false,
          ),
          settings: settings,
        );

      case twoFactorVerificationRoute:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (_) => TwoFactorVerificationScreen(
            userId: args['userId'] as String,
            onVerificationSuccess:
                args['onVerificationSuccess'] as VoidCallback,
            onCancel: args['onCancel'] as VoidCallback?,
          ),
          settings: settings,
        );

      case forgotPasswordRoute:
        return MaterialPageRoute(
          builder: (_) => const ForgotPasswordScreen(),
          settings: settings,
        );

      case emailVerificationRoute:
        return MaterialPageRoute(
          builder: (_) => const EmailVerificationScreen(),
          settings: settings,
        );

      case ageGateRoute:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (_) => AgeGateScreen(
            email: args['email'] as String,
            password: args['password'] as String,
            displayName: args['displayName'] as String,
          ),
          settings: settings,
        );

      case parentalConsentRoute:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (_) => ParentalConsentScreen(
            email: args['email'] as String,
            password: args['password'] as String,
            displayName: args['displayName'] as String,
            birthdate: args['birthdate'] as DateTime,
          ),
          settings: settings,
        );

      case pendingConsentRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => PendingConsentScreen(
            userId: args?['userId'] as String?,
            parentEmail: args?['parentEmail'] as String?,
          ),
          settings: settings,
        );

      case onboardingRoute:
        return MaterialPageRoute(
          builder: (_) => const OnboardingScreen(),
          settings: settings,
        );

      // 🔐 Super Admin Dashboard Route
      case superAdminRoute:
        return MaterialPageRoute(
          builder: (_) => const SuperAdminDashboard(),
          settings: settings,
        );

      case dashboardRoute:
        return MaterialPageRoute(
          builder: (_) => const DashboardScreen(),
          settings: settings,
        );

      case marketplaceRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        final userId = args?['userId'] ?? '';
        return MaterialPageRoute(
          builder: (_) => MarketplaceHomeScreen(userId: userId),
          settings: settings,
        );

      case marketplacePdfViewerRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => MarketplacePDFViewerScreen(
            pdfUrl: args?['pdfUrl'] ?? '',
            noteTitle: args?['noteTitle'] ?? 'Note',
            noteId: args?['noteId'] ?? '',
          ),
          settings: settings,
        );

      case allFeaturesRoute:
        return MaterialPageRoute(
          builder: (_) => const AllFeaturesMenuScreen(),
          settings: settings,
        );

      case studyRoute:
        return MaterialPageRoute(
          builder: (_) => const StudyScreen(),
          settings: settings,
        );

      case examsRoute:
        return MaterialPageRoute(
          builder: (_) => const ExamsScreen(),
          settings: settings,
        );

      case reviewRoute:
        return MaterialPageRoute(
          builder: (_) => const RetentionReviewScreen(),
          settings: settings,
        );

      case analyticsRoute:
        return MaterialPageRoute(
          builder: (_) => const AnalyticsScreen(),
          settings: settings,
        );

      case chatRoute:
        return MaterialPageRoute(
          builder: (_) => const ChatScreen(),
          settings: settings,
        );

      case settingsRoute:
        return MaterialPageRoute(
          builder: (_) => const SettingsScreen(),
          settings: settings,
        );

      case documentsRoute:
        return MaterialPageRoute(
          builder: (_) => const DocumentsScreen(),
          settings: settings,
        );

      case documentUploadRoute:
        return MaterialPageRoute(
          builder: (_) => const DocumentUploadScreen(),
          settings: settings,
        );

      case processingDocumentsRoute:
        return MaterialPageRoute(
          builder: (_) => const ProcessingDocumentsListScreen(),
          settings: settings,
        );

      case processingDocumentDetailRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => DocumentProcessingScreen(
            documentId: args?['documentId'] ?? '',
            fileName: args?['fileName'] ?? 'Document',
            onComplete: args?['onComplete'],
          ),
          settings: settings,
        );

      case courseDetailRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => CourseDetailScreen(
            course: args?['course'],
          ),
          settings: settings,
        );

      case flashcardSessionRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => FlashcardSessionScreen(
            sessionId: args?['sessionId'] ?? '',
            subjectId: args?['subjectId'] ??
                args?['sessionId'] ??
                '', // Fallback to sessionId for backward compatibility
            subject: args?['subject'] ?? '',
            topic: args?['topic'] ?? '',
          ),
          settings: settings,
        );

      case examTakingRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => ExamTakingScreen(
            examId: args?['examId'] ?? '',
            examTitle: args?['examTitle'] ?? '',
          ),
          settings: settings,
        );

      case examResultsRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => ExamResultsScreen(
            examId: args?['examId'] ?? '',
            proctoringReport:
                args?['proctoringReport'] as Map<String, dynamic>?,
            showProctoringReport: args?['showProctoringReport'] ?? false,
          ),
          settings: settings,
        );

      case reviewSessionRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => ReviewSessionScreen(
            sessionId: args?['sessionId'] ?? '',
            failedQuestions: args?['failedQuestions'] ?? [],
          ),
          settings: settings,
        );

      case battleLobbyRoute:
        return MaterialPageRoute(
          builder: (_) => const BattleLobbyScreen(),
          settings: settings,
        );

      case battleMainRoute:
        return MaterialPageRoute(
          builder: (_) => const BattleMainScreen(),
          settings: settings,
        );

      case battleDiscoveryRoute:
        return MaterialPageRoute(
          builder: (_) => const BattleDiscoveryScreen(),
          settings: settings,
        );

      case createEnhancedBattleRoute:
        return MaterialPageRoute(
          builder: (_) => const CreateBattleWizardScreen(),
          settings: settings,
        );

      case enhancedBattleRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => EnhancedBattleScreen(
            battleId: args?['battleId'] ?? '',
          ),
          settings: settings,
        );

      case enhancedBattleResultsRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => EnhancedBattleResultsScreen(
            battleId: args?['battleId'] ?? '',
          ),
          settings: settings,
        );

      case waitingRoomRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => WaitingRoomScreen(
            battleId: args?['battleId'] ?? '',
          ),
          settings: settings,
        );

      // 🎮 NEW Battle Feature Routes (Phase 2)
      case matchmakingQueueRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        final user = FirebaseAuth.instance.currentUser;
        final difficultyStr = args?['difficulty'] ?? 'medium';
        final difficulty = difficultyStr == 'easy'
            ? BattleDifficulty.easy
            : difficultyStr == 'hard'
                ? BattleDifficulty.hard
                : BattleDifficulty.medium;

        return MaterialPageRoute(
          builder: (_) => MatchmakingQueueScreen(
            subject: args?['subject'] ?? 'Mathematics',
            difficulty: difficulty,
            userId: user?.uid ?? '',
          ),
          settings: settings,
        );

      case battleStatisticsRoute:
        return MaterialPageRoute(
          builder: (_) => const BattleStatisticsScreen(),
          settings: settings,
        );

      case battleReplayRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => BattleReplayScreen(
            battleId: args?['battleId'] ?? args?['replayId'] ?? '',
          ),
          settings: settings,
        );

      case battleReplaysListRoute:
        return MaterialPageRoute(
          builder: (_) => const BattleReplaysListScreen(),
          settings: settings,
        );

      // Team Battle Routes
      case teamFormationRoute:
        return MaterialPageRoute(
          builder: (_) => const TeamFormationScreen(),
          settings: settings,
        );

      case teamLobbyRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => TeamLobbyScreen(
            teamId: args?['teamId'] ?? '',
          ),
          settings: settings,
        );

      case teamQueueRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => TeamQueueScreen(
            teamId: args?['teamId'] ?? '',
            subject: args?['subject'] ?? 'Mathematics',
            difficulty: args?['difficulty'] ?? 'medium',
          ),
          settings: settings,
        );

      case battleRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => BattleScreen(
            battleId: args?['battleId'] ?? '',
            subject: args?['subject'] ?? '',
            difficulty: args?['difficulty'] ?? 'medium',
          ),
          settings: settings,
        );

      case battleResultsRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => BattleResultsScreen(
            battleId: args?['battleId'] ?? '',
            subject: args?['subject'] ?? '',
          ),
          settings: settings,
        );

      case profileRoute:
        return MaterialPageRoute(
          builder: (_) => const ProfileScreen(),
          settings: settings,
        );

      case editProfileRoute:
        return MaterialPageRoute(
          builder: (_) => const EditProfileScreen(),
          settings: settings,
        );

      case userProfileRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => UserProfileScreen(
            userId: args?['userId'] ?? '',
            userName: args?['userName'],
          ),
          settings: settings,
        );

      case timetableRoute:
        return MaterialPageRoute(
          builder: (_) => const TimetableScreen(),
          settings: settings,
        );

      case achievementsRoute:
        return MaterialPageRoute(
          builder: (_) => const AchievementsScreen(),
          settings: settings,
        );

      case badgeCollectionRoute:
        return MaterialPageRoute(
          builder: (_) => const BadgeCollectionScreen(),
          settings: settings,
        );

      case battleReplaysRoute:
        return MaterialPageRoute(
          builder: (_) => const BattleReplaysListScreen(),
          settings: settings,
        );

      case helpRoute:
        return MaterialPageRoute(
          builder: (_) => const HelpScreen(),
          settings: settings,
        );

      case supportRoute:
        return MaterialPageRoute(
          builder: (_) => const SupportScreen(),
          settings: settings,
        );

      // Additional route cases
      case battlesRoute:
        return MaterialPageRoute(
          builder: (_) => const BattleMainScreen(),
          settings: settings,
        );

      case createBattleRoute:
        return MaterialPageRoute(
          builder: (_) => const CreateBattleWizardScreen(),
          settings: settings,
        );

      case leaderboardRoute:
        return MaterialPageRoute(
          builder: (_) => const BattleMainScreen(),
          settings: settings,
        );

      case groupsRoute:
        return MaterialPageRoute(
          builder: (_) => const GroupsScreen(),
          settings: settings,
        );

      case createGroupRoute:
        return MaterialPageRoute(
          builder: (_) => const CreateGroupScreen(),
          settings: settings,
        );

      case groupChatRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => GroupChatScreen(
            group: args?['group'],
          ),
          settings: settings,
        );

      // 🔍 MEDIUM #13: Group Search
      case groupSearchRoute:
        return MaterialPageRoute(
          builder: (_) => const GroupSearchScreen(),
          settings: settings,
        );

      case groupResourceOrganizationRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => GroupResourceOrganizationScreen(
            groupId: args?['groupId'] ?? '',
          ),
          settings: settings,
        );

      // 🚀 WhatsApp Parity: Message Search
      case groupMessageSearchRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => MessageSearchScreen(
            groupId: args?['groupId'] ?? '',
            groupName: args?['groupName'] ?? 'Group',
            onMessageSelected: args?['onMessageSelected'],
          ),
          settings: settings,
        );

      // 🚀 WhatsApp Parity: Starred Messages
      case groupStarredMessagesRoute:
        return MaterialPageRoute(
          builder: (_) => const StarredMessagesScreen(),
          settings: settings,
        );

      // � Group Invites
      case groupInvitesRoute:
        return MaterialPageRoute(
          builder: (_) => const GroupInvitesScreen(),
          settings: settings,
        );

      case inviteFriendsToGroupRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => InviteFriendsToGroupScreen(
            groupId: args?['groupId'] ?? '',
            groupName: args?['groupName'] ?? 'Group',
          ),
          settings: settings,
        );

      // �📞 NEW Communication Routes (Phase 1)
      case voiceCallRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => VoiceCallScreen(
            recipientId: args?['recipientId'] ?? '',
            recipientName: args?['recipientName'] ?? 'Unknown',
            recipientAvatar: args?['recipientAvatar'],
            isGroupCall: args?['isGroupCall'] ?? false,
            participants: args?['participants'] as List<CallParticipant>?,
            isIncoming: args?['isIncoming'] ?? false,
          ),
          settings: settings,
        );

      case videoCallRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => VideoCallScreen(
            recipientId: args?['recipientId'] ?? '',
            recipientName: args?['recipientName'] ?? 'Unknown',
            recipientAvatar: args?['recipientAvatar'],
            isGroupCall: args?['isGroupCall'] ?? false,
            participants: args?['participants'] as List<VideoCallParticipant>?,
            isIncoming: args?['isIncoming'] ?? false,
          ),
          settings: settings,
        );

      case directMessagesRoute:
        return MaterialPageRoute(
          builder: (_) => const DirectMessagesListScreen(),
          settings: settings,
        );

      case directMessageChatRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => DirectMessageScreen(
            otherUserId: args?['userId'] ?? '',
            otherUserName: args?['userName'] ?? 'Unknown User',
            otherUserPhoto: args?['userPhoto'],
          ),
          settings: settings,
        );

      case notificationsRoute:
        return MaterialPageRoute(
          builder: (_) => const NotificationSettingsScreen(),
          settings: settings,
        );

      case notificationsListRoute:
        return MaterialPageRoute(
          builder: (_) => const NotificationListScreen(),
          settings: settings,
        );

      case notificationDetailRoute:
        // For now, detail route opens the list screen
        // Future: can add detail view with specific notification highlighted
        return MaterialPageRoute(
          builder: (_) => const NotificationListScreen(),
          settings: settings,
        );

      case offlineRoute:
        return MaterialPageRoute(
          builder: (_) => const OfflineStudyScreen(),
          settings: settings,
        );

      case researchToolsRoute:
        return MaterialPageRoute(
          builder: (_) => const ResearchToolsScreen(),
          settings: settings,
        );

      case socialRoute:
        return MaterialPageRoute(
          builder: (_) => const FriendsScreen(),
          settings: settings,
        );

      case activityFeedRoute:
        return MaterialPageRoute(
          builder: (_) => const ActivityFeedScreen(),
          settings: settings,
        );

      case studyRoomsRoute:
        return MaterialPageRoute(
          builder: (_) => const StudyRoomsScreen(),
          settings: settings,
        );

      case voiceNotesRoute:
        return MaterialPageRoute(
          builder: (_) => const VoiceNotesScreen(),
          settings: settings,
        );

      case learningPathsRoute:
        return MaterialPageRoute(
          builder: (_) => const LearningPathsScreen(),
          settings: settings,
        );

      case gamificationRoute:
        return MaterialPageRoute(
          builder: (_) => const GamificationScreen(),
          settings: settings,
        );

      case searchRoute:
        return MaterialPageRoute(
          builder: (_) => const GlobalSearchScreen(),
          settings: settings,
        );

      case uploadRoute:
        return MaterialPageRoute(
          builder: (_) => const UploadScreen(),
          settings: settings,
        );

      case splashRoute:
        return MaterialPageRoute(
          builder: (_) => const SplashScreen(),
          settings: settings,
        );

      case privacyPolicyRoute:
        return MaterialPageRoute(
          builder: (_) => const PrivacyPolicyScreen(),
          settings: settings,
        );

      case termsOfServiceRoute:
        return MaterialPageRoute(
          builder: (_) => const TermsOfServiceScreen(),
          settings: settings,
        );

      case addSubjectRoute:
        return MaterialPageRoute(
          builder: (_) => const AddSubjectScreen(),
          settings: settings,
        );

      case flashcardPlayerRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => FlashcardPlayerScreen(
            subject: args?['subject'],
            flashcards: args?['flashcards'] ?? [],
          ),
          settings: settings,
        );

      case subjectsRoute:
        return MaterialPageRoute(
          builder: (_) => const SubjectsScreen(),
          settings: settings,
        );

      case examManagementRoute:
        return MaterialPageRoute(
          builder: (_) => const ExamManagementScreen(),
          settings: settings,
        );

      case proctoredExamRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => ProctoredExamScreen(
            exam: args?['exam'],
          ),
          settings: settings,
        );

      case achievementDetailRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => AchievementDetailScreen(
            achievement: args?['achievement'],
          ),
          settings: settings,
        );

      case achievementSharingHistoryRoute:
        return MaterialPageRoute(
          builder: (_) => const AchievementSharingHistoryScreen(),
          settings: settings,
        );

      case recommendationsRoute:
        return MaterialPageRoute(
          builder: (_) => const RecommendationsScreen(),
          settings: settings,
        );

      case groupRolesManagementRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        if (args == null ||
            !args.containsKey('groupId') ||
            !args.containsKey('groupName')) {
          return MaterialPageRoute(
            builder: (_) => const Scaffold(
              body: Center(
                child: Text('Missing required arguments'),
              ),
            ),
          );
        }
        return MaterialPageRoute(
          builder: (_) => GroupRolesManagementScreen(
            groupId: args['groupId'] as String,
            groupName: args['groupName'] as String,
          ),
          settings: settings,
        );

      case groupEventsCalendarRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        if (args == null || !args.containsKey('group')) {
          return MaterialPageRoute(
            builder: (_) => const Scaffold(
              body: Center(
                child: Text('Missing required arguments'),
              ),
            ),
          );
        }
        return MaterialPageRoute(
          builder: (_) => GroupEventsCalendarScreen(
            group: args['group'],
          ),
          settings: settings,
        );

      case aiTutorMainRoute:
        return MaterialPageRoute(
          builder: (_) => const AITutorMainScreen(),
          settings: settings,
        );

      case aiTutorChatRoute:
        // Handle notification navigation with conversationId
        final args = settings.arguments as Map<String, dynamic>? ?? {};
        final conversationId = args['conversationId'] as String?;
        return MaterialPageRoute(
          builder: (_) => UnifiedAIChatScreen(
            initialConversationId: conversationId,
          ),
          settings: settings,
        );

      case organizedAIChatRoute:
        // Redirect to main AI tutor (no duplicate screens)
        return MaterialPageRoute(
          builder: (_) => const AITutorMainScreen(),
          settings: settings,
        );

      case practiceSessionRoute:
        final args = settings.arguments as Map<String, dynamic>? ?? {};
        return MaterialPageRoute(
          builder: (_) => PracticeSessionScreen(arguments: args),
          settings: settings,
        );

      case pathReviewRoute:
        final args = settings.arguments;
        if (args is LearningPath) {
          return MaterialPageRoute(
            builder: (_) => PathReviewScreen(path: args),
            settings: settings,
          );
        }
        // Fallback if wrong argument type
        return MaterialPageRoute(
          builder: (_) => const AITutorMainScreen(),
          settings: settings,
        );

      case pathPreviewRoute:
        final args = settings.arguments;
        if (args is LearningPath) {
          return MaterialPageRoute(
            builder: (_) => PathPreviewScreen(path: args),
            settings: settings,
          );
        }
        // Fallback if wrong argument type
        return MaterialPageRoute(
          builder: (_) => const AITutorMainScreen(),
          settings: settings,
        );

      case pathDetailRoute:
        final args = settings.arguments;
        if (args is LearningPath) {
          return MaterialPageRoute(
            builder: (_) => LearningPathDetailScreen(path: args),
            settings: settings,
          );
        }
        // Fallback if wrong argument type
        return MaterialPageRoute(
          builder: (_) => const AITutorMainScreen(),
          settings: settings,
        );

      case learningModuleRoute:
        final args = settings.arguments;
        if (args is Map<String, dynamic>) {
          final path = args['path'] as LearningPath?;
          final module = args['module'] as LearningModule?;
          final moduleIndex = args['moduleIndex'] as int?;

          if (path != null && module != null && moduleIndex != null) {
            return MaterialPageRoute(
              builder: (_) => LearningModuleScreen(
                path: path,
                module: module,
                moduleIndex: moduleIndex,
              ),
              settings: settings,
            );
          }
        }
        // Fallback if wrong argument type
        return MaterialPageRoute(
          builder: (_) => const AITutorMainScreen(),
          settings: settings,
        );

      case weakSpotPracticeRoute:
        final args = settings.arguments as Map<String, dynamic>? ?? {};
        return MaterialPageRoute(
          builder: (_) => WeakSpotPracticeScreen(
            subject: args['subject'] ?? 'Unknown',
            topic: args['topic'] ?? 'Unknown',
            initialMastery: args['initialMastery'] ?? 0.0,
          ),
          settings: settings,
        );

      case analyticsDashboardRoute:
        return MaterialPageRoute(
          builder: (_) => const AnalyticsDashboardScreen(),
          settings: settings,
        );

      case knowledgeGraphRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => KnowledgeGraphScreen(
            subjectId: args?['subjectId'] as String?,
            topicId: args?['topicId'] as String?,
          ),
          settings: settings,
        );

      case calendarIntegrationRoute:
        return MaterialPageRoute(
          builder: (_) => const CalendarIntegrationScreen(),
          settings: settings,
        );

      case gamificationEnhancementsRoute:
        return MaterialPageRoute(
          builder: (_) => const GamificationEnhancementsScreen(),
          settings: settings,
        );

      case registerRoute:
        return MaterialPageRoute(
          builder: (_) => const RegisterScreen(),
          settings: settings,
        );

      case studyStatsRoute:
        return MaterialPageRoute(
          builder: (_) => const StudyStatsScreen(),
          settings: settings,
        );

      case liveChatRoute:
        return MaterialPageRoute(
          builder: (_) => const LiveChatScreen(),
          settings: settings,
        );

      case privacySettingsRoute:
        return MaterialPageRoute(
          builder: (_) => const PrivacySettingsScreen(),
          settings: settings,
        );

      case helpSupportRoute:
        return MaterialPageRoute(
          builder: (_) => const HelpSupportScreen(),
          settings: settings,
        );

      case aboutRoute:
        return MaterialPageRoute(
          builder: (_) => const AboutScreen(),
          settings: settings,
        );

      case accountSettingsRoute:
        return MaterialPageRoute(
          builder: (_) => const AccountSettingsScreen(),
          settings: settings,
        );

      case appearanceSettingsRoute:
        return MaterialPageRoute(
          builder: (_) => const AppearanceSettingsScreen(),
          settings: settings,
        );

      case dataExportRoute:
        return MaterialPageRoute(
          builder: (_) => const DataExportScreen(),
          settings: settings,
        );

      case dataManagementRoute:
        return MaterialPageRoute(
          builder: (_) => const DataManagementScreen(),
          settings: settings,
        );

      case offlineModeRoute:
        return MaterialPageRoute(
          builder: (_) => const OfflineModeScreen(),
          settings: settings,
        );

      case studyGoalsRoute:
        return MaterialPageRoute(
          builder: (_) => const StudyGoalsScreen(),
          settings: settings,
        );

      case studyPreferencesRoute:
        return MaterialPageRoute(
          builder: (_) => const StudyPreferencesScreen(),
          settings: settings,
        );

      case studyRemindersRoute:
        return MaterialPageRoute(
          builder: (_) => const StudyRemindersScreen(),
          settings: settings,
        );

      case accessibilitySettingsRoute:
        return MaterialPageRoute(
          builder: (_) => const AccessibilitySettingsScreen(),
          settings: settings,
        );

      case languageSettingsRoute:
        return MaterialPageRoute(
          builder: (_) => const LanguageSettingsScreen(),
          settings: settings,
        );

      case offlineManagementRoute:
        return MaterialPageRoute(
          builder: (_) => const OfflineManagementScreen(),
          settings: settings,
        );

      // Social Features
      case virtualStudyRoomsRoute:
        return MaterialPageRoute(
          builder: (_) => const VirtualStudyRoomsScreen(),
          settings: settings,
        );

      case studyBuddyMatchingRoute:
        return MaterialPageRoute(
          builder: (_) => const StudyBuddyMatchingScreen(),
          settings: settings,
        );

      // Audio Learning
      case audioFlashcardsRoute:
        return MaterialPageRoute(
          builder: (_) => const AudioFlashcardsScreen(),
          settings: settings,
        );

      // Enhanced Gamification
      case skillTreesRoute:
        return MaterialPageRoute(
          builder: (_) => const SkillTreesScreen(),
          settings: settings,
        );

      case skillTreeDetailRoute:
        final skillTreeArg = settings.arguments;
        return MaterialPageRoute(
          builder: (_) =>
              SkillTreeDetailScreen(skillTree: skillTreeArg as SkillTree),
          settings: settings,
        );

      // Advanced AI Features - Redirect to main AI tutor
      case aiTutoringRoute:
        return MaterialPageRoute(
          builder: (_) => const AITutorMainScreen(),
          settings: settings,
        );

      case smartStudySchedulingRoute:
        return MaterialPageRoute(
          builder: (_) => const SmartStudySchedulingScreen(),
          settings: settings,
        );

      case personalizedLearningPathsRoute:
        return MaterialPageRoute(
          builder: (_) => const PersonalizedLearningPathsScreen(),
          settings: settings,
        );

      // Mobile-First Features (Removed bloated features)

      // Priority 1 Feature Routes (Days 1-4)
      case advancedReportsGenerationRoute:
        return MaterialPageRoute(
          builder: (_) => const AdvancedReportsGenerationScreen(),
          settings: settings,
        );

      case aiSchedulerRoute:
        return MaterialPageRoute(
          builder: (_) => const AISchedulerScreen(),
          settings: settings,
        );

      case predictiveInterventionsRoute:
        return MaterialPageRoute(
          builder: (_) => const PredictiveInterventionsScreen(),
          settings: settings,
        );

      case contextualStudySuggestionsRoute:
        return MaterialPageRoute(
          builder: (_) => const ContextualStudySuggestionsScreen(),
          settings: settings,
        );

      case enhancedPerformanceMetricsRoute:
        return MaterialPageRoute(
          builder: (_) => const EnhancedPerformanceMetricsScreen(),
          settings: settings,
        );

      case peerComparisonRoute:
        return MaterialPageRoute(
          builder: (_) => const PeerComparisonDashboard(),
          settings: settings,
        );

      case emotionTrackingRoute:
        return MaterialPageRoute(
          builder: (_) => const EmotionTrackingScreen(),
          settings: settings,
        );

      case ceatDashboardRoute:
        return MaterialPageRoute(
          builder: (_) => const CEATDashboardScreen(),
          settings: settings,
        );

      case memoryGraphRoute:
        return MaterialPageRoute(
          builder: (_) => const MemoryGraphScreen(),
          settings: settings,
        );

      case motivationProfileRoute:
        return MaterialPageRoute(
          builder: (_) => const MotivationProfileScreen(),
          settings: settings,
        );

      case automatedInsightsRoute:
        return MaterialPageRoute(
          builder: (_) => const AutomatedInsightsScreen(),
          settings: settings,
        );

      case aiScheduleOptimizerRoute:
        return MaterialPageRoute(
          builder: (_) => const AIScheduleOptimizerScreen(),
          settings: settings,
        );

      case predictiveInterventionDashboardRoute:
        return MaterialPageRoute(
          builder: (_) => const PredictiveInterventionScreen(),
          settings: settings,
        );

      case aiAnalyticsDashboardRoute:
        return MaterialPageRoute(
          builder: (_) => const AIAnalyticsDashboard(),
          settings: settings,
        );

      // �️ Adaptive & Settings Routes
      case adaptiveDifficultyRoute:
        return MaterialPageRoute(
          builder: (_) => const AdaptiveDifficultyScreen(),
          settings: settings,
        );

      case connectedDevicesRoute:
        return MaterialPageRoute(
          builder: (_) => const ConnectedDevicesScreen(),
          settings: settings,
        );

      case gestureControlsRoute:
        return MaterialPageRoute(
          builder: (_) => const GestureControlsScreen(),
          settings: settings,
        );

      // �🎙️ Podcast Generator Routes
      case podcastGeneratorRoute:
        return MaterialPageRoute(
          builder: (_) => const EnhancedPodcastGeneratorScreen(),
          settings: settings,
        );

      case podcastPlayerRoute:
        final podcastId = settings.arguments as String;
        return MaterialPageRoute(
          builder: (_) => PodcastPlayerScreen(podcastId: podcastId),
          settings: settings,
        );

      case podcastLibraryRoute:
        return MaterialPageRoute(
          builder: (_) => const PodcastLibraryScreen(),
          settings: settings,
        );

      case podcastGenerationProgressRoute:
        // Handle both Map and String arguments for backwards compatibility
        final String podcastId;
        if (settings.arguments is Map<String, dynamic>) {
          final args = settings.arguments as Map<String, dynamic>;
          podcastId = args['podcastId'] as String;
        } else if (settings.arguments is String) {
          podcastId = settings.arguments as String;
        } else {
          throw ArgumentError(
              'Invalid arguments for podcastGenerationProgressRoute');
        }
        return MaterialPageRoute(
          builder: (_) => PodcastGenerationProgressScreen(podcastId: podcastId),
          settings: settings,
        );

      // 🎙️ Enhanced Podcast Routes
      case enhancedPodcastGeneratorRoute:
        return MaterialPageRoute(
          builder: (_) => const EnhancedPodcastGeneratorScreen(),
          settings: settings,
        );

      case enhancedPodcastPlayerRoute:
        final podcast = settings.arguments as Podcast;
        return MaterialPageRoute(
          builder: (_) => EnhancedPodcastPlayerScreen(podcast: podcast),
          settings: settings,
        );

      // 🎙️ Podcast Analytics
      case podcastAnalyticsRoute:
        return MaterialPageRoute(
          builder: (_) => const PodcastAnalyticsScreen(),
          settings: settings,
        );

      // 📓 Journal Routes
      case journalListRoute:
        return MaterialPageRoute(
          builder: (_) => const JournalListScreen(),
          settings: settings,
        );

      case journalEditorRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        final entry = args?['entry'] as JournalEntry?;
        return MaterialPageRoute(
          builder: (_) => JournalEditorScreen(entry: entry),
          settings: settings,
        );

      // 🏋️ Practice Routes
      case practiceHomeRoute:
        return MaterialPageRoute(
          builder: (_) => const PracticeHomeScreen(),
          settings: settings,
        );

      case practiceHistoryRoute:
        return MaterialPageRoute(
          builder: (_) => const PracticeHistoryScreen(),
          settings: settings,
        );

      case practiceStatsRoute:
        return MaterialPageRoute(
          builder: (_) => const PracticeStatsScreen(),
          settings: settings,
        );

      // 🛒 Marketplace Additional Routes
      case marketplaceItemDetailRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        final item = args?['item'] as MarketplaceItem?;
        final userId = args?['userId'] as String? ?? '';
        if (item != null) {
          return MaterialPageRoute(
            builder: (_) => ItemDetailScreen(
              item: item,
              userId: userId,
            ),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => const NotFoundScreen(),
          settings: settings,
        );

      case marketplaceEarningsRoute:
        return MaterialPageRoute(
          builder: (_) => const MyEarningsScreen(),
          settings: settings,
        );

      case marketplacePublishNoteRoute:
        return MaterialPageRoute(
          builder: (_) => const PublishNoteScreen(),
          settings: settings,
        );

      case marketplaceShoppingCartRoute:
      case cartRoute:
        return MaterialPageRoute(
          builder: (_) => const ShoppingCartScreen(),
          settings: settings,
        );

      case publishRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        final userId = args?['userId'] as String? ?? '';
        return MaterialPageRoute(
          builder: (_) => PublishScreen(userId: userId),
          settings: settings,
        );

      case unlockedNotesRoute:
        return MaterialPageRoute(
          builder: (_) => const MyUnlockedNotesScreen(),
          settings: settings,
        );

      case marketplaceBundleDetailRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        final bundleId = args?['bundleId'] as String? ?? '';
        return MaterialPageRoute(
          builder: (_) => BundleDetailScreen(bundleId: bundleId),
          settings: settings,
        );

      case marketplaceRefundRequestRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => RefundRequestScreen(
            itemId: args?['itemId'] as String? ?? '',
            itemTitle: args?['itemTitle'] as String? ?? '',
            amountPaid: args?['amountPaid'] as int? ?? 0,
            itemType: args?['itemType'] as String? ?? 'item',
          ),
          settings: settings,
        );

      case marketplaceRefundHistoryRoute:
        return MaterialPageRoute(
          builder: (_) => const RefundHistoryScreen(),
          settings: settings,
        );

      case sellerDashboardRoute:
        return MaterialPageRoute(
          builder: (_) => const SellerDashboardScreen(),
          settings: settings,
        );

      case creatorAnalyticsRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => CreatorAnalyticsScreen(
            creatorId: args?['creatorId'] as String? ?? '',
          ),
          settings: settings,
        );

      case creatorProfileRoute:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (_) => CreatorProfileScreen(
            creatorId: args['creatorId'] as String,
            currentUserId: args['currentUserId'] as String?,
          ),
          settings: settings,
        );

      case bundleWizardRoute:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (_) => BundleWizardScreen(
            creatorId: args['creatorId'] as String,
          ),
          settings: settings,
        );

      case moderationQueueRoute:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (_) => ModerationQueueScreen(
            moderatorId: args['moderatorId'] as String,
          ),
          settings: settings,
        );

      case promoCodesRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => PromoCodesScreen(
            creatorId: args?['creatorId'] as String?,
          ),
          settings: settings,
        );

      case referralDashboardRoute:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (_) => ReferralDashboardScreen(
            userId: args['userId'] as String,
          ),
          settings: settings,
        );

      case itemPreviewRoute:
        final item = settings.arguments as MarketplaceItem;
        return MaterialPageRoute(
          builder: (_) => ItemPreviewScreen(item: item),
          settings: settings,
        );

      // 🤖 AI Coach & Tutor Routes
      case aiCoachHubRoute:
        return MaterialPageRoute(
          builder: (_) => const AICoachHubScreen(),
          settings: settings,
        );

      case imageAnalysisRoute:
        // Redirects to unified AI tutor (image upload available in chat)
        return MaterialPageRoute(
          builder: (_) => const AITutorMainScreen(),
          settings: settings,
        );

      case problemSolvingRoute:
        // Redirects to unified AI tutor (Solve mode tab)
        return MaterialPageRoute(
          builder: (_) => const AITutorMainScreen(),
          settings: settings,
        );

      // 🏆 Tournament Routes
      case tournamentHomeRoute:
        return MaterialPageRoute(
          builder: (_) => const TournamentHomeScreen(),
          settings: settings,
        );

      case createTournamentRoute:
        return MaterialPageRoute(
          builder: (_) => const CreateTournamentScreen(),
          settings: settings,
        );

      // ⚙️ Additional Settings Routes
      case soundSettingsRoute:
        return MaterialPageRoute(
          builder: (_) => const SoundSettingsScreen(),
          settings: settings,
        );

      case visualContentPreferencesRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        final userId = args?['userId'] as String? ?? '';
        return MaterialPageRoute(
          builder: (_) => VisualContentPreferencesScreen(userId: userId),
          settings: settings,
        );

      // 👨‍👩‍👦 Observer/Parent Mode Routes
      case parentObserverDashboardRoute:
        return MaterialPageRoute(
          builder: (_) => const ParentObserverDashboardScreen(),
          settings: settings,
        );

      case observerInvitationsRoute:
        return MaterialPageRoute(
          builder: (_) => const ObserverInvitationsScreen(),
          settings: settings,
        );

      // 📚 NEW Question & Course Management Routes (Phase 3)
      case questionManagementRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        final exam = args?['exam'] as Exam?;
        if (exam == null) {
          return MaterialPageRoute(
            builder: (_) => const Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.question_answer, size: 64),
                    SizedBox(height: 16),
                    Text('Question Management'),
                    SizedBox(height: 8),
                    Text('Please select an exam to manage questions'),
                  ],
                ),
              ),
            ),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => QuestionManagementScreen(exam: exam),
          settings: settings,
        );

      case addQuestionRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        final exam = args?['exam'] as Exam?;
        if (exam == null) {
          return MaterialPageRoute(
            builder: (_) => const Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_circle, size: 64),
                    SizedBox(height: 16),
                    Text('Add Question'),
                    SizedBox(height: 8),
                    Text('Please select an exam to add questions'),
                  ],
                ),
              ),
            ),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => AddEditQuestionScreen(exam: exam),
          settings: settings,
        );

      case editQuestionRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        final exam = args?['exam'] as Exam?;
        if (exam == null) {
          return MaterialPageRoute(
            builder: (_) => const Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.edit, size: 64),
                    SizedBox(height: 16),
                    Text('Edit Question'),
                    SizedBox(height: 8),
                    Text('Please select an exam to edit questions'),
                  ],
                ),
              ),
            ),
            settings: settings,
          );
        }
        return MaterialPageRoute(
          builder: (_) => AddEditQuestionScreen(exam: exam),
          settings: settings,
        );

      case examEditingRoute:
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.edit_note, size: 64),
                  SizedBox(height: 16),
                  Text('Exam Editing Screen'),
                  SizedBox(height: 8),
                  Text('Coming soon - Phase 3 implementation'),
                ],
              ),
            ),
          ),
          settings: settings,
        );

      case courseManagementRoute:
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.school, size: 64),
                  SizedBox(height: 16),
                  Text('Course Management'),
                  SizedBox(height: 8),
                  Text('Coming soon - Phase 3 implementation'),
                ],
              ),
            ),
          ),
          settings: settings,
        );

      case createCourseRoute:
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_circle, size: 64),
                  SizedBox(height: 16),
                  Text('Create Course'),
                  SizedBox(height: 8),
                  Text('Coming soon - Phase 3 implementation'),
                ],
              ),
            ),
          ),
          settings: settings,
        );

      case editCourseRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Edit Course')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.edit, size: 64),
                  const SizedBox(height: 16),
                  const Text('Edit Course'),
                  const SizedBox(height: 8),
                  const Text('Coming soon - Phase 3 implementation'),
                  const SizedBox(height: 16),
                  Text('Course ID: ${args?['courseId'] ?? 'N/A'}'),
                ],
              ),
            ),
          ),
          settings: settings,
        );

      // ⚙️ NEW Additional Settings Routes (Phase 5)
      case banAppealRoute:
        return MaterialPageRoute(
          builder: (_) => const BanAppealScreen(),
          settings: settings,
        );

      case cacheManagementRoute:
        return MaterialPageRoute(
          builder: (_) => const CacheManagementScreen(),
          settings: settings,
        );

      case verificationApplicationRoute:
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.verified, size: 64),
                  SizedBox(height: 16),
                  Text('Verification Application'),
                  SizedBox(height: 8),
                  Text('Coming soon - Phase 5 implementation'),
                ],
              ),
            ),
          ),
          settings: settings,
        );

      case emailDigestPreferencesRoute:
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.email, size: 64),
                  SizedBox(height: 16),
                  Text('Email Digest Preferences'),
                  SizedBox(height: 8),
                  Text('Coming soon - Phase 5 implementation'),
                ],
              ),
            ),
          ),
          settings: settings,
        );

      case marketplaceNotificationPreferencesRoute:
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_active, size: 64),
                  SizedBox(height: 16),
                  Text('Marketplace Notifications'),
                  SizedBox(height: 8),
                  Text('Coming soon - Phase 5 implementation'),
                ],
              ),
            ),
          ),
          settings: settings,
        );

      // 🎓 NEW Learning Feature Routes (Phase 4)
      case aiTimetableGenerationRoute:
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.auto_awesome, size: 64),
                  SizedBox(height: 16),
                  Text('AI Timetable Generation'),
                  SizedBox(height: 8),
                  Text('Coming soon - Phase 4 implementation'),
                ],
              ),
            ),
          ),
          settings: settings,
        );

      case retentionReviewRoute:
        return MaterialPageRoute(
          builder: (_) => const RetentionReviewScreen(),
          settings: settings,
        );

      case dailyStudyRoute:
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.today, size: 64),
                  SizedBox(height: 16),
                  Text('Daily Study'),
                  SizedBox(height: 8),
                  Text('Coming soon - Phase 4 implementation'),
                ],
              ),
            ),
          ),
          settings: settings,
        );

      case sessionReviewRoute:
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.rate_review, size: 64),
                  SizedBox(height: 16),
                  Text('Session Review'),
                  SizedBox(height: 8),
                  Text('Coming soon - Phase 4 implementation'),
                ],
              ),
            ),
          ),
          settings: settings,
        );

      case studySessionDetailRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Session Detail')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.article, size: 64),
                  const SizedBox(height: 16),
                  const Text('Study Session Detail'),
                  const SizedBox(height: 8),
                  const Text('Coming soon - Phase 4 implementation'),
                  const SizedBox(height: 16),
                  Text('Session ID: ${args?['sessionId'] ?? 'N/A'}'),
                ],
              ),
            ),
          ),
          settings: settings,
        );

      case createLearningPathRoute:
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.route, size: 64),
                  SizedBox(height: 16),
                  Text('Create Learning Path'),
                  SizedBox(height: 8),
                  Text('Coming soon - Phase 4 implementation'),
                ],
              ),
            ),
          ),
          settings: settings,
        );

      // 🤝 NEW Social Feature Routes (Phase 4)
      case friendsRoute:
        return MaterialPageRoute(
          builder: (_) => const FriendsScreen(),
          settings: settings,
        );

      case friendRequestsRoute:
        return MaterialPageRoute(
          builder: (_) => const FriendRequestsScreen(),
          settings: settings,
        );

      // 🤖 Friend Suggestions AI Route
      case friendSuggestionsRoute:
        return MaterialPageRoute(
          builder: (_) => const FriendSuggestionsScreen(),
          settings: settings,
        );

      // 🎮 Battle Spectator Mode Routes
      case liveBattleFeedRoute:
        return MaterialPageRoute(
          builder: (_) => const LiveBattleFeedScreen(),
          settings: settings,
        );

      case spectatorViewRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        final battleId = args?['battleId'] as String?;
        if (battleId == null) {
          return MaterialPageRoute(
            builder: (_) => const Scaffold(
              body: Center(child: Text('Battle ID required')),
            ),
          );
        }
        return MaterialPageRoute(
          builder: (_) => SpectatorViewScreen(battleId: battleId),
          settings: settings,
        );

      // 📊 NEW Analytics Routes (Phase 3)
      case memberAnalyticsRoute:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Member Analytics')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.analytics, size: 64),
                  const SizedBox(height: 16),
                  const Text('Member Analytics'),
                  const SizedBox(height: 8),
                  const Text('Coming soon - Phase 3 implementation'),
                  const SizedBox(height: 16),
                  Text('Group: ${args?['groupId'] ?? 'N/A'}'),
                  Text('Member: ${args?['memberId'] ?? 'N/A'}'),
                ],
              ),
            ),
          ),
          settings: settings,
        );

      default:
        return MaterialPageRoute(
          builder: (_) => const NotFoundScreen(),
          settings: settings,
        );
    }
  }

  /// Navigate to a route with optional arguments
  static Future<T?> pushNamed<T extends Object?>(
    BuildContext context,
    String routeName, {
    Object? arguments,
  }) {
    return Navigator.of(context).pushNamed<T>(
      routeName,
      arguments: arguments,
    );
  }

  /// Navigate to a route and replace current route
  static Future<T?> pushReplacementNamed<T extends Object?, TO extends Object?>(
    BuildContext context,
    String routeName, {
    Object? arguments,
    TO? result,
  }) {
    return Navigator.of(context).pushReplacementNamed<T, TO>(
      routeName,
      arguments: arguments,
      result: result,
    );
  }

  /// Navigate to a route and clear all previous routes
  static Future<T?> pushNamedAndRemoveUntil<T extends Object?>(
    BuildContext context,
    String routeName, {
    Object? arguments,
    bool Function(Route<dynamic>)? predicate,
  }) {
    return Navigator.of(context).pushNamedAndRemoveUntil<T>(
      routeName,
      predicate ?? (route) => false,
      arguments: arguments,
    );
  }

  /// Pop current route
  static void pop<T extends Object?>(BuildContext context, [T? result]) {
    Navigator.of(context).pop<T>(result);
  }

  /// Pop until a specific route
  static void popUntil(BuildContext context, String routeName) {
    Navigator.of(context).popUntil(ModalRoute.withName(routeName));
  }
}

/// 404 Not Found Screen
class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Page Not Found'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red,
            ),
            const SizedBox(height: 16),
            const Text(
              'Page Not Found',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'The page you are looking for does not exist.',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => AppRouter.pushNamedAndRemoveUntil(
                context,
                AppRouter.dashboardRoute,
              ),
              child: const Text('Go to Dashboard'),
            ),
          ],
        ),
      ),
    );
  }
}
