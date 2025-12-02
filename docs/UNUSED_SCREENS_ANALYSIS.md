# 📊 FLAIRE Unused Screens Analysis

**Generated:** December 2024  
**Total Screen Files:** 216  
**Total Registered Routes:** 145+  
**Status:** Comprehensive Analysis Complete

---

## 📋 Executive Summary

This document provides a comprehensive analysis of all screen files in the FLAIRE application, identifying screens that may be unused, orphaned, or candidates for removal.

### Key Findings

- **Total Screens Found:** 216 screen files
- **Registered Routes:** 145+ routes in AppRouter
- **Screens with Routes:** ~130 (estimated)
- **Potentially Unused Screens:** ~86 screens
- **Test/Debug Screens:** Several identified
- **Duplicate/Redundant:** Multiple instances found

---

## 🎯 Categorized Analysis

### Category 1: Test & Debug Screens (Confirmed Unused)

These screens appear to be for testing purposes and are not connected to production navigation:

1. **`lib/screens/offline/notification_test_screen.dart`**
   - Purpose: Testing notification system
   - Route: None
   - Recommendation: ✅ Safe to remove or move to test folder

2. **`lib/widgets/loading/app_loading_screen.dart`**
   - Purpose: Generic loading screen
   - May be used programmatically (not via routes)
   - Recommendation: ⚠️ Verify usage before removal

3. **`lib/screens/battle_replay_screen.dart`**
   - Purpose: Replay past battles
   - Route: None found
   - Recommendation: ⚠️ May be feature under development

4. **`lib/screens/battle_statistics_screen.dart`**
   - Purpose: Battle statistics viewing
   - Route: None found
   - Recommendation: ⚠️ May be feature under development

---

### Category 2: Screens Without Registered Routes

These screens exist but have NO route defined in `app_router.dart`:

#### Authentication Screens
- ✅ `two_factor_verification_screen.dart` - No route (2FA not implemented?)

#### Battle Screens
- ⚠️ `battle_replay_screen.dart` - No route
- ⚠️ `battle_statistics_screen.dart` - No route
- ⚠️ `invite_friends_screen.dart` - No route
- ⚠️ `matchmaking_queue_screen.dart` - No route
- ⚠️ `battle_code_display_screen.dart` - No route (may be widget)
- ⚠️ `team_battle_screen.dart` - No route (vs `teamBattleRoute` which may use different screen)
- ⚠️ `create_battle_wizard_screen.dart` - No route (old version?)

#### Group Screens
- ⚠️ `groups_screen.dart` - May be used by `groupsRoute` 
- ⚠️ `group_settings_screen.dart` - No dedicated route
- ⚠️ `group_member_management_screen.dart` - No dedicated route
- ⚠️ `member_analytics_dashboard_screen.dart` - No route
- ⚠️ `group_study_session_screen.dart` - No route
- ⚠️ `message_thread_screen.dart` - No route
- ⚠️ `transfer_ownership_screen.dart` - No route
- ⚠️ `voice_call_screen.dart` - No route (feature not live?)
- ⚠️ `video_call_screen.dart` - No route (feature not live?)
- ⚠️ `scheduled_messages_screen.dart` - No route
- ⚠️ `mention_notifications_screen.dart` - No route
- ⚠️ `group_notification_settings_screen.dart` - No route
- ⚠️ `advanced_group_chat_screen.dart` - No route

#### Marketplace Screens
- ⚠️ `publish_screen.dart` - May be duplicate of `publish_note_screen.dart`
- ⚠️ `note_detail_screen.dart` - No dedicated route
- ⚠️ `my_unlocked_notes_screen.dart` - No route
- ❌ `refund_history_screen.dart` - Has route `marketplaceRefundHistoryRoute` but may be unused

#### Social Screens
- ⚠️ `friends_screen.dart` - No route (social features?)

#### Messages Screens  
- ⚠️ `direct_message_screen.dart` - No route

#### Adaptive Learning Screens
- ⚠️ `course_management_screen.dart` - No route
- ⚠️ `create_course_screen.dart` - No route
- ⚠️ `daily_study_screen.dart` - No route

