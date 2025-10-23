// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../providers/battle_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/logger.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class BattleInvitesScreen extends StatefulWidget {
  const BattleInvitesScreen({super.key});

  @override
  State<BattleInvitesScreen> createState() => _BattleInvitesScreenState();
}

class _BattleInvitesScreenState extends State<BattleInvitesScreen> {
  bool _allowInvites = true;
  bool _allowFromFriends = true;
  bool _allowFromStrangers = false;
  bool _allowFromGroups = true;
  bool _notifyOnInvite = true;
  bool _autoAcceptFromFriends = false;
  String _inviteFilter = 'All';
  bool _isLoading = false;

  final List<String> _filterOptions = [
    'All',
    'Friends Only',
    'Groups Only',
    'None',
  ];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final battleProvider =
          Provider.of<BattleProvider>(context, listen: false);

      if (authProvider.user == null) return;

      final settings =
          await battleProvider.getBattleInviteSettings(authProvider.user!.id);

      if (mounted) {
        setState(() {
          _allowInvites = settings['allowInvites'] ?? true;
          _allowFromFriends = settings['allowFromFriends'] ?? true;
          _allowFromStrangers = settings['allowFromStrangers'] ?? false;
          _allowFromGroups = settings['allowFromGroups'] ?? true;
          _notifyOnInvite = settings['notifyOnInvite'] ?? true;
          _autoAcceptFromFriends = settings['autoAcceptFromFriends'] ?? false;
          _inviteFilter = settings['inviteFilter'] ?? 'All';
        });
      }
    } catch (e) {
      Logger.error('Error loading battle invite settings: $e');
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final battleProvider =
          Provider.of<BattleProvider>(context, listen: false);
      final messenger = ScaffoldMessenger.of(context);

      if (authProvider.user == null) return;

      final settings = {
        'allowInvites': _allowInvites,
        'allowFromFriends': _allowFromFriends,
        'allowFromStrangers': _allowFromStrangers,
        'allowFromGroups': _allowFromGroups,
        'notifyOnInvite': _notifyOnInvite,
        'autoAcceptFromFriends': _autoAcceptFromFriends,
        'inviteFilter': _inviteFilter,
      };

      await battleProvider.updateBattleInviteSettings(
          authProvider.user!.id, settings);

      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Battle invite settings saved successfully!')
        ),
      );
    } catch (e) {
      Logger.error('Error saving battle invite settings: $e');
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.showSnackBar(
        SnackBar(
          content: Text('Error saving settings: ${e.toString()}')
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Battle Invites',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveSettings,
            child: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Text('Save'),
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
              // Header
              Text(
                'Battle Invite Settings',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              )
                  .animate()
                  .fadeIn(duration: 600.ms)
                  .slideY(begin: -0.3, end: 0, duration: 600.ms),

              const SizedBox(height: 8),

              Text(
                'Control who can send you battle invites and how you receive them.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                    ),
              )
                  .animate()
                  .fadeIn(duration: 600.ms, delay: 200.ms)
                  .slideY(begin: -0.3, end: 0, duration: 600.ms, delay: 200.ms),

              const SizedBox(height: 32),

              // Allow Invites
              AnimatedCard(
                child: SwitchListTile(
                  title: const Text('Allow Battle Invites'),
                  subtitle:
                      const Text('Receive battle invitations from other users'),
                  value: _allowInvites,
                  onChanged: (value) {
                    setState(() {
                      _allowInvites = value;
                    });
                  },
                  secondary: const Icon(Icons.sports_esports),
                ),
              )
                  .animate()
                  .fadeIn(duration: 600.ms, delay: 400.ms)
                  .slideX(begin: -0.3, end: 0, duration: 600.ms, delay: 400.ms),

              if (_allowInvites) ...[
                const SizedBox(height: 16),

                // Invite Sources
                AnimatedCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'Invite Sources',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ),
                      SwitchListTile(
                        title: const Text('From Friends'),
                        subtitle:
                            const Text('Accept invites from your friends'),
                        value: _allowFromFriends,
                        onChanged: (value) {
                          setState(() {
                            _allowFromFriends = value;
                          });
                        },
                        secondary: const Icon(Icons.people),
                      ),
                      SwitchListTile(
                        title: const Text('From Strangers'),
                        subtitle: const Text(
                            'Accept invites from users you don\'t know'),
                        value: _allowFromStrangers,
                        onChanged: (value) {
                          setState(() {
                            _allowFromStrangers = value;
                          });
                        },
                        secondary: const Icon(Icons.person_add),
                      ),
                      SwitchListTile(
                        title: const Text('From Groups'),
                        subtitle:
                            const Text('Accept invites from study groups'),
                        value: _allowFromGroups,
                        onChanged: (value) {
                          setState(() {
                            _allowFromGroups = value;
                          });
                        },
                        secondary: const Icon(Icons.group),
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 600.ms, delay: 500.ms).slideX(
                    begin: -0.3, end: 0, duration: 600.ms, delay: 500.ms),

                const SizedBox(height: 16),

                // Notifications
                AnimatedCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'Notifications',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ),
                      SwitchListTile(
                        title: const Text('Notify on Invite'),
                        subtitle: const Text(
                            'Get notified when you receive a battle invite'),
                        value: _notifyOnInvite,
                        onChanged: (value) {
                          setState(() {
                            _notifyOnInvite = value;
                          });
                        },
                        secondary: const Icon(Icons.notifications),
                      ),
                      SwitchListTile(
                        title: const Text('Auto-Accept from Friends'),
                        subtitle: const Text(
                            'Automatically accept invites from friends'),
                        value: _autoAcceptFromFriends,
                        onChanged: (value) {
                          setState(() {
                            _autoAcceptFromFriends = value;
                          });
                        },
                        secondary: const Icon(Icons.auto_awesome),
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 600.ms, delay: 600.ms).slideX(
                    begin: -0.3, end: 0, duration: 600.ms, delay: 600.ms),

                const SizedBox(height: 16),

                // Filter
                AnimatedCard(
                  child: DropdownButtonFormField<String>(
                    initialValue: _inviteFilter,
                    decoration: const InputDecoration(
                      labelText: 'Invite Filter',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.filter_list),
                    ),
                    items: _filterOptions.map((filter) {
                      return DropdownMenuItem(
                        value: filter,
                        child: Text(filter),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _inviteFilter = value!;
                      });
                    },
                  ),
                ).animate().fadeIn(duration: 600.ms, delay: 700.ms).slideX(
                    begin: -0.3, end: 0, duration: 600.ms, delay: 700.ms),
              ],

              const SizedBox(height: 32),

              // Info Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.info,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Battle Invite Tips',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '• Battle invites help you find study partners\n'
                      '• You can always decline an invite\n'
                      '• Friends can send you invites even if strangers can\'t\n'
                      '• Group invites are great for team study sessions',
                      style: TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              )
                  .animate()
                  .fadeIn(duration: 600.ms, delay: 800.ms)
                  .slideY(begin: 0.3, end: 0, duration: 600.ms, delay: 800.ms),
            ],
          ),
        ),
      ),
    );
  }
}
