// ignore_for_file: duplicate_import
// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';

import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../providers/gradient_theme_provider.dart';
import 'live_chat_screen.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

import '../../widgets/universal/gradient_scaffold.dart';
class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'all';

  final List<String> _categories = [
    'all',
    'getting_started',
    'study_features',
    'battles',
    'groups',
    'account',
    'technical',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          'Help & Support',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.contact_support, color: Colors.white),
            onPressed: _contactSupport,
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search Bar
              AnimatedListCard(
                index: 0,
                child: _buildSearchBar(context),
              ),

              const SizedBox(height: 24),

              // Quick Help
              AnimatedListCard(
                index: 1,
                child: _buildQuickHelp(context),
              ),

              const SizedBox(height: 24),

              // FAQ Categories
              AnimatedListCard(
                index: 2,
                child: _buildFAQCategories(context),
              ),

              const SizedBox(height: 24),

              // FAQ Items
              AnimatedListCard(
                index: 3,
                child: _buildFAQItems(context),
              ),

              const SizedBox(height: 24),

              // Contact Support
              AnimatedListCard(
                index: 4,
                child: _buildContactSupport(context),
              ),

              const SizedBox(height: 24),

              // Resources
              AnimatedListCard(
                index: 5,
                child: _buildResources(context),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Search Help', style: ResponsiveTypography.headline2(context).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search for help topics...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() => _searchQuery = value);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickHelp(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Quick Help', style: ResponsiveTypography.headline2(context).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildQuickHelpChip(
                    context, 'Getting Started', Icons.play_arrow),
                _buildQuickHelpChip(context, 'Study Tips', Icons.lightbulb),
                _buildQuickHelpChip(
                    context, 'Battle Guide', Icons.sports_esports),
                _buildQuickHelpChip(context, 'Group Chat', Icons.group),
                _buildQuickHelpChip(
                    context, 'Account Settings', Icons.settings),
                _buildQuickHelpChip(context, 'Troubleshooting', Icons.build),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickHelpChip(
      BuildContext context, String label, IconData icon) {
    return ActionChip(
      label: Text(label),
      avatar: Icon(icon, size: 16),
      onPressed: () => _searchForTopic(label),
    );
  }

  Widget _buildFAQCategories(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'FAQ Categories',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _categories.map((category) {
                return FilterChip(
                  label: Text(category.replaceAll('_', ' ').toUpperCase()),
                  selected: _selectedCategory == category,
                  onSelected: (selected) {
                    setState(() {
                      _selectedCategory = selected ? category : 'all';
                    });
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFAQItems(BuildContext context) {
    final faqItems = _getFAQItems()
        .where((item) => _matchesSearch(item) && _matchesCategory(item))
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Frequently Asked Questions',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            if (faqItems.isEmpty) ...[
              Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.help_outline,
                      size: 64,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.3),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No FAQ items found',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.7),
                          ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              ...faqItems.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildFAQItem(context, item, index),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFAQItem(
      BuildContext context, Map<String, dynamic> item, int index) {
    return ExpansionTile(
      title: Text(
        item['question'],
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
      ),
      subtitle: Text(
        item['category'].replaceAll('_', ' ').toUpperCase(),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w500,
            ),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            item['answer'],
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
    )
        .animate()
        .fadeIn(duration: 600.ms, delay: (index * 100).ms)
        .slideX(begin: -0.3, end: 0, duration: 600.ms, delay: (index * 100).ms);
  }

  Widget _buildContactSupport(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Contact Support',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildContactOption(
              context,
              'Email Support',
              'Get help via email',
              Icons.email,
              () => _launchEmail(),
            ),
            _buildContactOption(
              context,
              'Live Chat',
              'Chat with our support team',
              Icons.chat,
              () => _launchLiveChat(),
            ),
            _buildContactOption(
              context,
              'Phone Support',
              'Call us for immediate help',
              Icons.phone,
              () => _launchPhone(),
            ),
            _buildContactOption(
              context,
              'Report Bug',
              'Report a bug or issue',
              Icons.bug_report,
              () => _reportBug(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactOption(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
      ),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.7),
            ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }

  Widget _buildResources(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Resources',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildResourceItem(
              context,
              'User Guide',
              'Complete guide to using Flaire',
              Icons.book,
              () => _launchUserGuide(),
            ),
            _buildResourceItem(
              context,
              'Video Tutorials',
              'Watch step-by-step tutorials',
              Icons.play_circle,
              () => _launchVideoTutorials(),
            ),
            _buildResourceItem(
              context,
              'Community Forum',
              'Connect with other users',
              Icons.forum,
              () => _launchCommunityForum(),
            ),
            _buildResourceItem(
              context,
              'Release Notes',
              'Latest updates and features',
              Icons.update,
              () => _launchReleaseNotes(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResourceItem(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap,
  ) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          color: Theme.of(context).colorScheme.secondary,
        ),
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
      ),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.7),
            ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }

  List<Map<String, dynamic>> _getFAQItems() {
    return [
      {
        'question': 'How do I get started with Flaire?',
        'answer':
            'To get started, create an account, complete the onboarding process, and upload your study materials. You can then start studying with flashcards, join battles, and connect with study groups.',
        'category': 'getting_started',
      },
      {
        'question': 'How do I create flashcards?',
        'answer':
            'Flashcards are automatically generated when you upload documents. You can also create them manually by going to the Study tab and selecting "Create Flashcards".',
        'category': 'study_features',
      },
      {
        'question': 'How do battles work?',
        'answer':
            'Battles are competitive study sessions where you compete against other users. You can join public battles or create private ones with friends. Points are awarded based on correct answers and speed.',
        'category': 'battles',
      },
      {
        'question': 'How do I join a study group?',
        'answer':
            'You can join study groups by going to the Groups tab, browsing available groups, and requesting to join. Group admins can approve or deny your request.',
        'category': 'groups',
      },
      {
        'question': 'How do I change my password?',
        'answer':
            'Go to Profile > Settings > Account Settings > Change Password. You\'ll need to enter your current password and then your new password.',
        'category': 'account',
      },
      {
        'question': 'The app is not loading properly. What should I do?',
        'answer':
            'Try closing and reopening the app, checking your internet connection, or restarting your device. If the problem persists, contact support.',
        'category': 'technical',
      },
      {
        'question': 'How do I enable notifications?',
        'answer':
            'Go to Profile > Settings > Notification Settings and toggle the notifications you want to receive. You can also adjust notification preferences in your device settings.',
        'category': 'account',
      },
      {
        'question': 'Can I study offline?',
        'answer':
            'Yes! Flaire supports offline study. Your study materials and progress are synced when you\'re back online.',
        'category': 'study_features',
      },
    ];
  }

  bool _matchesSearch(Map<String, dynamic> item) {
    if (_searchQuery.isEmpty) return true;
    return item['question']
            .toLowerCase()
            .contains(_searchQuery.toLowerCase()) ||
        item['answer'].toLowerCase().contains(_searchQuery.toLowerCase());
  }

  bool _matchesCategory(Map<String, dynamic> item) {
    if (_selectedCategory == 'all') return true;
    return item['category'] == _selectedCategory;
  }

  void _searchForTopic(String topic) {
    _searchController.text = topic;
    setState(() => _searchQuery = topic);
  }

  void _contactSupport() {
    _launchEmail();
  }

  Future<void> _launchEmail() async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: 'support@flaire.ai',
      query: 'subject=Support Request&body=Please describe your issue...',
    );

    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
    } else {
      if (!mounted) return;
      _showErrorSnackBar('Could not open email client');
    }
  }

  Future<void> _launchLiveChat() async {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const LiveChatScreen(),
      ),
    );
  }

  Future<void> _launchPhone() async {
    final Uri phoneUri = Uri(scheme: 'tel', path: '+1-800-FLAIRE-1');

    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    } else {
      if (!mounted) return;
      _showErrorSnackBar('Could not open phone app');
    }
  }

  void _reportBug() {
    _launchEmail();
  }

  Future<void> _launchUserGuide() async {
    final Uri url = Uri.parse('https://docs.flaire.ai/user-guide');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      _showErrorSnackBar('Could not open user guide');
    }
  }

  Future<void> _launchVideoTutorials() async {
    final Uri url = Uri.parse('https://www.youtube.com/@flaire-ai');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      _showErrorSnackBar('Could not open video tutorials');
    }
  }

  Future<void> _launchCommunityForum() async {
    final Uri url = Uri.parse('https://community.flaire.ai');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      _showErrorSnackBar('Could not open community forum');
    }
  }

  Future<void> _launchReleaseNotes() async {
    final Uri url = Uri.parse('https://docs.flaire.ai/release-notes');

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      _showErrorSnackBar('Could not open release notes');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}