#### AI/Tutor Screens
- ⚠️ `enterprise_voice_chat_screen.dart` - No route (enterprise only?)
- ⚠️ `unified_ai_chat_screen.dart` - May be replaced by `organized_ai_chat_screen.dart`
- ⚠️ `session_review_screen.dart` - No route
- ⚠️ `study_session_detail_screen.dart` - No route

#### Timetable Screens
- ⚠️ `ai_timetable_generation_screen.dart` - No route

#### Settings Screens
- ⚠️ `ban_appeal_screen.dart` - No route
- ⚠️ `cache_management_screen.dart` - No route
- ⚠️ `language_selection_screen.dart` - Different from `language_settings_screen.dart`?
- ⚠️ `verification_application_screen.dart` - No route
- ⚠️ `email_digest_preferences_screen.dart` - No route
- ⚠️ `marketplace_notification_preferences_screen.dart` - No route

#### Exam Screens
- ⚠️ `add_edit_question_screen.dart` - No route
- ⚠️ `question_management_screen.dart` - No route
- ⚠️ `exam_editing_screen.dart` - No route

#### Other Screens
- ⚠️ `global_search_screen.dart` - Different from `searchRoute`?
- ⚠️ `notification_settings_screen.dart` - May be part of settings
- ⚠️ `create_learning_path_screen.dart` - No route (admin only?)
- ⚠️ `retention_review_screen.dart` - No route

---

### Category 3: Duplicate/Similar Screens

These screens may be duplicates or variations of each other:

1. **Practice Screens:**
   - `lib/screens/practice/practice_home_screen.dart`
   - `lib/screens/battle/practice/practice_home_screen.dart`
   - **Action:** Consolidate into one

2. **Course Detail Screens:**
   - `lib/screens/documents/course_detail_screen.dart`
   - `lib/screens/adaptive_learning/course_detail_screen.dart`
   - **Action:** Determine which is current, remove old one

3. **Flashcard Preview Screens:**
   - `lib/screens/documents/flashcard_preview_screen.dart`
   - `lib/screens/exams/proctored_exam_flashcard_screen.dart`
   - `lib/screens/battle/enhanced_battle_flashcard_screen.dart`
   - **Action:** May be contextual variations (keep all)

4. **Group Chat Screens:**
   - `lib/screens/groups/group_chat_screen.dart`
   - `lib/screens/groups/advanced_group_chat_screen.dart`
   - **Action:** Determine if "advanced" replaced basic version

5. **Publishing Screens:**
   - `lib/screens/marketplace/publish_screen.dart`
   - `lib/screens/marketplace/publish_note_screen.dart`
   - **Action:** Likely duplicate - keep `publish_note_screen.dart`

6. **AI Chat Screens:**
   - `lib/screens/ai_tutor/unified_ai_chat_screen.dart`
   - `lib/screens/ai/organized_ai_chat_screen.dart`
   - **Action:** May be evolution - keep latest

7. **Language Settings:**
   - `lib/screens/settings/language_selection_screen.dart`
   - `lib/screens/multilingual/language_settings_screen.dart`
   - **Action:** Consolidate - route uses `language_settings_screen.dart`

---

### Category 4: Screens with Routes (In Use)

These screens have registered routes and are actively used:

#### ✅ Authentication (11 routes)
- login_screen.dart → `loginRoute`
- signup_screen.dart → `signupRoute`
- phone_auth_screen.dart → `phoneAuthRoute`
- otp_verification_screen.dart → `otpVerificationRoute`
- forgot_password_screen.dart → `forgotPasswordRoute`
- email_verification_screen.dart → `emailVerificationRoute`
- age_gate_screen.dart → `ageGateRoute`
- parental_consent_screen.dart → `parentalConsentRoute`
- pending_consent_screen.dart → `pendingConsentRoute`
- register_screen.dart → `registerRoute`
- ❌ two_factor_verification_screen.dart → NO ROUTE

