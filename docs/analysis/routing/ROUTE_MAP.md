# App Router and Navigation Map

This document summarizes `lib/navigation/app_router.dart`: route constants, targets, and expected arguments. Initial route renders the dashboard. Unknown routes fall back to `NotFoundScreen` with a button to return to dashboard.

## Entry and defaults
- Initial route: `/` → `DashboardScreen`
- Default (unknown) route: `NotFoundScreen` → action navigates to `/dashboard`

## Auth & Onboarding
- `/login` → `LoginScreen`
- `/signup` → `SignupScreen`
- `/forgot-password` → `ForgotPasswordScreen`
- `/onboarding` → `OnboardingScreen`
- `/onboarding/upload` → `onboarding_upload.UploadScreen`

## Core areas
- `/dashboard` → `DashboardScreen`
- `/study` → `StudyScreen`
- `/exams` → `ExamsScreen`
- `/review` → `ReviewScreen`
- `/analytics` → `AnalyticsScreen`
- `/chat` → `ChatScreen`
- `/settings` → `SettingsScreen`

## Documents
- `/documents` → `DocumentsScreen`
- `/documents/upload` → `DocumentUploadScreen`
- `/documents/course` → `CourseDetailScreen`
  - args: `{ courseId: String }`

## Study details
- `/study/session` → `FlashcardSessionScreen`
  - args: `{ sessionId: String, subject: String, topic: String }`
- `/study/flashcard-player` → `FlashcardPlayerScreen`
  - args: `{ subject: String, flashcards: List<Flashcard> }`
- `/study/add-subject` → `AddSubjectScreen`
- `/study/plan-builder` → `StudyPlanBuilderScreen`
- `/study/subjects` → `SubjectsScreen`
 - (alt) legacy inline player via `FlashcardPlayer` (not routed by name; pushed via MaterialPageRoute)

## Exams
- `/exams/taking` → `ExamTakingScreen`
  - args: `{ examId: String, examTitle: String }`
- `/exams/results` → `ExamResultsScreen`
  - args: `{ examId: String }`
- `/exams/create` → `ExamCreationScreen`
- `/exams/manage` → `ExamManagementScreen`
- `/exams/proctored` → `ProctoredExamScreen`
  - args: `{ exam: Exam }`

## Review session
- `/review/session` → `ReviewSessionScreen`
  - args: `{ sessionId: String, failedQuestions: List<Question> }`

## Battles
- `/battle/lobby` → `BattleLobbyScreen`
- `/battle/main` → `BattleMainScreen`
- `/battle/create-enhanced` → `CreateEnhancedBattleScreen`
- `/battle/enhanced` → `EnhancedBattleScreen`
  - args: `{ battleId: String }`
- `/battle/enhanced-results` → `EnhancedBattleResultsScreen`
  - args: `{ battleId: String }`
- `/battle/waiting-room` → `WaitingRoomScreen`
  - args: `{ battleId: String }`
- `/battle/play` → `BattleScreen`
  - args: `{ battleId: String, subject: String, difficulty: String = 'medium' }`
- `/battle/results` → `BattleResultsScreen`
  - args: `{ battleId: String, subject: String }`

Additional aliases:
- `/battles` → `BattleMainScreen`
- `/battles/create` → `CreateEnhancedBattleScreen`
- `/leaderboard` → `BattleMainScreen` (placeholder target)

## Analytics
- `/analytics/dashboard` → `AnalyticsDashboardScreen`

## Profile
- `/profile` → `ProfileScreen`
- `/profile/edit` → `EditProfileScreen`
- `/profile/stats` → `StudyStatsScreen`
- `/profile/live-chat` → `LiveChatScreen`
- `/profile/privacy` → `PrivacySettingsScreen`
- `/profile/help-support` → `HelpSupportScreen`

## Time, achievements, help
- `/timetable` → `TimetableScreen`
- `/achievements` → `AchievementsScreen`
- `/achievements/detail` → `AchievementDetailScreen`
  - args: `{ achievement: Achievement }`
- `/help` → `HelpScreen`
- `/support` → `SupportScreen`

## Groups & notifications
- `/groups` → `GroupsScreen`
- `/groups/create` → `CreateGroupScreen`
- `/groups/chat` → `GroupChatScreen`
  - args: `{ group: Group }`
- `/notifications` → `NotificationSettingsScreen`

## Offline & content
- `/offline` → `OfflineStudyScreen`
- `/offline-management` → `OfflineManagementScreen`
- `/voice-notes` → `VoiceNotesScreen`
- `/learning-paths` → `LearningPathsScreen`
- `/gamification` → `GamificationScreen`
- `/search` → `GlobalSearchScreen`
- `/upload` → `UploadScreen`
- `/splash` → `SplashScreen`

## Legal
- `/privacy-policy` → `PrivacyPolicyScreen`
- `/terms-of-service` → `TermsOfServiceScreen`

## AI tutor & advanced AI
- `/ai-tutor/main` → `AITutorMainScreen`
- `/ai-tutor/advanced` → `AITutorAdvancedScreen`
- `/ai-tutor/history` → `AITutorHistoryScreen`
- `/ai-tutor/settings` → `AITutorSettingsScreen`
- `/ai/tutoring` → `AITutoringScreen`
- `/ai/study-scheduling` → `SmartStudySchedulingScreen`
- `/ai/learning-paths` → `PersonalizedLearningPathsScreen`

## Gamification extensions
- `/gamification/skill-trees` → `SkillTreesScreen`
- `/skill-tree-detail` → `SkillTreeDetailScreen`
  - args: `{ skillTree: SkillTree }`
- `/gamification/guilds` → `GuildSystemScreen`
- `/guild-detail` → `GuildDetailScreen`
  - args: `{ guild: Guild }`
- `/gamification/economy` → `VirtualEconomyScreen`

## Social features
- `/social` → `FriendsScreen`
- `/social/study-rooms` → `VirtualStudyRoomsScreen`
- `/social/collaborative-notes` → `CollaborativeNotesScreen`
- `/collaborative-note-editor` → `CollaborativeNoteEditorScreen`
  - args: `{ note: CollaborativeNote }`
- `/social/study-buddies` → `StudyBuddyMatchingScreen`

## Mobile features
- `/mobile/voice-commands` → `VoiceCommandsScreen`
- `/mobile/widgets` → `WidgetManagementScreen`
- `/mobile/gestures` → `GestureControlsScreen`

## Settings subsections
- `/settings/about` → `AboutScreen`
- `/settings/account` → `AccountSettingsScreen`
- `/settings/appearance` → `AppearanceSettingsScreen`
- `/settings/battle-invites` → `BattleInvitesScreen`
- `/settings/blocked-users` → `BlockedUsersScreen`
- `/settings/connected-devices` → `ConnectedDevicesScreen`
- `/settings/data-export` → `DataExportScreen`
- `/settings/data-management` → `DataManagementScreen`
- `/settings/login-activity` → `LoginActivityScreen`
- `/settings/offline-mode` → `OfflineModeScreen`
- `/settings/study-goals` → `StudyGoalsScreen`
- `/settings/study-preferences` → `StudyPreferencesScreen`
- `/settings/study-reminders` → `StudyRemindersScreen`
- `/settings/accessibility` → `AccessibilitySettingsScreen`
- `/settings/language` → `LanguageSettingsScreen`

Notes
- All navigation uses `MaterialPageRoute` in a central `generateRoute` switch.
- For routes with `settings.arguments`, ensure correct map keys and types when pushing.
- Consider adding typed helpers or route-specific argument classes to reduce runtime errors.
