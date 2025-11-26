import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../navigation/app_router.dart';

/// Comprehensive All Features Menu Screen
/// Organized access to all 197+ screens in the app
class AllFeaturesMenuScreen extends StatefulWidget {
  const AllFeaturesMenuScreen({super.key});

  @override
  State<AllFeaturesMenuScreen> createState() => _AllFeaturesMenuScreenState();
}

class _AllFeaturesMenuScreenState extends State<AllFeaturesMenuScreen> {
  String _searchQuery = '';
  String _selectedCategory = 'All';

  // All feature categories with beautiful organization
  final Map<String, List<FeatureItem>> _features = {
    'Study & Learning': [
      FeatureItem('Study Sessions', Icons.school, AppRouter.studyRoute,
          'Flashcards & study tools'),
      FeatureItem('Subjects', Icons.book, AppRouter.subjectsRoute,
          'Manage your subjects'),
      FeatureItem('Flashcard Player', Icons.play_circle,
          AppRouter.flashcardPlayerRoute, 'Interactive flashcard mode'),
      FeatureItem('Practice Sessions', Icons.fitness_center,
          AppRouter.practiceSessionRoute, 'Practice mode'),
      FeatureItem('Timetable', Icons.schedule, AppRouter.timetableRoute,
          'Your study schedule'),
      FeatureItem('Learning Paths', Icons.route, AppRouter.learningPathsRoute,
          'Guided learning journeys'),
      FeatureItem('Daily Study', Icons.today, '/adaptive-learning/daily-study',
          'Daily learning routine'),
    ],
    'AI Features': [
      FeatureItem('AI Tutor Chat', Icons.chat_bubble,
          AppRouter.aiTutorMainRoute, 'Chat with AI tutor'),
      FeatureItem('AI Coach Hub', Icons.psychology, AppRouter.aiCoachHubRoute,
          'AI coaching center'),
      FeatureItem('AI Voice Chat', Icons.mic, AppRouter.liveVoiceChatRoute,
          'Voice interaction with AI'),
      FeatureItem('Smart Study Scheduling', Icons.schedule_send,
          AppRouter.smartStudySchedulingRoute, 'AI-powered schedule'),
      FeatureItem('Learning Paths', Icons.timeline,
          AppRouter.personalizedLearningPathsRoute, 'Personalized AI paths'),
      FeatureItem('AI Schedule Optimizer', Icons.auto_graph,
          AppRouter.aiScheduleOptimizerRoute, 'Optimize your time'),
      FeatureItem('AI Scheduler', Icons.calendar_month,
          AppRouter.aiSchedulerRoute, 'AI scheduling assistant'),
      FeatureItem('Predictive Interventions', Icons.warning_amber,
          AppRouter.predictiveInterventionsRoute, 'AI early warnings'),
      FeatureItem('Study Suggestions', Icons.lightbulb,
          AppRouter.contextualStudySuggestionsRoute, 'Contextual AI tips'),
      FeatureItem('AI Recommendations', Icons.recommend, '/dashboard',
          'AI study recommendations'),
      FeatureItem('Image Analysis', Icons.image_search,
          AppRouter.imageAnalysisRoute, 'Analyze study materials'),
      FeatureItem('Problem Solving', Icons.calculate,
          AppRouter.problemSolvingRoute, 'AI problem solver'),
    ],
    'Exams & Testing': [
      FeatureItem('Exams', Icons.quiz, AppRouter.examsRoute, 'Browse exams'),
      FeatureItem('Create Exam', Icons.add_circle, AppRouter.examCreationRoute,
          'Create custom exams'),
      FeatureItem('Manage Exams', Icons.edit, AppRouter.examManagementRoute,
          'Manage your exams'),
      FeatureItem('Proctored Exams', Icons.visibility,
          AppRouter.proctoredExamRoute, 'Secure proctored mode'),
      FeatureItem('Exam Results', Icons.assessment, AppRouter.examResultsRoute,
          'View exam results'),
      FeatureItem('Practice Mode', Icons.trending_up,
          AppRouter.practiceHomeRoute, 'Practice exams'),
      FeatureItem('Practice History', Icons.history_edu,
          AppRouter.practiceHistoryRoute, 'Past practice sessions'),
      FeatureItem('Practice Stats', Icons.bar_chart,
          AppRouter.practiceStatsRoute, 'Practice statistics'),
    ],
    'Battle & Competition': [
      FeatureItem('Battle Arena', Icons.sports_esports,
          AppRouter.battleMainRoute, 'Main battle hub'),
      FeatureItem('Join Battle', Icons.group_add, AppRouter.battleLobbyRoute,
          'Find battles to join'),
      FeatureItem('Create Battle', Icons.add_box,
          AppRouter.createEnhancedBattleRoute, 'Start new battle'),
      FeatureItem('Battle Practice', Icons.fitness_center,
          AppRouter.practiceHomeRoute, 'Practice mode'),
      FeatureItem('Tournaments', Icons.emoji_events,
          AppRouter.tournamentHomeRoute, 'Compete in tournaments'),
      FeatureItem('Create Tournament', Icons.add_circle_outline,
          AppRouter.createTournamentRoute, 'Organize tournament'),
      FeatureItem('Tournament Bracket', Icons.account_tree,
          AppRouter.tournamentHomeRoute, 'View brackets'),
      FeatureItem('Leaderboard', Icons.leaderboard, AppRouter.leaderboardRoute,
          'Top players'),
    ],
    'Social & Groups': [
      FeatureItem('Social Hub', Icons.people, AppRouter.socialRoute,
          'Friends & social'),
      FeatureItem(
          'Groups', Icons.groups, AppRouter.groupsRoute, 'Study groups'),
      FeatureItem('Create Group', Icons.group_add, AppRouter.createGroupRoute,
          'Start new group'),
      FeatureItem('Group Chat', Icons.chat, AppRouter.groupChatRoute,
          'Group discussions'),
      FeatureItem('Study Buddy Matching', Icons.handshake,
          AppRouter.studyBuddyMatchingRoute, 'Find study partners'),
      FeatureItem('Virtual Study Rooms', Icons.meeting_room,
          AppRouter.virtualStudyRoomsRoute, 'Join study rooms'),
      FeatureItem('Peer Comparison', Icons.compare_arrows,
          AppRouter.peerComparisonRoute, 'Compare progress'),
      FeatureItem('Study Rooms', Icons.room, AppRouter.studyRoomsRoute,
          'Find study spaces'),
    ],
    'Analytics': [
      FeatureItem('CEAT Dashboard', Icons.dashboard,
          AppRouter.ceatDashboardRoute, 'Adaptive learning hub'),
      FeatureItem('Emotion Tracking', Icons.sentiment_satisfied,
          AppRouter.emotionTrackingRoute, 'Track your emotions'),
      FeatureItem('Analytics Dashboard', Icons.analytics,
          AppRouter.analyticsDashboardRoute, 'Full analytics suite'),
      FeatureItem('Performance Metrics', Icons.speed,
          '/analytics/performance-metrics', 'Track performance'),
      FeatureItem('Study Stats', Icons.query_stats, AppRouter.studyStatsRoute,
          'Detailed study stats'),
    ],
    'Gamification': [
      FeatureItem('Gamification Hub', Icons.gamepad,
          AppRouter.gamificationRoute, 'XP, levels & rewards'),
      FeatureItem('Achievements', Icons.emoji_events,
          AppRouter.achievementsRoute, 'Unlock achievements'),
      FeatureItem('Skill Trees', Icons.account_tree, AppRouter.skillTreesRoute,
          'Develop skills'),
    ],
    'Documents': [
      FeatureItem('Documents', Icons.folder, AppRouter.documentsRoute,
          'Your documents'),
      FeatureItem('Upload Document', Icons.upload_file,
          AppRouter.documentUploadRoute, 'Add new documents'),
      FeatureItem(
          'Voice Notes', Icons.mic, AppRouter.voiceNotesRoute, 'Audio notes'),
      FeatureItem('Create Voice Note', Icons.keyboard_voice,
          AppRouter.voiceNotesRoute, 'Record new note'),
      FeatureItem(
          'Journal', Icons.book, AppRouter.journalListRoute, 'Study diary'),
      FeatureItem('New Journal Entry', Icons.edit_note,
          AppRouter.journalEditorRoute, 'Write journal entry'),
      FeatureItem('Course Management', Icons.menu_book,
          AppRouter.documentsRoute, 'Manage courses'),
    ],
    'Podcasts': [
      FeatureItem('Podcast Library', Icons.podcasts,
          AppRouter.podcastLibraryRoute, 'Browse podcasts'),
      FeatureItem('Create Podcast', Icons.mic,
          AppRouter.enhancedPodcastGeneratorRoute, 'Generate AI podcasts'),
      FeatureItem('Podcast Analytics', Icons.analytics,
          AppRouter.podcastAnalyticsRoute, 'Listening stats'),
    ],
    'Marketplace': [
      FeatureItem('Marketplace', Icons.store, AppRouter.marketplaceRoute,
          'Browse notes & decks'),
      FeatureItem('My Earnings', Icons.monetization_on,
          AppRouter.marketplaceEarningsRoute, 'View earnings'),
      FeatureItem('Publish Note', Icons.publish,
          AppRouter.marketplacePublishNoteRoute, 'Sell your notes'),
    ],
    'Accessibility': [
      FeatureItem('Audio Flashcards', Icons.headphones,
          AppRouter.audioFlashcardsRoute, 'Listen while learning'),
      FeatureItem('Accessibility', Icons.accessibility,
          AppRouter.accessibilitySettingsRoute, 'All accessibility features'),
    ],
    'Offline': [
      FeatureItem('Offline Mode', Icons.cloud_off, AppRouter.offlineRoute,
          'Study offline'),
      FeatureItem('Offline Management', Icons.sync,
          AppRouter.offlineManagementRoute, 'Manage offline content'),
      FeatureItem('Offline Study', Icons.book_online, '/offline/study',
          'Offline study mode'),
      FeatureItem(
          'Sync Management', Icons.sync_alt, '/offline/sync', 'Sync settings'),
    ],
    'Settings': [
      FeatureItem(
          'Settings', Icons.settings, AppRouter.settingsRoute, 'App settings'),
      FeatureItem('Account Settings', Icons.account_circle,
          AppRouter.accountSettingsRoute, 'Manage account'),
      FeatureItem('Privacy Settings', Icons.privacy_tip,
          AppRouter.privacySettingsRoute, 'Privacy controls'),
      FeatureItem('Appearance', Icons.palette,
          AppRouter.appearanceSettingsRoute, 'Theme & appearance'),
      FeatureItem('Sound Settings', Icons.volume_up,
          AppRouter.soundSettingsRoute, 'Audio preferences'),
      FeatureItem('Visual Content', Icons.image,
          AppRouter.visualContentPreferencesRoute, 'Diagram & visual settings'),
      FeatureItem('Connected Devices', Icons.devices,
          AppRouter.connectedDevicesRoute, 'Manage devices'),
      FeatureItem('Gesture Controls', Icons.gesture,
          AppRouter.gestureControlsRoute, 'Customize gestures'),
      FeatureItem('Notifications', Icons.notifications,
          AppRouter.notificationsRoute, 'Notification settings'),
      FeatureItem('Language', Icons.language, AppRouter.languageSettingsRoute,
          'Language preferences'),
      FeatureItem('Data Management', Icons.storage,
          AppRouter.dataManagementRoute, 'Manage app data'),
      FeatureItem('Data Export', Icons.file_download, AppRouter.dataExportRoute,
          'Export your data'),
      FeatureItem('Study Goals', Icons.flag, AppRouter.studyGoalsRoute,
          'Set your goals'),
      FeatureItem('Study Preferences', Icons.tune,
          AppRouter.studyPreferencesRoute, 'Customize study'),
      FeatureItem('Study Reminders', Icons.alarm, AppRouter.studyRemindersRoute,
          'Reminder settings'),
    ],
    'Help': [
      FeatureItem('Help', Icons.help, AppRouter.helpRoute, 'Get help'),
      FeatureItem('Support', Icons.support_agent, AppRouter.supportRoute,
          'Contact support'),
      FeatureItem('Live Chat', Icons.chat_bubble_outline,
          AppRouter.liveChatRoute, 'Chat with support'),
      FeatureItem('About', Icons.info, AppRouter.aboutRoute, 'About FLAIRE'),
      FeatureItem('Privacy Policy', Icons.policy, AppRouter.privacyPolicyRoute,
          'Privacy policy'),
      FeatureItem('Terms of Service', Icons.description,
          AppRouter.termsOfServiceRoute, 'Terms of service'),
    ],
    'Advanced': [
      FeatureItem('Adaptive Settings', Icons.settings_suggest,
          '/adaptive-learning/settings', 'Configure adaptive mode'),
      FeatureItem('Global Search', Icons.search, AppRouter.searchRoute,
          'Search everything'),
      FeatureItem('Review Mistakes', Icons.refresh, AppRouter.reviewRoute,
          'Review errors'),
    ],
  };