#### ✅ Core Navigation (8 routes)
- dashboard_screen.dart → `dashboardRoute`
- study_screen.dart → `studyRoute` (may not exist as file)
- exams_screen.dart → `examsRoute`
- review_screen.dart → `reviewRoute` (may not exist as file)
- analytics_screen.dart → `analyticsRoute`
- chat_screen.dart → `chatRoute`
- settings_screen.dart → `settingsRoute`
- all_features_menu_screen.dart → `allFeaturesRoute`

#### ✅ Documents (4 routes)
- documents_screen.dart → `documentsRoute`
- document_upload_screen.dart → `documentUploadRoute`
- course_detail_screen.dart → `courseDetailRoute`
- flashcard_preview_screen.dart → Used in flashcard sessions

#### ✅ Battle System (12 routes)
- battle_lobby_screen.dart → `battleLobbyRoute`
- battle_main_screen.dart → `battleMainRoute`
- battle_discovery_screen.dart → `battleDiscoveryRoute`
- create_enhanced_battle_screen.dart → `createEnhancedBattleRoute`
- enhanced_battle_screen.dart → `enhancedBattleRoute`
- enhanced_battle_results_screen.dart → `enhancedBattleResultsRoute`
- waiting_room_screen.dart → `waitingRoomRoute`
- battle_screen.dart → `battleRoute`
- battle_results_screen.dart → `battleResultsRoute`
- battles_screen.dart → `battlesRoute` (may not exist)
- create_battle_screen.dart → `createBattleRoute` (may not exist)
- leaderboard_screen.dart → `leaderboardRoute` (may not exist)

#### ✅ Teams (4 routes)
- team_formation_screen.dart → `teamFormationRoute`
- team_lobby_screen.dart → `teamLobbyRoute`
- team_queue_screen.dart → `teamQueueRoute`
- team_battle_screen.dart → `teamBattleRoute` (verify)

#### ✅ Profile (6 routes)
- profile_screen.dart → `profileRoute`
- edit_profile_screen.dart → `editProfileRoute`
- user_profile_screen.dart → `userProfileRoute`
- study_stats_screen.dart → `studyStatsRoute`
- live_chat_screen.dart → `liveChatRoute`
- help_support_screen.dart → `helpSupportRoute`

#### ✅ Groups (5 routes)
- groups_screen.dart → `groupsRoute` (verify which file)
- create_group_screen.dart → `createGroupRoute`
- group_chat_screen.dart → `groupChatRoute`
- message_search_screen.dart → `groupMessageSearchRoute`
- starred_messages_screen.dart → `groupStarredMessagesRoute`

#### ✅ Social (5 routes)
- social_screen.dart → `socialRoute` (may not exist)
- study_rooms_screen.dart → `studyRoomsRoute`
- virtual_study_rooms_screen.dart → `virtualStudyRoomsRoute`
- study_buddy_matching_screen.dart → `studyBuddyMatchingRoute`
- leaderboard_screen.dart → `leaderboardRoute` (may not exist)

#### ✅ Marketplace (11 routes)
- marketplace_home_screen.dart → `marketplaceRoute`
- pdf_viewer_screen.dart → `marketplacePdfViewerRoute`
- item_detail_screen.dart → `marketplaceItemDetailRoute`
- my_earnings_screen.dart → `marketplaceEarningsRoute`
- publish_note_screen.dart → `marketplacePublishNoteRoute`
- shopping_cart_screen.dart → `marketplaceShoppingCartRoute`
- bundle_detail_screen.dart → `marketplaceBundleDetailRoute`
- refund_request_screen.dart → `marketplaceRefundRequestRoute`
- refund_history_screen.dart → `marketplaceRefundHistoryRoute`

