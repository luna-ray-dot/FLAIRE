// ignore_for_file: duplicate_import
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/enhanced_gamification_service.dart';
import '../../models/gamification.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../widgets/ui/error_widget.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class GuildSystemScreen extends StatefulWidget {
  const GuildSystemScreen({super.key});

  @override
  State<GuildSystemScreen> createState() => _GuildSystemScreenState();
}

class _GuildSystemScreenState extends State<GuildSystemScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'all';
  bool _showMyGuilds = false;

  @override
  void initState() {
    super.initState();
    _loadGuilds();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadGuilds() async {
    final service = context.read<EnhancedGamificationService>();
    await service.getGuilds();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Guild System',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showCreateGuildDialog,
          ),
        ],
      ),
      body: Column(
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

          _buildSearchAndFilters(),
          Expanded(
            child: Consumer<EnhancedGamificationService>(
              builder: (context, service, child) {
                if (service.isLoading) {
                  return const LoadingWidget();
                }

                if (service.hasError) {
                  return ErrorDisplay(
                    message: service.errorMessage ?? 'Failed to load guilds',
                    onRetry: _loadGuilds,
                  );
                }

                final guilds = _filterGuilds(service.guilds);

                if (guilds.isEmpty) {
                  return _buildEmptyState();
                }

                return RefreshIndicator(
                  onRefresh: _loadGuilds,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: guilds.length,
                    itemBuilder: (context, index) {
                      final guild = guilds[index];
                      return _buildGuildCard(guild);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search guilds...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
            onChanged: (value) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedFilter,
                  decoration: const InputDecoration(
                    labelText: 'Filter',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All Guilds')),
                    DropdownMenuItem(
                        value: 'academic', child: Text('Academic')),
                    DropdownMenuItem(
                        value: 'competitive', child: Text('Competitive')),
                    DropdownMenuItem(value: 'casual', child: Text('Casual')),
                    DropdownMenuItem(
                        value: 'study', child: Text('Study Focused')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedFilter = value ?? 'all';
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              SwitchListTile(
                title: const Text('My Guilds'),
                value: _showMyGuilds,
                onChanged: (value) {
                  setState(() {
                    _showMyGuilds = value;
                  });
                },
                contentPadding: EdgeInsets.zero,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.groups_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Guilds Found',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create your first guild or join an existing one to start collaborating',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[500],
                ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showCreateGuildDialog,
            icon: const Icon(Icons.add),
            label: const Text('Create Guild'),
          ),
        ],
      ),
    );
  }

  Widget _buildGuildCard(Guild guild) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _openGuild(guild),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: _getGuildColor(guild.type).withValues(alpha: 0.1),
                    ),
                    child: Icon(
                      _getGuildIcon(guild.type),
                      size: 30,
                      color: _getGuildColor(guild.type),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          guild.name,
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        Text(
                          guild.description,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Colors.grey[600],
                                  ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _getGuildColor(guild.type).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      guild.type.toUpperCase(),
                      style: TextStyle(
                        color: _getGuildColor(guild.type),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Guild stats
              Row(
                children: [
                  _buildGuildStat(
                    'Members',
                    '${guild.memberCount}/${guild.maxMembers}',
                    Icons.people,
                  ),
                  const SizedBox(width: 16),
                  _buildGuildStat(
                    'Level',
                    guild.level.toString(),
                    Icons.star,
                    Colors.amber,
                  ),
                  const SizedBox(width: 16),
                  _buildGuildStat(
                    'XP',
                    guild.totalXP.toString(),
                    Icons.trending_up,
                    Colors.green,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Guild activities
              if (guild.recentActivities.isNotEmpty) ...[
                Text(
                  'Recent Activities',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                ...guild.recentActivities.take(3).map((activity) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Icon(
                            _getActivityIcon(activity.type),
                            size: 16,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              activity.description,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: Colors.grey[600],
                                  ),
                            ),
                          ),
                          Text(
                            _formatTimeAgo(activity.timestamp),
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Colors.grey[500],
                                    ),
                          ),
                        ],
                      ),
                    )),
              ],

              const SizedBox(height: 16),

              // Action buttons
              Row(
                children: [
                  if (guild.isMember) ...[
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _leaveGuild(guild),
                        icon: const Icon(Icons.exit_to_app),
                        label: const Text('Leave'),
                        style: ElevatedButton.styleFrom(
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _openGuild(guild),
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('Open'),
                      ),
                    ),
                  ] else if (guild.isInvited) ...[
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _acceptInvite(guild),
                        icon: const Icon(Icons.check),
                        label: const Text('Accept'),
                        style: ElevatedButton.styleFrom(
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _declineInvite(guild),
                        icon: const Icon(Icons.close),
                        label: const Text('Decline'),
                        style: ElevatedButton.styleFrom(
                        ),
                      ),
                    ),
                  ] else ...[
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _requestJoin(guild),
                        icon: const Icon(Icons.person_add),
                        label: const Text('Request Join'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _openGuild(guild),
                        icon: const Icon(Icons.info),
                        label: const Text('Info'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGuildStat(String label, String value, IconData icon,
      [Color? color]) {
    return Expanded(
      child: Column(
        children: [
          Icon(
            icon,
            size: 20,
            color: color ?? Colors.grey[600],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey[600],
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _showCreateGuildDialog() {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    String type = 'academic';
    int maxMembers = 50;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Guild'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Guild Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: type,
                decoration: const InputDecoration(
                  labelText: 'Guild Type',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'academic', child: Text('Academic')),
                  DropdownMenuItem(
                      value: 'competitive', child: Text('Competitive')),
                  DropdownMenuItem(value: 'casual', child: Text('Casual')),
                  DropdownMenuItem(
                      value: 'study', child: Text('Study Focused')),
                ],
                onChanged: (value) {
                  type = value ?? 'academic';
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('Max Members: '),
                  Expanded(
                    child: Slider(
                      value: maxMembers.toDouble(),
                      min: 10,
                      max: 100,
                      divisions: 9,
                      label: maxMembers.toString(),
                      onChanged: (value) {
                        setState(() {
                          maxMembers = value.round();
                        });
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => _createGuild(
              nameController.text.trim(),
              descriptionController.text.trim(),
              type,
              maxMembers,
            ),
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  Future<void> _createGuild(
      String name, String description, String type, int maxMembers) async {
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a guild name')),
      );
      return;
    }

    final service = context.read<EnhancedGamificationService>();

    try {
      await service.createGuild(
        name: name,
        description: description,
        type: type,
        maxMembers: maxMembers,
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Guild created successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create guild: $e')),
        );
      }
    }
  }

  Future<void> _requestJoin(Guild guild) async {
    final service = context.read<EnhancedGamificationService>();

    try {
      await service.requestJoinGuild(guild.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Join request sent to ${guild.name}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send join request: $e')),
        );
      }
    }
  }

  Future<void> _acceptInvite(Guild guild) async {
    final service = context.read<EnhancedGamificationService>();

    try {
      await service.acceptGuildInvite(guild.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Joined ${guild.name}!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to join guild: $e')),
        );
      }
    }
  }

  Future<void> _declineInvite(Guild guild) async {
    final service = context.read<EnhancedGamificationService>();

    try {
      await service.declineGuildInvite(guild.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Declined invite to ${guild.name}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to decline invite: $e')),
        );
      }
    }
  }

  Future<void> _leaveGuild(Guild guild) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Guild'),
        content: Text('Are you sure you want to leave ${guild.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
            ),
            child: const Text('Leave'),
          ),
        ],
      ),
    );

    if (!mounted) return;

    if (confirmed ?? false) {
      final service = context.read<EnhancedGamificationService>();

      try {
        await service.leaveGuild(guild.id);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Left ${guild.name}')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to leave guild: $e')),
          );
        }
      }
    }
  }

  void _openGuild(Guild guild) {
    // Navigate to guild detail screen
    Navigator.of(context).pushNamed('/guild-detail', arguments: guild);
  }

  List<Guild> _filterGuilds(List<Guild> guilds) {
    var filteredGuilds = guilds;

    // Filter by search query
    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      filteredGuilds = filteredGuilds
          .where((guild) =>
              guild.name.toLowerCase().contains(query) ||
              guild.description.toLowerCase().contains(query))
          .toList();
    }

    // Filter by type
    if (_selectedFilter != 'all') {
      filteredGuilds = filteredGuilds
          .where((guild) => guild.type.toLowerCase() == _selectedFilter)
          .toList();
    }

    // Filter by membership
    if (_showMyGuilds) {
      filteredGuilds = filteredGuilds
          .where((guild) => guild.isMember || guild.isInvited)
          .toList();
    }

    // Sort by level and XP
    filteredGuilds.sort((a, b) {
      if (a.level != b.level) {
        return b.level.compareTo(a.level);
      }
      return b.totalXP.compareTo(a.totalXP);
    });

    return filteredGuilds;
  }

  Color _getGuildColor(String type) {
    switch (type.toLowerCase()) {
      case 'academic':
        return Colors.blue;
      case 'competitive':
        return Colors.red;
      case 'casual':
        return Colors.green;
      case 'study':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  IconData _getGuildIcon(String type) {
    switch (type.toLowerCase()) {
      case 'academic':
        return Icons.school;
      case 'competitive':
        return Icons.emoji_events;
      case 'casual':
        return Icons.people;
      case 'study':
        return Icons.book;
      default:
        return Icons.groups;
    }
  }

  IconData _getActivityIcon(String type) {
    switch (type.toLowerCase()) {
      case 'study':
        return Icons.book;
      case 'battle':
        return Icons.sports_esports;
      case 'achievement':
        return Icons.star;
      case 'join':
        return Icons.person_add;
      default:
        return Icons.info;
    }
  }

  String _formatTimeAgo(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}
