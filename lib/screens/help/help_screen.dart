// ignore_for_file: duplicate_import
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import 'support_screen.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../navigation/app_router.dart';
import '../../l10n/app_localizations.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppTheme.backgroundColor,
          appBar: AppBar(
            title: Text(
              l10n?.helpAndSupport ?? 'Help & Support',
              style: glassTextStyle(
                ResponsiveTypography.headline1(context),
                color: Colors.white,
              ),
            ),
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            backgroundColor: AppTheme.primaryColor,
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white.withValues(alpha: 0.7),
              tabs: [
                Tab(text: l10n?.faq ?? 'FAQ'),
                Tab(text: l10n?.guides ?? 'Guides'),
                Tab(text: l10n?.contact ?? 'Contact'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildFAQTab(l10n),
              _buildGuidesTab(l10n),
              _buildContactTab(l10n),
            ],
          ),
        ),
        // Glassmorphic Bottom Navigation
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassmorphicBottomNav(
            currentRoute: AppRouter.helpRoute,
          ),
        ),
      ],
    );
  }

  Widget _buildFAQTab(AppLocalizations? l10n) {
    final faqs = [
      {
        'question': 'How do I create flashcards?',
        'answer':
            'You can create flashcards by uploading documents or using the quick flashcard creator. The AI will automatically generate flashcards from your content.',
      },
      {
        'question': 'How does the spaced repetition work?',
        'answer':
            'Our app uses the SM-2 algorithm to schedule your review sessions. Cards you find difficult will appear more frequently until you master them.',
      },
      {
        'question': 'Can I study offline?',
        'answer':
            'Yes! Flaire supports offline study. Your progress will sync when you\'re back online.',
      },
      {
        'question': 'How do battles work?',
        'answer':
            'Battles are 1v1 competitive study sessions. You and another player answer questions in real-time to see who scores higher.',
      },
      {
        'question': 'How do I join study groups?',
        'answer':
            'Go to the Groups section and either join existing groups or create your own. You can invite friends and collaborate on study materials.',
      },
      {
        'question': 'What subjects are supported?',
        'answer':
            'Flaire supports all academic subjects including Mathematics, Science, Languages, History, and more. The AI adapts to any subject matter.',
      },
    ];

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 116),
      itemCount: faqs.length,
      itemBuilder: (context, index) {
        final faq = faqs[index];
        return AnimatedCard(
          child: _buildFAQCard(faq, index),
        ).animate().fadeIn(delay: Duration(milliseconds: index * 100));
      },
    );
  }

  Widget _buildFAQCard(Map<String, String> faq, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: ExpansionTile(
          title: Text(
            faq['question']!,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                faq['answer']!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuidesTab(AppLocalizations? l10n) {
    final guides = [
      {
        'title': 'Getting Started',
        'description': 'Learn the basics of using Flaire',
        'icon': Icons.play_circle_outline,
        'color': AppTheme.primaryColor,
      },
      {
        'title': 'Creating Study Materials',
        'description': 'How to upload and process documents',
        'icon': Icons.upload_file,
        'color': AppTheme.secondaryColor,
      },
      {
        'title': 'Study Sessions',
        'description': 'Mastering flashcards and spaced repetition',
        'icon': Icons.school,
        'color': AppTheme.accentColor,
      },
      {
        'title': 'Battles & Competition',
        'description': 'How to participate in study battles',
        'icon': Icons.sports_esports,
        'color': AppTheme.warningColor,
      },
      {
        'title': 'Study Groups',
        'description': 'Collaborating with friends and classmates',
        'icon': Icons.people,
        'color': AppTheme.infoColor,
      },
      {
        'title': 'AI Tutor',
        'description': 'Getting help from your AI study assistant',
        'icon': Icons.smart_toy,
        'color': AppTheme.successColor,
      },
    ];

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 116),
      itemCount: guides.length,
      itemBuilder: (context, index) {
        final guide = guides[index];
        return AnimatedCard(
          child: _buildGuideCard(guide, index),
        ).animate().fadeIn(delay: Duration(milliseconds: index * 100));
      },
    );
  }

  Widget _buildGuideCard(Map<String, dynamic> guide, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: ListTile(
          leading: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: guide['color'].withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(25),
            ),
            child: Icon(
              guide['icon'],
              color: guide['color'],
              size: 24,
            ),
          ),
          title: Text(
            guide['title'],
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          subtitle: Text(
            guide['description'],
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _showGuideDetails(guide),
        ),
      ),
    );
  }

  Widget _buildContactTab(AppLocalizations? l10n) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 116),
      child: Column(
        children: [
          // Contact Options
          AnimatedCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n?.getInTouch ?? 'Get in Touch',
                    style: ResponsiveTypography.headline2(context)
                        .copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  _buildContactOption(
                    l10n?.emailSupport ?? 'Email Support',
                    'support@flaire.com',
                    'Get help via email',
                    Icons.email,
                    AppTheme.primaryColor,
                    () => _openEmail(),
                  ),
                  const SizedBox(height: 12),
                  _buildContactOption(
                    l10n?.liveChat ?? 'Live Chat',
                    'Available 24/7',
                    'Chat with our support team',
                    Icons.chat,
                    AppTheme.successColor,
                    () => _openLiveChat(),
                  ),
                  const SizedBox(height: 12),
                  _buildContactOption(
                    l10n?.communityForum ?? 'Community Forum',
                    'Ask the community',
                    'Get help from other users',
                    Icons.forum,
                    AppTheme.accentColor,
                    () => _openForum(),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Quick Actions
          AnimatedCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n?.quickActions ?? 'Quick Actions',
                    style: ResponsiveTypography.headline2(context)
                        .copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SupportScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.support_agent),
                      label: Text(
                          l10n?.submitSupportTicket ?? 'Submit Support Ticket'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _rateApp,
                      icon: const Icon(Icons.star),
                      label: Text(l10n?.rateFlaire ?? 'Rate Flaire'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: AppTheme.primaryColor),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // App Info
          AnimatedCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n?.appInformation ?? 'App Information',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 16),
                  _buildInfoRow('Version', '1.0.0'),
                  _buildInfoRow('Build', '2024.01.15'),
                  _buildInfoRow('Platform', 'Flutter'),
                  _buildInfoRow('Last Updated', 'January 15, 2024'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactOption(
    String title,
    String subtitle,
    String description,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                icon,
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  Text(
                    description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.7),
                        ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }

  void _showGuideDetails(Map<String, dynamic> guide) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _GuideDetailScreen(guide: guide),
      ),
    );
  }

  void _openEmail() {
    // Copy email to clipboard and show instructions
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Email copied to clipboard: support@flaire.com'),
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _openLiveChat() {
    // Navigate to chat screen or show chat dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Live Chat'),
        content: const Text(
            'Live chat feature will be available soon. For now, please use email support.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _openForum() {
    // Show forum information
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Community Forum'),
        content: const Text(
            'Join our community forum at forum.flaire.com to get help from other users and share your experiences.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _rateApp() {
    // Show rating dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rate Flaire'),
        content: const Text(
            'We would love to hear your feedback! Please rate us on the app store.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Maybe Later'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Thank you for your support!')),
              );
            },
            child: const Text('Rate Now'),
          ),
        ],
      ),
    );
  }
}