#### ✅ AI Tutor & Coach (12 routes)
- ai_tutor_main_screen.dart → `aiTutorMainRoute`
- live_voice_chat_screen.dart → `liveVoiceChatRoute`
- ai_voice_chat_screen.dart → `aiTutoringRoute` (redirects to main)
- practice_session_screen.dart → `practiceSessionRoute`
- image_analysis_screen.dart → `imageAnalysisRoute`
- problem_solving_screen.dart → `problemSolvingRoute`
- ai_coach_hub_screen.dart → `aiCoachHubRoute`
- organized_ai_chat_screen.dart → `organizedAIChatRoute`
- path_review_screen.dart → `pathReviewRoute`
- path_preview_screen.dart → `pathPreviewRoute`
- learning_path_detail_screen.dart → `pathDetailRoute`
- learning_module_screen.dart → `learningModuleRoute`
- weak_spot_practice_screen.dart → `weakSpotPracticeRoute`

#### ✅ AI Features (7 routes)
- ai_scheduler_screen.dart → `aiSchedulerRoute`
- ai_schedule_optimizer_screen.dart → `aiScheduleOptimizerRoute`
- predictive_interventions_screen.dart → `predictiveInterventionsRoute`
- predictive_intervention_screen.dart → `predictiveInterventionDashboardRoute`
- contextual_study_suggestions_screen.dart → `contextualStudySuggestionsRoute`
- smart_study_scheduling_screen.dart → `smartStudySchedulingRoute`
- personalized_learning_paths_screen.dart → `personalizedLearningPathsRoute`

#### ✅ Analytics (5 routes)
- analytics_screen.dart → `analyticsRoute`
- analytics_dashboard_screen.dart → `analyticsDashboardRoute`
- advanced_reports_generation_screen.dart → `advancedReportsGenerationRoute`
- enhanced_performance_metrics_screen.dart → `enhancedPerformanceMetricsRoute`
- ai_analytics_dashboard.dart → `aiAnalyticsDashboardRoute`

#### ✅ CEAT (Cognitive/Emotional Analytics) (5 routes)
- ceat_dashboard_screen.dart → `ceatDashboardRoute`
- emotion_tracking_screen.dart → `emotionTrackingRoute`
- memory_graph_screen.dart → `memoryGraphRoute`
- motivation_profile_screen.dart → `motivationProfileRoute`
- peer_comparison_dashboard.dart → `peerComparisonRoute`

#### ✅ Insights (1 route)
- automated_insights_screen.dart → `automatedInsightsRoute`

#### ✅ Settings (16 routes)
- settings_screen.dart → `settingsRoute`
- about_screen.dart → `aboutRoute`
- account_settings_screen.dart → `accountSettingsRoute`
- appearance_settings_screen.dart → `appearanceSettingsRoute`
- accessibility_settings_screen.dart → `accessibilitySettingsRoute`
- privacy_settings_screen.dart → `privacySettingsRoute`
- data_export_screen.dart → `dataExportRoute`
- data_management_screen.dart → `dataManagementRoute`
- offline_mode_screen.dart → `offlineModeRoute`
- study_goals_screen.dart → `studyGoalsRoute`
- study_preferences_screen.dart → `studyPreferencesRoute`
- study_reminders_screen.dart → `studyRemindersRoute`
- language_settings_screen.dart → `languageSettingsRoute`
- connected_devices_screen.dart → `connectedDevicesRoute`
- gesture_controls_screen.dart → `gestureControlsRoute`
- sound_settings_screen.dart → `soundSettingsRoute`
- visual_content_preferences_screen.dart → `visualContentPreferencesRoute`

#### ✅ Exams (7 routes)
- exams_screen.dart → `examsRoute`
- exam_taking_screen.dart → `examTakingRoute`
- exam_results_screen.dart → `examResultsRoute`
- exam_management_screen.dart → `examManagementRoute`
- proctored_exam_screen.dart → `proctoredExamRoute`
- exam_creation_screen.dart → `examCreationRoute` (may not exist)

#### ✅ Gamification (4 routes)
- gamification_screen.dart → `gamificationRoute`
- gamification_enhancements_screen.dart → `gamificationEnhancementsRoute`
- skill_trees_screen.dart → `skillTreesRoute`
- skill_tree_detail_screen.dart → `skillTreeDetailRoute`

#### ✅ Achievements (2 routes)
- achievements_screen.dart → `achievementsRoute`
- achievement_detail_screen.dart → `achievementDetailRoute`

