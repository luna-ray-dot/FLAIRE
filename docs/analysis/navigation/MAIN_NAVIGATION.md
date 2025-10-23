# Main Navigation Components

Overview of reusable navigation widgets and structure.

## MainNavigationWrapper (`lib/widgets/navigation/main_navigation_wrapper.dart`)
- Provides a bottom navigation with 5 primary tabs: Dashboard, Study, Battles, Exams, Analytics.
- Uses an `IndexedStack` to preserve state per tab.
- Drawer: `DrawerNavigationWidget` for secondary destinations.
- Bottom bar: `FloatingPillNavigation` (glassmorphic floating nav).

State
- `_currentIndex: int` tracks active tab.

Routes per tab
- 0 → `/dashboard` → `DashboardScreen`
- 1 → `/study` → `StudyScreen`
- 2 → `/battle/main` → `BattleMainScreen`
- 3 → `/exams` → `ExamsScreen`
- 4 → `/analytics` → `AnalyticsScreen`

## DrawerNavigationWidget (`lib/widgets/navigation/drawer_navigation_widget.dart`)
- Groups links by sections: Study, Content, Progress, Support, Quick Controls, Account.
- Invokes `AppRouter.pushNamed` after closing drawer.
- Integrates with `SoundService` for a sound toggle.
- Provides Sign Out action via `AuthProvider` and route reset to `/login`.

## BottomNavigationWidget (`lib/widgets/navigation/bottom_navigation_widget.dart`)
- Alternate simple bottom nav with `NavigationItem` list.
- Not used by `MainNavigationWrapper`, which uses Floating variant.

## FloatingPillNavigation (`lib/widgets/ui/floating_pill_navigation.dart`)
- Glassmorphic, animated bottom navigation.
- Features: indicator blob, icon scale, label slide/fade, haptic feedback.
- Exposes `FloatingNavigationItem` and `FloatingPillNavigationWithBadge` for badges.
