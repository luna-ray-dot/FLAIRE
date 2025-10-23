import 'package:flutter/material.dart';
import '../../core/design/mobile_first_design_system.dart';
import '../../theme/app_theme.dart';
import 'enhanced_loading_states.dart';

/// Screen-Specific Skeleton Implementations
/// 
/// Provides skeleton screens for all major screens in the app
/// to improve perceived performance and user experience
class ScreenSkeletons {
  /// Study Screen Skeleton
  static Widget studyScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Study'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: EnhancedLoadingStates.studySkeleton(),
    );
  }

  /// AI Tutor Screen Skeleton
  static Widget aiTutorScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('AI Tutor'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: EnhancedLoadingStates.cardsSkeleton(cardCount: 4),
    );
  }

  /// Battle Screen Skeleton
  static Widget battleScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Battle'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: EnhancedLoadingStates.cardsSkeleton(cardCount: 3),
    );
  }

  /// Profile Screen Skeleton
  static Widget profileScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: EnhancedLoadingStates.profileSkeleton(),
    );
  }

  /// Settings Screen Skeleton
  static Widget settingsScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: EnhancedLoadingStates.listSkeleton(itemCount: 8),
    );
  }

  /// Exams Screen Skeleton
  static Widget examsScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Exams'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: EnhancedLoadingStates.cardsSkeleton(cardCount: 5),
    );
  }

  /// Analytics Screen Skeleton
  static Widget analyticsScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Analytics'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: EnhancedLoadingStates.cardsSkeleton(cardCount: 6),
    );
  }

  /// Groups Screen Skeleton
  static Widget groupsScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Groups'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: EnhancedLoadingStates.listSkeleton(itemCount: 6),
    );
  }

  /// Notifications Screen Skeleton
  static Widget notificationsScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: EnhancedLoadingStates.listSkeleton(itemCount: 10),
    );
  }

  /// Search Screen Skeleton
  static Widget searchScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Search'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Search bar skeleton
          Container(
            margin: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
            height: 50,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
            ),
          ),
          // Results skeleton
          Expanded(
            child: EnhancedLoadingStates.listSkeleton(itemCount: 8),
          ),
        ],
      ),
    );
  }

  /// Chat Screen Skeleton
  static Widget chatScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Chat'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Messages skeleton
          Expanded(
            child: EnhancedLoadingStates.listSkeleton(itemCount: 12),
          ),
          // Input skeleton
          Container(
            margin: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
            height: 50,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
            ),
          ),
        ],
      ),
    );
  }

  /// Documents Screen Skeleton
  static Widget documentsScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Documents'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: EnhancedLoadingStates.cardsSkeleton(cardCount: 8),
    );
  }

  /// Achievements Screen Skeleton
  static Widget achievementsScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Achievements'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: EnhancedLoadingStates.cardsSkeleton(cardCount: 6),
    );
  }

  /// Help Screen Skeleton
  static Widget helpScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Help'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: EnhancedLoadingStates.listSkeleton(itemCount: 10),
    );
  }

  /// Timetable Screen Skeleton
  static Widget timetableScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Timetable'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: EnhancedLoadingStates.cardsSkeleton(cardCount: 7),
    );
  }

  /// Gamification Screen Skeleton
  static Widget gamificationScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Gamification'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: EnhancedLoadingStates.cardsSkeleton(cardCount: 5),
    );
  }

  /// Learning Paths Screen Skeleton
  static Widget learningPathsScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Learning Paths'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: EnhancedLoadingStates.cardsSkeleton(cardCount: 6),
    );
  }

  /// Study Rooms Screen Skeleton
  static Widget studyRoomsScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Study Rooms'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: EnhancedLoadingStates.cardsSkeleton(cardCount: 4),
    );
  }

  /// Voice Notes Screen Skeleton
  static Widget voiceNotesScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Voice Notes'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: EnhancedLoadingStates.listSkeleton(itemCount: 8),
    );
  }

  /// Offline Screen Skeleton
  static Widget offlineScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Offline Mode'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: EnhancedLoadingStates.cardsSkeleton(cardCount: 5),
    );
  }

  /// Upload Screen Skeleton
  static Widget uploadScreenSkeleton() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Upload'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Upload area skeleton
          Container(
            margin: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
            height: 200,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
            ),
          ),
          // Files list skeleton
          Expanded(
            child: EnhancedLoadingStates.listSkeleton(itemCount: 6),
          ),
        ],
      ),
    );
  }
}

/// Skeleton Screen Wrapper
/// 
/// Wraps any screen with skeleton loading state
class SkeletonScreenWrapper extends StatelessWidget {
  final Widget child;
  final bool isLoading;
  final Widget Function()? skeletonBuilder;
  final String screenName;

  const SkeletonScreenWrapper({
    super.key,
    required this.child,
    required this.isLoading,
    this.skeletonBuilder,
    required this.screenName,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return skeletonBuilder?.call() ?? _getDefaultSkeleton();
    }
    return child;
  }

  Widget _getDefaultSkeleton() {
    switch (screenName.toLowerCase()) {
      case 'study':
        return ScreenSkeletons.studyScreenSkeleton();
      case 'ai_tutor':
      case 'aitutor':
        return ScreenSkeletons.aiTutorScreenSkeleton();
      case 'battle':
        return ScreenSkeletons.battleScreenSkeleton();
      case 'profile':
        return ScreenSkeletons.profileScreenSkeleton();
      case 'settings':
        return ScreenSkeletons.settingsScreenSkeleton();
      case 'exams':
        return ScreenSkeletons.examsScreenSkeleton();
      case 'analytics':
        return ScreenSkeletons.analyticsScreenSkeleton();
      case 'groups':
        return ScreenSkeletons.groupsScreenSkeleton();
      case 'notifications':
        return ScreenSkeletons.notificationsScreenSkeleton();
      case 'search':
        return ScreenSkeletons.searchScreenSkeleton();
      case 'chat':
        return ScreenSkeletons.chatScreenSkeleton();
      case 'documents':
        return ScreenSkeletons.documentsScreenSkeleton();
      case 'achievements':
        return ScreenSkeletons.achievementsScreenSkeleton();
      case 'help':
        return ScreenSkeletons.helpScreenSkeleton();
      case 'timetable':
        return ScreenSkeletons.timetableScreenSkeleton();
      case 'gamification':
        return ScreenSkeletons.gamificationScreenSkeleton();
      case 'learning_paths':
        return ScreenSkeletons.learningPathsScreenSkeleton();
      case 'study_rooms':
        return ScreenSkeletons.studyRoomsScreenSkeleton();
      case 'voice_notes':
        return ScreenSkeletons.voiceNotesScreenSkeleton();
      case 'offline':
        return ScreenSkeletons.offlineScreenSkeleton();
      case 'upload':
        return ScreenSkeletons.uploadScreenSkeleton();
      default:
        return EnhancedLoadingStates.dashboardSkeleton();
    }
  }
}