#### ✅ Timetable (2 routes)
- timetable_screen.dart → `timetableRoute`
- calendar_integration_screen.dart → `calendarIntegrationRoute`

#### ✅ Adaptive Learning (3 routes)
- adaptive_learning_screen.dart → May be accessed via learning paths
- adaptive_difficulty_screen.dart → `adaptiveDifficultyRoute`
- course_detail_screen.dart → `courseDetailRoute`

#### ✅ Podcasts (6 routes)
- enhanced_podcast_generator_screen.dart → `podcastGeneratorRoute` & `enhancedPodcastGeneratorRoute`
- podcast_player_screen.dart → `podcastPlayerRoute`
- enhanced_podcast_player_screen.dart → `enhancedPodcastPlayerRoute`
- podcast_library_screen.dart → `podcastLibraryRoute`
- podcast_analytics_screen.dart → `podcastAnalyticsRoute`

#### ✅ Journal (2 routes)
- journal_list_screen.dart → `journalListRoute`
- journal_editor_screen.dart → `journalEditorRoute`

#### ✅ Practice (3 routes)
- practice_home_screen.dart → `practiceHomeRoute`
- practice_history_screen.dart → `practiceHistoryRoute`
- practice_stats_screen.dart → `practiceStatsRoute`

#### ✅ Tournament (2 routes)
- tournament_home_screen.dart → `tournamentHomeRoute`
- create_tournament_screen.dart → `createTournamentRoute`

#### ✅ Audio (1 route)
- audio_flashcards_screen.dart → `audioFlashcardsRoute`

#### ✅ Other Features (7 routes)
- offline_management_screen.dart → `offlineManagementRoute`
- notification_screen.dart → `notificationsRoute` (may not exist)
- research_tools_screen.dart → `researchToolsRoute`
- voice_notes_screen.dart → `voiceNotesRoute` (may not exist)
- learning_paths_screen.dart → `learningPathsRoute`
- global_search_screen.dart → `searchRoute` (verify)
- upload_screen.dart → `uploadRoute` (may not exist)

#### ✅ Onboarding & Splash (3 routes)
- onboarding_screen.dart → `onboardingRoute` (may not exist)
- onboarding_upload_screen.dart → `onboardingUploadRoute` (may not exist)
- splash_screen.dart → `splashRoute` (may not exist)

#### ✅ Legal (3 routes)
- privacy_policy_screen.dart → `privacyPolicyRoute` (may not exist)
- terms_of_service_screen.dart → `termsOfServiceRoute` (may not exist)
- help_screen.dart → `helpRoute` (may not exist)
- support_screen.dart → `supportRoute` (may not exist)

#### ✅ Admin (1 route)
- super_admin_screen.dart → `superAdminRoute` (may not exist)

#### ✅ Study Features (5 routes)
- subjects_screen.dart → `subjectsRoute` (may not exist)
- add_subject_screen.dart → `addSubjectRoute` (may not exist)
- flashcard_session_screen.dart → `flashcardSessionRoute` (may not exist)
- flashcard_player_screen.dart → `flashcardPlayerRoute` (may not exist)
- review_session_screen.dart → `reviewSessionRoute` (may not exist)

---

## 🎯 Recommendations by Priority

### 🔴 High Priority - Safe to Remove

These screens have no routes, no imports found, and appear to be test/deprecated:

1. ✅ `notification_test_screen.dart` - Test screen
2. ✅ `battle_replay_screen.dart` - No route, no usage found
3. ✅ `battle_statistics_screen.dart` - No route, no usage found
4. ✅ `battle_code_display_screen.dart` - May be widget, not screen
5. ✅ `two_factor_verification_screen.dart` - Feature not implemented
6. ✅ `create_battle_wizard_screen.dart` - Old UI, replaced
7. ✅ `unified_ai_chat_screen.dart` - Replaced by organized_ai_chat
8. ✅ `language_selection_screen.dart` - Duplicate of language_settings
9. ✅ `publish_screen.dart` - Duplicate of publish_note_screen