  @override
  Widget build(BuildContext context) {
    final categories = ['All', ..._features.keys];
    final filteredFeatures = _getFilteredFeatures();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: AppTheme.gradientText(
          'All Features',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.dashboard, color: Colors.white),
            onPressed: () => Navigator.pop(context),
            tooltip: 'Back to Dashboard',
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            color: AppTheme.primaryColor,
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Search features...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(() => _searchQuery = ''),
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // Category Chips
          Container(
            height: 50,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];
                final isSelected = category == _selectedCategory;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() => _selectedCategory = category);
                    },
                    selectedColor: AppTheme.primaryColor,
                    checkmarkColor: Colors.white,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppTheme.textPrimary,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                );
              },
            ),
          ),

          // Features List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: filteredFeatures.length,
              itemBuilder: (context, index) {
                final category = filteredFeatures.keys.elementAt(index);
                final features = filteredFeatures[category]!;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Category Header
                    Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 8),
                      child: Row(
                        children: [
                          Icon(
                            _getCategoryIcon(category),
                            color: AppTheme.primaryColor,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            category,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  AppTheme.primaryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${features.length}',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Feature Cards
                    ...features.map((feature) => _buildFeatureCard(feature)),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard(FeatureItem feature) {
    return GestureDetector(
      onTap: () => AppRouter.pushNamed(context, feature.route),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _getFeatureColor(feature).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                feature.icon,
                color: _getFeatureColor(feature),
                size: 24,
              ),
            ),

            const SizedBox(width: 12),

            // Title & Description
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    feature.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    feature.description,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Arrow
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: AppTheme.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Map<String, List<FeatureItem>> _getFilteredFeatures() {
    var features = Map<String, List<FeatureItem>>.from(_features);

    // Filter by category
    if (_selectedCategory != 'All') {
      features = {_selectedCategory: features[_selectedCategory]!};
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      final filtered = <String, List<FeatureItem>>{};

      for (var entry in features.entries) {
        final matchingFeatures = entry.value.where((feature) {
          return feature.title.toLowerCase().contains(query) ||
              feature.description.toLowerCase().contains(query);
        }).toList();

        if (matchingFeatures.isNotEmpty) {
          filtered[entry.key] = matchingFeatures;
        }
      }
      return filtered;
    }

    return features;
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Study & Learning':
        return Icons.school;
      case 'AI Features':
        return Icons.auto_awesome;
      case 'Exams & Testing':
        return Icons.quiz;
      case 'Battle & Competition':
        return Icons.sports_esports;
      case 'Social & Groups':
        return Icons.people;
      case 'CEAT & Analytics':
        return Icons.analytics;
      case 'Gamification':
        return Icons.emoji_events;
      case 'Documents & Notes':
        return Icons.folder;
      case 'Audio & Accessibility':
        return Icons.hearing;
      case 'Offline & Mobile':
        return Icons.phone_android;
      case 'Settings & Account':
        return Icons.settings;
      case 'Help & Support':
        return Icons.help;
      case 'Advanced':
        return Icons.extension;
      default:
        return Icons.apps;
    }
  }

  Color _getFeatureColor(FeatureItem feature) {
    // Color based on icon type
    if (feature.icon == Icons.sports_esports) return const Color(0xFFFF5722);
    if (feature.icon == Icons.people) return const Color(0xFF9C27B0);
    if (feature.icon == Icons.auto_awesome) return AppTheme.accentColor;
    if (feature.icon == Icons.analytics) return AppTheme.primaryVariant;
    if (feature.icon == Icons.emoji_events) return const Color(0xFFFFB300);
    return AppTheme.primaryColor;
  }
}

class FeatureItem {
  final String title;
  final IconData icon;
  final String route;
  final String description;

  FeatureItem(this.title, this.icon, this.route, this.description);
}
