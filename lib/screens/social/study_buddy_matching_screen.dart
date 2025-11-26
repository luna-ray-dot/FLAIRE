// ignore_for_file: duplicate_import, unused_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../services/enhanced_social_service.dart';
import '../../models/social_learning.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../widgets/ui/error_widget.dart';
import '../../widgets/ui/glass_card.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';
import '../profile/user_profile_screen.dart';
import '../../navigation/app_router.dart';

class StudyBuddyMatchingScreen extends StatefulWidget {
  const StudyBuddyMatchingScreen({super.key});

  @override
  State<StudyBuddyMatchingScreen> createState() =>
      _StudyBuddyMatchingScreenState();
}

class _StudyBuddyMatchingScreenState extends State<StudyBuddyMatchingScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedSubject = 'all';
  String _selectedLevel = 'all';
  String _selectedAvailability = 'all';

  @override
  void initState() {
    super.initState();
    _loadStudyBuddies();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStudyBuddies() async {
    final service = context.read<EnhancedSocialService>();
    await service.getStudyBuddies();
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Study Buddy Matching',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: context.overlayTextColor,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: context.overlayIconColor),
            onPressed: _loadStudyBuddies,
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Column(
          children: [
            _buildSearchAndFilters(),
            Expanded(
              child: Consumer<EnhancedSocialService>(
                builder: (context, service, child) {
                  if (service.isLoading) {
                    return const LoadingWidget();
                  }

                  if (service.hasError) {
                    return ErrorDisplay(
                      message: service.errorMessage ??
                          'Failed to load study buddies',
                      onRetry: _loadStudyBuddies,
                    );
                  }

                  final buddies = _filterStudyBuddies(service.studyBuddies);

                  if (buddies.isEmpty) {
                    return _buildEmptyState();
                  }

                  return RefreshIndicator(
                    onRefresh: _loadStudyBuddies,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: buddies.length,
                      itemBuilder: (context, index) {
                        final buddy = buddies[index];
                        return _buildBuddyCard(buddy);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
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
              hintText: 'Search study buddies...',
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
                  initialValue: _selectedSubject,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All Subjects')),
                    DropdownMenuItem(value: 'math', child: Text('Mathematics')),
                    DropdownMenuItem(value: 'science', child: Text('Science')),
                    DropdownMenuItem(value: 'history', child: Text('History')),
                    DropdownMenuItem(
                        value: 'literature', child: Text('Literature')),
                    DropdownMenuItem(
                        value: 'language', child: Text('Language')),
                    DropdownMenuItem(value: 'art', child: Text('Art')),
                    DropdownMenuItem(value: 'music', child: Text('Music')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedSubject = value ?? 'all';
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedLevel,
                  decoration: const InputDecoration(
                    labelText: 'Level',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All Levels')),
                    DropdownMenuItem(
                        value: 'beginner', child: Text('Beginner')),
                    DropdownMenuItem(
                        value: 'intermediate', child: Text('Intermediate')),
                    DropdownMenuItem(
                        value: 'advanced', child: Text('Advanced')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedLevel = value ?? 'all';
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _selectedAvailability,
            decoration: const InputDecoration(
              labelText: 'Availability',
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
            ),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('All Times')),
              DropdownMenuItem(
                  value: 'morning', child: Text('Morning (6AM-12PM)')),
              DropdownMenuItem(
                  value: 'afternoon', child: Text('Afternoon (12PM-6PM)')),
              DropdownMenuItem(
                  value: 'evening', child: Text('Evening (6PM-12AM)')),
              DropdownMenuItem(value: 'night', child: Text('Night (12AM-6AM)')),
            ],
            onChanged: (value) {
              setState(() {
                _selectedAvailability = value ?? 'all';
              });
            },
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
            Icons.people_outline,
            size: 80,
            color: context.iconSecondary,
          ),
          const SizedBox(height: 16),
          Text(
            'No Study Buddies Found',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: context.textSecondary,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your search criteria or check back later for new matches',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.textSecondary,
                ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _loadStudyBuddies,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
          ),
        ],
      ),
    );
  }

  void _viewBuddyProfile(StudyBuddy buddy) {
    Navigator.pushNamed(
      context,
      AppRouter.userProfileRoute,
      arguments: {'userId': buddy.id},
    );
  }

  Widget _buildBuddyCard(StudyBuddy buddy) {
    return InkWell(
      onTap: () => _viewBuddyProfile(buddy),
      borderRadius: BorderRadius.circular(12),
      child: Card(
        margin: const EdgeInsets.only(bottom: 16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor:
                        _getCompatibilityColor(buddy.compatibilityScore),
                    child: Text(
                      buddy.name.isNotEmpty ? buddy.name[0].toUpperCase() : '?',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          buddy.name,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        Text(
                          buddy.level,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: context.textSecondary,
                                  ),
                        ),
                        Row(
                          children: [
                            Icon(
                              Icons.star,
                              size: 16,
                              color: context.warningColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              buddy.rating.toStringAsFixed(1),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: context.textSecondary,
                                  ),
                            ),
                            const SizedBox(width: 16),
                            Icon(
                              Icons.people,
                              size: 16,
                              color: context.iconSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${buddy.studySessionsCompleted} sessions',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: context.textSecondary,
                                  ),
                            ),
                          ],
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
                      color: _getCompatibilityColor(buddy.compatibilityScore),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '${(buddy.compatibilityScore * 100).toInt()}% match',
                      style: TextStyle(
                        color: context.onPrimaryColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (buddy.bio.isNotEmpty) ...[
                Text(
                  buddy.bio,
                  style: Theme.of(context).textTheme.bodyMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: buddy.subjects
                    .map((subject) => Chip(
                          label: Text(
                            subject,
                            style: const TextStyle(fontSize: 12),
                          ),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          backgroundColor: Theme.of(context)
                              .primaryColor
                              .withValues(alpha: 0.1),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.schedule,
                    size: 16,
                    color: context.iconSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Available: ${buddy.availability}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.textSecondary,
                        ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => _sendMessage(buddy),
                        icon: const Icon(Icons.message, size: 16),
                        label: const Text('Message'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: () => _requestStudySession(buddy),
                        icon: const Icon(Icons.school, size: 16),
                        label: const Text('Study Together'),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _sendMessage(StudyBuddy buddy) async {
    final service = context.read<EnhancedSocialService>();

    try {
      await service.sendMessageToBuddy(
          buddy.id, 'Hello! I\'d like to study together.');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Message sent to ${buddy.name}!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send message: $e')),
        );
      }
    }
  }

  Future<void> _requestStudySession(StudyBuddy buddy) async {
    final service = context.read<EnhancedSocialService>();

    try {
      await service.requestStudySession(buddy.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Study session request sent to ${buddy.name}!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to request study session: $e')),
        );
      }
    }
  }

  List<StudyBuddy> _filterStudyBuddies(List<StudyBuddy> buddies) {
    var filteredBuddies = buddies;

    // Filter by search query
    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      filteredBuddies = filteredBuddies
          .where((buddy) =>
              buddy.name.toLowerCase().contains(query) ||
              buddy.bio.toLowerCase().contains(query) ||
              buddy.subjects
                  .any((subject) => subject.toLowerCase().contains(query)))
          .toList();
    }

    // Filter by subject
    if (_selectedSubject != 'all') {
      filteredBuddies = filteredBuddies
          .where((buddy) => buddy.subjects.contains(_selectedSubject))
          .toList();
    }

    // Filter by level
    if (_selectedLevel != 'all') {
      filteredBuddies = filteredBuddies
          .where((buddy) => buddy.level.toLowerCase() == _selectedLevel)
          .toList();
    }

    // Filter by availability
    if (_selectedAvailability != 'all') {
      filteredBuddies = filteredBuddies
          .where((buddy) =>
              buddy.availability.toLowerCase().contains(_selectedAvailability))
          .toList();
    }

    // Sort by compatibility score
    filteredBuddies
        .sort((a, b) => b.compatibilityScore.compareTo(a.compatibilityScore));

    return filteredBuddies;
  }

  Color _getCompatibilityColor(double score) {
    if (score >= 0.8) {
      return AppTheme.successColor;
    } else if (score >= 0.6) {
      return context.warningColor;
    } else {
      return AppTheme.errorColor;
    }
  }
}