class _GuideDetailScreen extends StatelessWidget {
  const _GuideDetailScreen({required this.guide});
  final Map<String, dynamic> guide;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
          title: Text(
            guide['title'],
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!,
              color: Colors.white,
            ),
          ),
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
          backgroundColor: AppTheme.primaryColor),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: guide['color'].withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: guide['color'].withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: guide['color'].withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Icon(
                      guide['icon'],
                      color: guide['color'],
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Frosted info banner (uses dart:ui ImageFilter.blur)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.24),
                                ),
                              ),
                              child: Text(
                                'Track your progress and explore features.',
                                style: glassTextStyle(
                                  ResponsiveTypography.body1(context),
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        Text(
                          guide['title'],
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: guide['color'],
                                  ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          guide['description'],
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.7),
                                  ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Guide Content
            _buildGuideContent(context),
          ],
        ),
      ),
    );
  }

  Widget _buildGuideContent(BuildContext context) {
    switch (guide['title']) {
      case 'Getting Started':
        return _buildGettingStartedContent(context);
      case 'Creating Study Materials':
        return _buildStudyMaterialsContent(context);
      case 'Study Sessions':
        return _buildStudySessionsContent(context);
      case 'Battles & Competition':
        return _buildBattlesContent(context);
      case 'Study Groups':
        return _buildStudyGroupsContent(context);
      case 'AI Tutor':
        return _buildAITutorContent(context);
      default:
        return _buildDefaultContent(context);
    }
  }

  Widget _buildGettingStartedContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'Welcome to Flaire!'),
        _buildSectionText(context,
            'Flaire is your AI-powered study companion designed to make learning more effective and engaging.'),
        _buildSectionTitle(context, 'First Steps'),
        _buildStepItem(
            context, '1', 'Create your account and complete the setup'),
        _buildStepItem(context, '2',
            'Upload your first study material (PDF, image, or text)'),
        _buildStepItem(
            context, '3', 'Let AI generate flashcards from your content'),
        _buildStepItem(context, '4', 'Start your first study session'),
        _buildSectionTitle(context, 'Key Features'),
        _buildFeatureItem(context, 'AI-Powered Flashcards',
            'Automatically generated from your materials'),
        _buildFeatureItem(context, 'Spaced Repetition',
            'Optimized review schedule for better retention'),
        _buildFeatureItem(
            context, 'Study Battles', 'Compete with friends in real-time'),
        _buildFeatureItem(
            context, 'AI Tutor', 'Get instant help and explanations'),
      ],
    );
  }

  Widget _buildStudyMaterialsContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'Supported Formats'),
        _buildSectionText(context,
            'Flaire supports various file formats for creating study materials:'),
        _buildFeatureItem(
            context, 'PDF Documents', 'Upload PDFs for text extraction'),
        _buildFeatureItem(
            context, 'Images', 'Photos of notes, textbooks, or whiteboards'),
        _buildFeatureItem(
            context, 'Text Files', 'Direct text input or file upload'),
        _buildSectionTitle(context, 'Upload Process'),
        _buildStepItem(context, '1', 'Go to the Study Materials section'),
        _buildStepItem(context, '2', 'Tap the + button to add new material'),
        _buildStepItem(context, '3', 'Select your file or take a photo'),
        _buildStepItem(
            context, '4', 'Wait for AI processing (usually 10-30 seconds)'),
        _buildStepItem(context, '5', 'Review and edit generated flashcards'),
        _buildSectionTitle(context, 'Tips for Best Results'),
        _buildSectionText(context,
            '• Ensure good lighting when taking photos\n• Use clear, readable text\n• Organize materials by subject or topic\n• Review AI-generated content for accuracy'),
      ],
    );
  }

  Widget _buildStudySessionsContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'How Spaced Repetition Works'),
        _buildSectionText(context,
            'Flaire uses the scientifically-proven spaced repetition algorithm to optimize your learning:'),
        _buildFeatureItem(
            context, 'Easy Cards', 'Reviewed less frequently (1-7 days)'),
        _buildFeatureItem(
            context, 'Medium Cards', 'Reviewed moderately (1-3 days)'),
        _buildFeatureItem(
            context, 'Hard Cards', 'Reviewed more frequently (same day)'),
        _buildSectionTitle(context, 'Study Session Types'),
        _buildFeatureItem(
            context, 'Quick Review', '5-10 minutes, perfect for breaks'),
        _buildFeatureItem(
            context, 'Focused Study', '20-30 minutes, deep learning'),
        _buildFeatureItem(
            context, 'Marathon', '45+ minutes, comprehensive review'),
        _buildSectionTitle(context, 'Study Tips'),
        _buildSectionText(context,
            '• Study in a quiet environment\n• Take breaks every 25-30 minutes\n• Review difficult cards multiple times\n• Use hints when stuck, but try to remember first'),
      ],
    );
  }

  Widget _buildBattlesContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'What are Study Battles?'),
        _buildSectionText(context,
            'Study battles are competitive learning sessions where you face off against other students in real-time.'),
        _buildSectionTitle(context, 'Battle Types'),
        _buildFeatureItem(
            context, 'Quick Battle', 'Upload new material for one-time use'),
        _buildFeatureItem(
            context, 'Library Battle', 'Use your covered study materials'),
        _buildFeatureItem(
            context, 'Tournament', 'Multi-round competitions with brackets'),
        _buildSectionTitle(context, 'How to Join a Battle'),
        _buildStepItem(context, '1', 'Go to the Battle section'),
        _buildStepItem(context, '2', 'Choose "Join Battle" or "Create Battle"'),
        _buildStepItem(
            context, '3', 'Enter battle code or browse public battles'),
        _buildStepItem(context, '4', 'Wait in the lobby for other players'),
        _buildStepItem(context, '5',
            'Answer questions as fast and accurately as possible'),
        _buildSectionTitle(context, 'Battle Features'),
        _buildFeatureItem(
            context, 'Real-time Leaderboard', 'See rankings during the battle'),
        _buildFeatureItem(
            context, 'Lifelines', 'Use hints and skips strategically'),
        _buildFeatureItem(
            context, 'XP Rewards', 'Earn experience points for performance'),
      ],
    );
  }

  Widget _buildStudyGroupsContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'Creating Study Groups'),
        _buildSectionText(context,
            'Study groups allow you to collaborate with classmates and friends on shared materials.'),
        _buildSectionTitle(context, 'Group Features'),
        _buildFeatureItem(
            context, 'Shared Materials', 'Upload and share study resources'),
        _buildFeatureItem(
            context, 'Group Chat', 'Discuss topics and ask questions'),
        _buildFeatureItem(
            context, 'Group Battles', 'Compete within your group'),
        _buildFeatureItem(
            context, 'Progress Tracking', 'See group study statistics'),
        _buildSectionTitle(context, 'How to Create a Group'),
        _buildStepItem(context, '1', 'Go to the Groups section'),
        _buildStepItem(context, '2', 'Tap "Create Group"'),
        _buildStepItem(
            context, '3', 'Set group name, description, and privacy'),
        _buildStepItem(context, '4', 'Invite friends via code or email'),
        _buildStepItem(
            context, '5', 'Start sharing materials and studying together'),
        _buildSectionTitle(context, 'Group Management'),
        _buildSectionText(context,
            '• Set group rules and guidelines\n• Assign moderators for large groups\n• Use polls for group decisions\n• Archive old materials to keep things organized'),
      ],
    );
  }

  Widget _buildAITutorContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'Your AI Study Assistant'),
        _buildSectionText(context,
            'The AI Tutor is your personal study companion, available 24/7 to help with any subject.'),
        _buildSectionTitle(context, 'AI Tutor Features'),
        _buildFeatureItem(context, 'Question Generation',
            'Create practice questions from your materials'),
        _buildFeatureItem(context, 'Explanations',
            'Get detailed explanations for complex topics'),
        _buildFeatureItem(
            context, 'Problem Solving', 'Step-by-step solutions to problems'),
        _buildFeatureItem(
            context, 'Image Analysis', 'Upload images for content analysis'),
        _buildSectionTitle(context, 'How to Use AI Tutor'),
        _buildStepItem(context, '1', 'Go to the AI Tutor section'),
        _buildStepItem(context, '2', 'Choose your interaction type'),
        _buildStepItem(context, '3', 'Upload content or ask questions'),
        _buildStepItem(context, '4', 'Review AI responses and explanations'),
        _buildStepItem(context, '5', 'Save helpful responses for later review'),
        _buildSectionTitle(context, 'Tips for Better AI Help'),
        _buildSectionText(context,
            '• Be specific with your questions\n• Provide context and background\n• Ask for step-by-step explanations\n• Use the feedback system to improve responses'),
      ],
    );
  }

  Widget _buildDefaultContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'Guide Content'),
        _buildSectionText(context,
            'Detailed guide content for ${guide['title']} will be available soon.'),
        _buildSectionText(context,
            'For now, you can explore the app features and contact support if you need specific help.'),
      ],
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: guide['color'],
            ),
      ),
    );
  }

  Widget _buildSectionText(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              height: 1.5,
            ),
      ),
    );
  }

  Widget _buildStepItem(BuildContext context, String number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: guide['color'],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.4,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureItem(
      BuildContext context, String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check_circle,
            color: guide['color'],
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
