# Dashboard Screen

File: `lib/screens/dashboard/dashboard_screen.dart`

Purpose
- Home hub showing progress, streak, AI recommendations, upcoming exams, and recent activity.

Key dependencies
- Providers: `AuthProvider`, `UserProvider`, `StudyProvider`, `ExamProvider`, `ReviewProvider`, `AnalyticsProvider`, `GradientThemeProvider`.
- Theme: `AppTheme` + gradient backgrounds.
- Widgets: `DashboardHeader`, `QuickActionsGrid`, `ProgressOverviewCard`, `StudyStreakCard`, `AIRecommendationsCard`, `UpcomingExamsCard`, `RecentActivityCard`.

Initialization
- `initState` triggers `_loadDashboardData()` which awaits in parallel:
  - `UserProvider.loadUserProfile(userId)` (from `AuthProvider.user?.id`)
  - `StudyProvider.loadRecentSessions()`
  - `ExamProvider.loadUpcomingExams()`
  - `ReviewProvider.loadFailedQuestions()`
  - `AnalyticsProvider.loadPerformanceData()`

UI structure
- `Scaffold` with gradient background and `CustomScrollView`.
- `SliverAppBar` with actions to notifications and settings.
- `SliverList` of glass UI cards listed above.
- Pull-to-refresh wired to `_loadDashboardData`.

Notes
- Consider null-safe handling if `AuthProvider.user` is not set.
- Add navigation from header/calls-to-action to corresponding routes if missing.