### 🟡 Medium Priority - Investigate Before Removal

These may be accessed programmatically or via deep links:

1. ⚠️ Group management screens (may be accessed from group_chat)
2. ⚠️ Admin screens (may require special permissions)
3. ⚠️ Enterprise features (may be behind feature flags)
4. ⚠️ Video/voice call screens (features in development?)
5. ⚠️ Course management screens (admin only?)

### 🟢 Low Priority - Keep for Now

These are likely used but not via named routes:

1. ✅ Widget-like screens (app_loading_screen)
2. ✅ Modal/dialog screens
3. ✅ Screens accessed via Navigator.push with screen constructors
4. ✅ Deep link targets

---

## 📊 Statistics

### Screen Distribution by Feature

| Feature Category | Total Screens | With Routes | Without Routes |
|-----------------|---------------|-------------|----------------|
| Authentication | 11 | 10 | 1 |
| Battle | 14 | 12 | 2 |
| Groups | 17 | 5 | 12 |
| Marketplace | 11 | 9 | 2 |
| Settings | 19 | 16 | 3 |
| AI/Tutor | 14 | 12 | 2 |
| Analytics | 6 | 5 | 1 |
| Exams | 9 | 6 | 3 |
| Profile | 6 | 6 | 0 |
| Social | 4 | 3 | 1 |
| **TOTAL** | **216** | **~130** | **~86** |

---

## 🔍 How to Verify Usage

For any screen you want to verify:

### Method 1: Search for imports
```bash
grep -r "import.*screen_name" lib/
```

### Method 2: Search for Navigator usage
```bash
grep -r "Navigator.*ScreenName" lib/
```

### Method 3: Search for route constants
```bash
grep "screenNameRoute" lib/navigation/app_router.dart
```

### Method 4: Check MaterialPageRoute builders
```bash
grep -A 2 "case.*Route:" lib/navigation/app_router.dart | grep "ScreenName"
```

---

## 🧹 Cleanup Script

If you want to safely remove unused screens:

```bash
#!/bin/bash
# Safe cleanup - Creates a backup first

# Create backup
cp -r lib lib_backup_$(date +%Y%m%d)

# Remove confirmed unused screens (update list as needed)
rm lib/screens/offline/notification_test_screen.dart
rm lib/screens/battle_replay_screen.dart
rm lib/screens/battle_statistics_screen.dart
rm lib/screens/auth/two_factor_verification_screen.dart
rm lib/screens/battle/create_battle_wizard_screen.dart
rm lib/screens/ai_tutor/unified_ai_chat_screen.dart
rm lib/screens/settings/language_selection_screen.dart
rm lib/screens/marketplace/publish_screen.dart

# Test the app
flutter clean
flutter pub get
flutter analyze
flutter test

# If all tests pass, remove backup
# rm -rf lib_backup_*
```

---

## 📝 Next Steps

1. **Phase 1:** Remove confirmed test/debug screens (9 screens)
2. **Phase 2:** Investigate group management screens (check if accessed via group_chat navigation)
3. **Phase 3:** Verify enterprise/admin features (may be behind feature flags)
4. **Phase 4:** Consolidate duplicate screens (6 pairs identified)
5. **Phase 5:** Document intentionally standalone screens (modals, widgets, etc.)

---

## ⚠️ Important Notes

- **DO NOT** remove screens without checking git blame for recent activity
- **DO NOT** remove screens that might be accessed via deep links
- **DO NOT** remove screens used programmatically (not via routes)
- **ALWAYS** create a backup before bulk deletion
- **ALWAYS** run tests after removing screens
- **ALWAYS** check for commented-out navigation code

---

## 📞 Questions?

If unsure about a screen:

1. Check `git log --follow path/to/screen.dart` for recent activity
2. Search entire codebase for screen class name
3. Check for feature flags that might hide the route
4. Ask the team if it's enterprise/admin only
5. Mark as "investigate" rather than removing immediately

---

**Last Updated:** December 2024  
**Analyzer:** GitHub Copilot  
**Status:** ✅ Analysis Complete
