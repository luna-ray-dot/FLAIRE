// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:provider/provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';

import '../../widgets/animations/animated_card.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/animations/animated_button.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../utils/logger.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../utils/theme_helper.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../theme/app_theme.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/universal/gradient_scaffold.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  PackageInfo? _packageInfo;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPackageInfo();
  }

  Future<void> _loadPackageInfo() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      setState(() {
        _packageInfo = packageInfo;
        _isLoading = false;
      });
    } catch (e) {
      Logger.error('Error loading package info: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return GradientScaffold(
      appBar: AppBar(
        title: AppTheme.gradientText(
          'About Flaire',
          style: ResponsiveTypography.headline1(context),
        ),
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        centerTitle: true,
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // App Header
                    AnimatedListCard(
                      index: 0,
                      child: _buildAppHeader(context),
                    ),

                    const SizedBox(height: 24),

                    // App Information
                    AnimatedListCard(
                      index: 1,
                      child: _buildAppInformation(context),
                    ),

                    const SizedBox(height: 24),

                    // Features
                    AnimatedListCard(
                      index: 2,
                      child: _buildFeatures(context),
                    ),

                    const SizedBox(height: 24),

                    // Team
                    AnimatedListCard(
                      index: 3,
                      child: _buildTeam(context),
                    ),

                    const SizedBox(height: 24),

                    // Links
                    AnimatedListCard(
                      index: 4,
                      child: _buildLinks(context),
                    ),

                    const SizedBox(height: 24),

                    // Legal
                    AnimatedListCard(
                      index: 5,
                      child: _buildLegal(context),
                    ),

                    const SizedBox(height: 32),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildAppHeader(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // App Logo
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.3),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Icon(
                Icons.school,
                color: context.onPrimaryColor,
                size: 50,
              ),
            )
                .animate()
                .scale(duration: 600.ms, curve: Curves.elasticOut)
                .fadeIn(duration: 400.ms),

            const SizedBox(height: 24),

            // App Name and Version
            Text(
              'Flaire',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            )
                .animate()
                .fadeIn(duration: 600.ms, delay: 200.ms)
                .slideY(begin: 0.3, end: 0, duration: 600.ms, delay: 200.ms),

            const SizedBox(height: 8),

            Text(
              'Version ${_packageInfo?.version ?? '1.0.0'} (${_packageInfo?.buildNumber ?? '1'})',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
            )
                .animate()
                .fadeIn(duration: 600.ms, delay: 300.ms)
                .slideY(begin: 0.3, end: 0, duration: 600.ms, delay: 300.ms),

            const SizedBox(height: 16),

            Text(
              'Your AI-Powered Study Companion',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
              textAlign: TextAlign.center,
            )
                .animate()
                .fadeIn(duration: 600.ms, delay: 400.ms)
                .slideY(begin: 0.3, end: 0, duration: 600.ms, delay: 400.ms),
          ],
        ),
      ),
    );
  }

  Widget _buildAppInformation(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'App Information',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildInfoItem(
              context,
              'Version',
              _packageInfo?.version ?? '1.0.0',
              Icons.info,
            ),
            _buildInfoItem(
              context,
              'Build Number',
              _packageInfo?.buildNumber ?? '1',
              Icons.build,
            ),
            _buildInfoItem(
              context,
              'Package Name',
              _packageInfo?.packageName ?? 'com.flaire.study',
              Icons.inventory,
            ),
            _buildInfoItem(
              context,
              'Install Date',
              'January 2024',
              Icons.install_mobile,
            ),
            _buildInfoItem(
              context,
              'Last Updated',
              'January 2024',
              Icons.update,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(
      BuildContext context, String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(
            icon,
            color: Theme.of(context).colorScheme.primary,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatures(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Key Features',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildFeatureItem(
              context,
              'AI-Powered Learning',
              'Personalized study recommendations and adaptive learning',
              Icons.psychology,
            ),
            _buildFeatureItem(
              context,
              'Smart Flashcards',
              'Spaced repetition algorithm for effective memorization',
              Icons.quiz,
            ),
            _buildFeatureItem(
              context,
              'Study Battles',
              'Compete with friends in real-time study challenges',
              Icons.sports_esports,
            ),
            _buildFeatureItem(
              context,
              'Group Study',
              'Collaborate with study groups and share materials',
              Icons.group,
            ),
            _buildFeatureItem(
              context,
              'Document Processing',
              'Upload and process study materials with OCR',
              Icons.document_scanner,
            ),
            _buildFeatureItem(
              context,
              'Progress Tracking',
              'Monitor your learning progress and achievements',
              Icons.trending_up,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureItem(
      BuildContext context, String title, String description, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color:
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: Theme.of(context).colorScheme.primary,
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
                        fontWeight: FontWeight.w600,
                      ),
                ),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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

  Widget _buildTeam(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Development Team',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              'Flaire is developed by a passionate team of educators, developers, and AI researchers who believe in the power of technology to transform learning.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
            ),
            const SizedBox(height: 16),
            AnimatedButton(
              text: 'Meet the Team',
              onPressed: () => _launchTeamPage(),
              icon: Icons.people,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLinks(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Connect With Us',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildLinkItem(
              context,
              'Website',
              'Visit our official website',
              Icons.web,
              () => _launchWebsite(),
            ),
            _buildLinkItem(
              context,
              'GitHub',
              'View source code and contribute',
              Icons.code,
              () => _launchGitHub(),
            ),
            _buildLinkItem(
              context,
              'Twitter',
              'Follow us for updates',
              Icons.alternate_email,
              () => _launchTwitter(),
            ),
            _buildLinkItem(
              context,
              'Discord',
              'Join our community',
              Icons.chat,
              () => _launchDiscord(),
            ),
            _buildLinkItem(
              context,
              'Email Support',
              'Get help and support',
              Icons.email,
              () => _launchEmail(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLinkItem(BuildContext context, String title, String subtitle,
      IconData icon, VoidCallback onTap) {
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

  Widget _buildLegal(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Legal',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildLegalItem(
              context,
              'Terms of Service',
              'Read our terms and conditions',
              Icons.description,
              () => _launchTermsOfService(),
            ),
            _buildLegalItem(
              context,
              'Privacy Policy',
              'Learn how we protect your data',
              Icons.privacy_tip,
              () => _launchPrivacyPolicy(),
            ),
            _buildLegalItem(
              context,
              'Open Source Licenses',
              'View third-party licenses',
              Icons.article,
              () => _showOpenSourceLicenses(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegalItem(BuildContext context, String title, String subtitle,
      IconData icon, VoidCallback onTap) {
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

  // Launch methods
  Future<void> _launchWebsite() async {
    const url = 'https://flaire.com';
    await _launchUrl(url);
  }

  Future<void> _launchGitHub() async {
    const url = 'https://github.com/flaire/flaire';
    await _launchUrl(url);
  }

  Future<void> _launchTwitter() async {
    const url = 'https://twitter.com/flaire_app';
    await _launchUrl(url);
  }

  Future<void> _launchDiscord() async {
    const url = 'https://discord.gg/flaire';
    await _launchUrl(url);
  }

  Future<void> _launchEmail() async {
    const url = 'mailto:support@flaire.com?subject=Support Request';
    await _launchUrl(url);
  }

  Future<void> _launchTeamPage() async {
    const url = 'https://flaire.com/team';
    await _launchUrl(url);
  }

  Future<void> _launchTermsOfService() async {
    const url = 'https://flaire.com/terms';
    await _launchUrl(url);
  }

  Future<void> _launchPrivacyPolicy() async {
    const url = 'https://flaire.com/privacy';
    await _launchUrl(url);
  }

  Future<void> _launchUrl(String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (!mounted) return;
        _showErrorSnackBar('Could not open $url');
      }
    } catch (e) {
      Logger.error('Error launching URL: $e');
      if (!mounted) return;
      _showErrorSnackBar('Error opening link');
    }
  }

  void _showOpenSourceLicenses(BuildContext context) {
    showLicensePage(
      context: context,
      applicationName: 'Flaire',
      applicationVersion: _packageInfo?.version ?? '1.0.0',
      applicationIcon: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primary,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          Icons.school,
          color: context.onPrimaryColor,
          size: 24,
        ),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
