// ignore_for_file: duplicate_import
// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../theme/app_theme.dart';
import '../../providers/timetable_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/theme_helper.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/loading/app_loading_screen.dart';
import '../../widgets/timetable_conflict_highlight.dart';
import '../../config/responsive_typography.dart';
import '../../config/weekly_schedule_config.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../navigation/app_router.dart';
import 'ai_timetable_generation_screen.dart';
import '../../widgets/timetable/adaptation_widgets.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late PageController _pageController;
  int _currentWeek = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _pageController = PageController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TimetableProvider>().loadTimetable();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Gradient background matching onboarding
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
              ],
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: AppTheme.gradientText(
              'Timetable',
              style: ResponsiveTypography.headline1(context),
            ),
            elevation: 0,
            iconTheme: IconThemeData(color: context.onPrimaryColor),
            backgroundColor: Colors.transparent,
            flexibleSpace: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.3),
                    Theme.of(context)
                        .colorScheme
                        .secondary
                        .withValues(alpha: 0.3),
                  ],
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.auto_awesome),
                tooltip: 'AI Generate Timetable',
                onPressed: _showAIGenerationDialog,
              ),
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: _showAddEventDialog,
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: context.onPrimaryColor,
              labelColor: context.onPrimaryColor,
              unselectedLabelColor:
                  context.onPrimaryColor.withValues(alpha: 0.7),
              tabs: const [
                Tab(text: 'Week View'),
                Tab(text: 'List View'),
              ],
            ),
          ),
          body: Consumer<TimetableProvider>(
            builder: (context, timetableProvider, child) {
              if (timetableProvider.isLoading) {
                return const AppLoadingScreen(message: 'Loading timetable...');
              }

              return TabBarView(
                controller: _tabController,
                children: [
                  _buildWeekView(timetableProvider),
                  _buildListView(timetableProvider),
                ],
              );
            },
          ),
        ),
        // Glassmorphic Bottom Navigation
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassmorphicBottomNav(
            currentRoute: AppRouter.timetableRoute,
          ),
        ),
      ],
    );
  }

  Widget _buildWeekView(TimetableProvider provider) {
    return Column(
      children: [
        _buildWeekSelector(),
        Expanded(
          child: _buildWeekGrid(provider),
        ),
      ],
    );
  }

  Widget _buildWeekSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            onPressed: _previousWeek,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Text(
              'Week ${_currentWeek + 1}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
          IconButton(
            onPressed: _nextWeek,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekGrid(TimetableProvider provider) {
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final hours = List.generate(12, (index) => index + 8); // 8 AM to 7 PM

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          // Day headers with day type indicators
          Row(
            children: [
              const SizedBox(width: 60), // Time column width
              ...days.asMap().entries.map((entry) {
                final dayIndex = entry.key;
                final day = entry.value;
                final weekday = dayIndex + 1; // Monday = 1, Sunday = 7
                final dayType = _getDayTypeForWeekday(weekday);
                final headerColor = _getDayTypeColor(dayType);

                return Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: headerColor.withValues(alpha: 0.15),
                      border: Border.all(
                          color: context.dividerColor.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          day,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          dayType.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w500,
                            color: headerColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
          // Time grid
          Expanded(
            child: SingleChildScrollView(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Time column
                  SizedBox(
                    width: 60,
                    child: Column(
                      children: hours
                          .map((hour) => Container(
                                height: 60,
                                decoration: BoxDecoration(
                                  border: Border.all(
                                      color: context.dividerColor
                                          .withValues(alpha: 0.3)),
                                ),
                                child: Center(
                                  child: Text(
                                    '$hour:00',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ),
                              ))
                          .toList(),
                    ),
                  ),
                  // Day columns
                  Expanded(
                    child: Row(
                      children: days
                          .map((day) => Expanded(
                                child: Column(
                                  children: hours
                                      .map((hour) => Container(
                                            height: 60,
                                            decoration: BoxDecoration(
                                              border: Border.all(
                                                  color: context.dividerColor
                                                      .withValues(alpha: 0.3)),
                                            ),
                                            child: _buildTimeSlot(
                                                day, hour, provider),
                                          ))
                                      .toList(),
                                ),
                              ))
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeSlot(String day, int hour, TimetableProvider provider) {
    final events = provider.getEventsForDayAndHour(day, hour);

    if (events.isEmpty) {
      return GestureDetector(
        onTap: () => _showAddEventDialog(),
        child: Container(
          margin: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            color: Colors.grey.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: Colors.grey.withValues(alpha: 0.2),
              style: BorderStyle.solid,
            ),
          ),
          child: Center(
            child: Icon(
              Icons.add,
              size: 14,
              color: Colors.grey.withValues(alpha: 0.4),
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () {
        // Show event details or edit dialog
        _showEventDetails(events.first);
      },
      child: Container(
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(4),
          border:
              Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.3)),
        ),
        child: Center(
          child: Text(
            (events.first['title'] ?? '').toString(),
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  Widget _buildListView(TimetableProvider provider) {
    final events = provider.upcomingEvents;
    final adaptedEventsNeedingConfirmation =
        provider.getAdaptedEventsNeedingConfirmation();
    final hasRecommendations = provider.adaptationRecommendations != null;

    if (events.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: () => provider.loadTimetable(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        // Add extra items for: recommendations panel + adapted events needing confirmation
        itemCount: events.length +
            (hasRecommendations ? 1 : 0) +
            adaptedEventsNeedingConfirmation.length,
        itemBuilder: (context, index) {
          // GAP #3 FIX: Show Adaptation Recommendations Panel at top
          if (hasRecommendations && index == 0) {
            return AdaptationRecommendationsPanel(
              recommendations: provider.adaptationRecommendations!,
              onDismiss: () {
                // Could add dismiss logic here
              },
            ).animate().fadeIn().slideY(begin: -0.2);
          }

          // Adjust index for recommendations panel
          final adjustedIndex = hasRecommendations ? index - 1 : index;

          // GAP #2 FIX: Show Adaptation Confirmation Cards for events needing confirmation
          if (adjustedIndex < adaptedEventsNeedingConfirmation.length) {
            final adaptedEvent =
                adaptedEventsNeedingConfirmation[adjustedIndex];
            return AdaptationConfirmationCard(
              event: adaptedEvent,
              onAccept: () => _acceptAdaptation(adaptedEvent),
              onReject: () => _rejectAdaptation(adaptedEvent),
            )
                .animate()
                .fadeIn(delay: Duration(milliseconds: adjustedIndex * 100));
          }

          // Regular event cards
          final eventIndex =
              adjustedIndex - adaptedEventsNeedingConfirmation.length;
          if (eventIndex < 0 || eventIndex >= events.length) {
            return const SizedBox.shrink();
          }

          final event = events[eventIndex];
          return AnimatedCard(
            child: _buildEventCard(event, eventIndex, events),
          ).animate().fadeIn(delay: Duration(milliseconds: eventIndex * 100));
        },
      ),
    );
  }

  Widget _buildEventCard(Map<String, dynamic> event, int index,
      List<Map<String, dynamic>> allEvents) {
    // Detect conflicts for this event
    final conflicts = _detectConflicts(event, allEvents);

    final cardWidget = Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 4,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _getEventColor(event['type']),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              event['title'] ?? 'Untitled Event',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ),
                          // "Adapted" badge with tooltip if AI modified this event
                          if (event['wasAdapted'] == true ||
                              event['isAdapted'] == true) ...[
                            const SizedBox(width: 8),
                            AdaptationIndicator(
                              reason: event['adaptationReason'] ??
                                  'AI optimized your schedule',
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        event['description'] ?? 'No description',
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
                // GAP #4 FIX: Add AdaptationBadge next to event type badge
                if (event['wasAdapted'] == true ||
                    event['isAdapted'] == true) ...[
                  const SizedBox(width: 8),
                  AdaptationBadge(
                    isAdapted: true,
                    reason: event['adaptationReason'],
                  ),
                ],
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getEventColor(event['type']),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    event['type']?.toUpperCase() ?? 'EVENT',
                    style: TextStyle(
                      color: context.onPrimaryColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.access_time,
                  size: 16,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
                const SizedBox(width: 4),
                Text(
                  _formatEventTime(event['startTime'], event['endTime']),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
                const Spacer(),
                Icon(
                  Icons.location_on,
                  size: 16,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
                const SizedBox(width: 4),
                Text(
                  event['location'] ?? 'No location',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
              ],
            ),
            // Manual adaptation controls for AI-adapted events
            if (event['wasAdapted'] == true || event['isAdapted'] == true) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppTheme.primaryColor.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: 14,
                      color: AppTheme.primaryColor,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'AI adjusted this session based on your study patterns',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.primaryColor,
                              fontSize: 11,
                            ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Accept button
                    InkWell(
                      onTap: () => _acceptAdaptation(event),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: Colors.green,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.check,
                              size: 14,
                              color: Colors.green,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Keep',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: Colors.green,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Reject button
                    InkWell(
                      onTap: () => _rejectAdaptation(event),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: Colors.orange,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.close,
                              size: 14,
                              color: Colors.orange,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Revert',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: Colors.orange,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );

    // Wrap the card with conflict highlighting if there are conflicts
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: conflicts.isEmpty
          ? cardWidget
          : TimetableConflictHighlight(
              conflicts: conflicts,
              showBorder: true,
              showBadge: true,
              child: cardWidget,
            ),
    );
  }

  /// Detect scheduling conflicts for a given event
  List<TimetableConflictData> _detectConflicts(
      Map<String, dynamic> event, List<Map<String, dynamic>> allEvents) {
    final conflicts = <TimetableConflictData>[];

    final eventStart = event['startTime'] as String?;
    final eventEnd = event['endTime'] as String?;
    final eventDay = event['day'] as String?;
    final eventId = event['id']?.toString() ?? event.hashCode.toString();

    if (eventStart == null || eventEnd == null || eventDay == null) {
      return conflicts;
    }

    // Convert time strings to minutes for comparison
    final startMinutes = _timeToMinutes(eventStart);
    final endMinutes = _timeToMinutes(eventEnd);

    for (final otherEvent in allEvents) {
      // Skip comparing event with itself
      if (identical(event, otherEvent)) continue;

      final otherStart = otherEvent['startTime'] as String?;
      final otherEnd = otherEvent['endTime'] as String?;
      final otherDay = otherEvent['day'] as String?;
      final otherId =
          otherEvent['id']?.toString() ?? otherEvent.hashCode.toString();

      if (otherStart == null || otherEnd == null || otherDay == null) continue;

      // Only check conflicts on the same day
      if (eventDay != otherDay) continue;

      final otherStartMinutes = _timeToMinutes(otherStart);
      final otherEndMinutes = _timeToMinutes(otherEnd);

      // Check for time overlap
      final hasOverlap =
          startMinutes < otherEndMinutes && endMinutes > otherStartMinutes;

      if (hasOverlap) {
        // Determine severity based on overlap amount
        final overlapStart =
            startMinutes > otherStartMinutes ? startMinutes : otherStartMinutes;
        final overlapEnd =
            endMinutes < otherEndMinutes ? endMinutes : otherEndMinutes;
        final overlapMinutes = overlapEnd - overlapStart;

        ConflictSeverity severity;
        if (overlapMinutes >= 30) {
          severity = ConflictSeverity.critical;
        } else if (overlapMinutes >= 15) {
          severity = ConflictSeverity.error;
        } else {
          severity = ConflictSeverity.warning;
        }

        final otherTitle = otherEvent['title'] ?? 'Untitled Event';
        conflicts.add(TimetableConflictData(
          conflictId: '${eventId}_$otherId',
          severity: severity,
          description: 'Conflicts with "$otherTitle" ($otherStart - $otherEnd)',
          resolutionSuggestion: overlapMinutes >= 30
              ? 'Move one event to a different time slot'
              : 'Consider adjusting start/end times',
          conflictingLessonIds: [eventId, otherId],
          conflictTime: null, // Could parse time string to DateTime if needed
        ));
      }
    }

    return conflicts;
  }

  /// Convert time string (HH:mm) to minutes since midnight
  int _timeToMinutes(String time) {
    final parts = time.split(':');
    if (parts.length != 2) return 0;
    final hours = int.tryParse(parts[0]) ?? 0;
    final minutes = int.tryParse(parts[1]) ?? 0;
    return hours * 60 + minutes;
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.calendar_today_outlined,
            size: 80,
            color: context.textSecondary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text('No Events Scheduled',
              style: ResponsiveTypography.headline2(context).copyWith(
                  fontWeight: FontWeight.bold, color: context.textSecondary)),
          const SizedBox(height: 8),
          Text(
            'Add events to your timetable to stay organized!',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.textSecondary.withValues(alpha: 0.7),
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showAddEventDialog,
            icon: const Icon(Icons.add),
            label: const Text('Add Event'),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor),
          ),
        ],
      ),
    );
  }

  /// Get day type for a weekday number (1=Monday, 7=Sunday)
  String _getDayTypeForWeekday(int weekday) {
    if (weekday >= 1 && weekday <= 5) {
      return 'study'; // Monday-Friday
    } else if (weekday == 6) {
      return 'exam'; // Saturday
    } else {
      return 'free'; // Sunday
    }
  }

  /// Get color for day type
  Color _getDayTypeColor(String dayType) {
    switch (dayType) {
      case 'study':
        return AppTheme.primaryColor;
      case 'exam':
        return AppTheme.errorColor;
      case 'free':
        return Colors.grey;
      default:
        return AppTheme.secondaryColor;
    }
  }

  Color _getEventColor(String? type) {
    switch (type?.toLowerCase()) {
      case 'study':
        return AppTheme.primaryColor;
      case 'exam':
      case 'saturday_exam':
        return AppTheme.errorColor;
      case 'break':
        return AppTheme.successColor;
      case 'meeting':
        return AppTheme.warningColor;
      case 'free':
      case 'rest':
        return Colors.grey;
      default:
        return AppTheme.secondaryColor;
    }
  }

  String _formatEventTime(DateTime? startTime, DateTime? endTime) {
    if (startTime == null) return 'No time set';

    final start =
        '${startTime.hour.toString().padLeft(2, '0')}:${startTime.minute.toString().padLeft(2, '0')}';

    if (endTime == null) return start;

    final end =
        '${endTime.hour.toString().padLeft(2, '0')}:${endTime.minute.toString().padLeft(2, '0')}';
    return '$start - $end';
  }

  /// Accept AI adaptation - keep the adapted schedule
  Future<void> _acceptAdaptation(Map<String, dynamic> event) async {
    final eventId = event['id'] as String?;
    if (eventId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: Event ID not found'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Get userId from AuthProvider
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id;

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: User not authenticated'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Remove the adaptation flag to hide the controls immediately
    event['wasAdapted'] = false;
    event['isAdapted'] = false;
    event['adaptationAccepted'] = true;

    setState(() {});

    // Show success feedback
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: context.onPrimaryColor),
            const SizedBox(width: 8),
            const Text('Adaptation accepted! Schedule updated.'),
          ],
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );

    // Persist the acceptance to Firestore asynchronously
    final provider = context.read<TimetableProvider>();
    final result = await provider.acceptAdaptation(
      userId: userId,
      eventId: eventId,
      event: event,
    );

    if (!result.isSuccess) {
      // Show error if persistence failed
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Warning: ${result.errorMessage}'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  /// Reject AI adaptation - revert to original schedule
  Future<void> _rejectAdaptation(Map<String, dynamic> event) async {
    final eventId = event['id'] as String?;
    if (eventId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: Event ID not found'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Revert Adaptation?'),
        content: const Text(
          'This will restore the original schedule. The AI will learn from your preference.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Revert'),
          ),
        ],
      ),
    );

    // User cancelled
    if (confirmed != true) return;

    // Get userId from AuthProvider
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id;

    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: User not authenticated'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Remove the adaptation and revert to original values immediately
    event['wasAdapted'] = false;
    event['isAdapted'] = false;
    event['adaptationRejected'] = true;

    setState(() {});

    // Show success feedback
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.restore, color: context.onPrimaryColor),
            const SizedBox(width: 8),
            const Text('Reverted to original schedule'),
          ],
        ),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 2),
      ),
    );

    // Persist the rejection to Firestore and revert time asynchronously
    final provider = context.read<TimetableProvider>();
    final result = await provider.rejectAdaptation(
      userId: userId,
      eventId: eventId,
      event: event,
    );

    if (!result.isSuccess) {
      // Show error if persistence failed
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Warning: ${result.errorMessage}'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  void _previousWeek() {
    if (_currentWeek > 0) {
      setState(() {
        _currentWeek--;
      });
    }
  }

  void _nextWeek() {
    setState(() {
      _currentWeek++;
    });
  }

  /// Show AI timetable generation dialog
  void _showAIGenerationDialog() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const AITimetableGenerationScreen(),
      ),
    );
  }

  void _showAddEventDialog() {
    showDialog(
      context: context,
      builder: (context) => _AddEventDialog(
        onEventAdded: (event) {
          context.read<TimetableProvider>().addEvent(event);
        },
      ),
    );
  }

  void _showEditEventDialog(Map<String, dynamic> existingEvent) {
    showDialog(
      context: context,
      builder: (context) => _AddEventDialog(
        existingEvent: existingEvent,
        onEventAdded: (event) {
          context.read<TimetableProvider>().updateEvent(event);
        },
      ),
    );
  }

  void _showEventDetails(Map<String, dynamic> event) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(event['title']?.toString() ?? 'Event Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (event['description'] != null) ...[
              const Text('Description:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(event['description'].toString()),
              const SizedBox(height: 12),
            ],
            if (event['location'] != null) ...[
              const Text('Location:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(event['location'].toString()),
              const SizedBox(height: 12),
            ],
            if (event['date'] != null) ...[
              const Text('Date:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(event['date'].toString()),
              const SizedBox(height: 12),
            ],
            if (event['startTime'] != null && event['endTime'] != null) ...[
              const Text('Time:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('${event['startTime']} - ${event['endTime']}'),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _showEditEventDialog(event);
            },
            child: const Text('Edit'),
          ),
        ],
      ),
    );
  }
}

class _AddEventDialog extends StatefulWidget {
  const _AddEventDialog({
    required this.onEventAdded,
    this.existingEvent,
  });

  final Function(Map<String, dynamic>) onEventAdded;
  final Map<String, dynamic>? existingEvent;

  @override
  State<_AddEventDialog> createState() => _AddEventDialogState();
}

class _AddEventDialogState extends State<_AddEventDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();

  String _selectedType = 'study';
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 0);
  bool _isRecurring = false;
  String _recurrenceType = 'none';

  // Course rescheduling options
  bool _applyToAllCourseLessons = false;
  bool _isCourseEvent = false;
  String? _courseId;
  String? _courseTitle;

  final List<String> _eventTypes = [
    'study',
    'exam',
    'break',
    'meeting',
    'assignment',
    'other'
  ];

  final List<String> _recurrenceTypes = ['none', 'daily', 'weekly', 'monthly'];

  @override
  void initState() {
    super.initState();

    // If editing an existing event, populate the form fields
    if (widget.existingEvent != null) {
      final event = widget.existingEvent!;

      _titleController.text = event['title']?.toString() ?? '';
      _descriptionController.text = event['description']?.toString() ?? '';
      _locationController.text = event['location']?.toString() ?? '';

      _selectedType = event['type']?.toString() ?? 'study';

      // Handle DateTime for startTime and endTime
      if (event['startTime'] != null) {
        final startDateTime = event['startTime'] is DateTime
            ? event['startTime'] as DateTime
            : DateTime.parse(event['startTime'].toString());
        _selectedDate = startDateTime;
        _startTime = TimeOfDay.fromDateTime(startDateTime);
      }

      if (event['endTime'] != null) {
        final endDateTime = event['endTime'] is DateTime
            ? event['endTime'] as DateTime
            : DateTime.parse(event['endTime'].toString());
        _endTime = TimeOfDay.fromDateTime(endDateTime);
      }

      _isRecurring = event['isRecurring'] as bool? ?? false;
      _recurrenceType = event['recurrenceType']?.toString() ?? 'none';

      // Check if this is a course-related event
      _courseId = event['courseId'] as String? ?? event['subjectId'] as String?;
      _courseTitle =
          event['subject'] as String? ?? event['courseTitle'] as String?;
      _isCourseEvent = _courseId != null ||
          _courseTitle != null ||
          _selectedType == 'study' ||
          event['lessonId'] != null;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingEvent != null;

    return AlertDialog(
      title: Text(isEditing ? 'Edit Event' : 'Add New Event'),
      content: SizedBox(
        width: double.maxFinite,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Title
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Event Title',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a title';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Description
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Description (Optional)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),

                // Event Type
                DropdownButtonFormField<String>(
                  initialValue: _selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Event Type',
                    border: OutlineInputBorder(),
                  ),
                  items: _eventTypes.map((type) {
                    return DropdownMenuItem(
                      value: type,
                      child: Text(type.toUpperCase()),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedType = value!;
                    });
                  },
                ),
                const SizedBox(height: 16),

                // Date
                ListTile(
                  title: const Text('Date'),
                  subtitle: Text(
                    '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                  ),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: _selectDate,
                ),
                const SizedBox(height: 8),

                // Start Time
                ListTile(
                  title: const Text('Start Time'),
                  subtitle: Text(_startTime.format(context)),
                  trailing: const Icon(Icons.access_time),
                  onTap: _selectStartTime,
                ),
                const SizedBox(height: 8),

                // End Time
                ListTile(
                  title: const Text('End Time'),
                  subtitle: Text(_endTime.format(context)),
                  trailing: const Icon(Icons.access_time),
                  onTap: _selectEndTime,
                ),
                const SizedBox(height: 16),

                // Location
                TextFormField(
                  controller: _locationController,
                  decoration: const InputDecoration(
                    labelText: 'Location (Optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                // Recurring
                CheckboxListTile(
                  title: const Text('Recurring Event'),
                  value: _isRecurring,
                  onChanged: (value) {
                    setState(() {
                      _isRecurring = value!;
                    });
                  },
                ),

                if (_isRecurring) ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _recurrenceType,
                    decoration: const InputDecoration(
                      labelText: 'Recurrence',
                      border: OutlineInputBorder(),
                    ),
                    items: _recurrenceTypes.map((type) {
                      return DropdownMenuItem(
                        value: type,
                        child: Text(type.toUpperCase()),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _recurrenceType = value!;
                      });
                    },
                  ),
                ],

                // Apply to all course lessons option (for course-related events)
                if (_isCourseEvent && widget.existingEvent != null) ...[
                  const Divider(height: 32),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppTheme.primaryColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.school_outlined,
                              color: AppTheme.primaryColor,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Course Schedule',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'This appears to be part of a course (${_courseTitle ?? _titleController.text}).',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 8),
                        CheckboxListTile(
                          title: const Text(
                            'Apply to ALL lessons in this course',
                            style: TextStyle(fontSize: 14),
                          ),
                          subtitle: const Text(
                            'Shifts all future lessons to this new day/time',
                            style: TextStyle(fontSize: 11),
                          ),
                          value: _applyToAllCourseLessons,
                          contentPadding: EdgeInsets.zero,
                          onChanged: (value) {
                            setState(() {
                              _applyToAllCourseLessons = value!;
                            });
                          },
                          controlAffinity: ListTileControlAffinity.leading,
                          activeColor: AppTheme.primaryColor,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saveEvent,
          style:
              ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor),
          child: const Text('Save'),
        ),
      ],
    );
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      // Restrict to study days only (Monday-Friday)
      selectableDayPredicate: (DateTime date) {
        // Only allow Monday-Friday (study days)
        return WeeklyScheduleConfig.isStudyDay(date);
      },
      helpText: 'Select Study Day (Mon-Fri only)',
    );

    if (picked != null && picked != _selectedDate) {
      // Double-check it's a valid study day
      if (!WeeklyScheduleConfig.isStudyDay(picked)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                picked.weekday == DateTime.saturday
                    ? 'Saturday is exam day - lessons can only be on Mon-Fri'
                    : 'Sunday is a rest day - lessons can only be on Mon-Fri',
              ),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectStartTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
    );
    if (picked != null && picked != _startTime) {
      setState(() {
        _startTime = picked;
        // Auto-adjust end time if it's before start time
        if (_endTime.hour < _startTime.hour ||
            (_endTime.hour == _startTime.hour &&
                _endTime.minute <= _startTime.minute)) {
          _endTime = TimeOfDay(
            hour: _startTime.hour + 1,
            minute: _startTime.minute,
          );
        }
      });
    }
  }

  Future<void> _selectEndTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _endTime,
    );
    if (picked != null && picked != _endTime) {
      setState(() {
        _endTime = picked;
      });
    }
  }

  void _saveEvent() async {
    if (_formKey.currentState!.validate()) {
      final startDateTime = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _startTime.hour,
        _startTime.minute,
      );

      final endDateTime = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _endTime.hour,
        _endTime.minute,
      );

      final event = {
        'id': widget.existingEvent?['id'] ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        'title': _titleController.text,
        'description': _descriptionController.text,
        'type': _selectedType,
        'startTime': startDateTime,
        'endTime': endDateTime,
        'location': _locationController.text,
        'isRecurring': _isRecurring,
        'recurrenceType': _recurrenceType,
        'createdAt': widget.existingEvent?['createdAt'] ?? DateTime.now(),
        'updatedAt': DateTime.now(),
        // Preserve course info
        'courseId': widget.existingEvent?['courseId'],
        'subjectId': widget.existingEvent?['subjectId'],
        'subject': widget.existingEvent?['subject'],
        'lessonId': widget.existingEvent?['lessonId'],
      };

      // Handle course rescheduling if selected
      if (_applyToAllCourseLessons && _isCourseEvent && mounted) {
        final timetableProvider = context.read<TimetableProvider>();
        final courseIdToUse =
            _courseId ?? widget.existingEvent?['courseId'] ?? '';
        final courseTitleToUse = _courseTitle ?? _titleController.text;

        // Show loading indicator
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            content: Row(
              children: [
                const CircularProgressIndicator(),
                const SizedBox(width: 20),
                Expanded(
                  child:
                      Text('Rescheduling all "$courseTitleToUse" lessons...'),
                ),
              ],
            ),
          ),
        );

        // Reschedule all course lessons
        final result = await timetableProvider.rescheduleCourseLessons(
          courseId: courseIdToUse,
          courseTitle: courseTitleToUse,
          newDayOfWeek: startDateTime.weekday,
          newStartTime: _startTime,
          newEndTime: _endTime,
          applyToFutureLessons: true,
        );

        // Dismiss loading dialog
        if (mounted) {
          Navigator.pop(context);
        }

        if (result.isSuccess && mounted) {
          final rescheduleResult = result.data!;
          Navigator.pop(context);

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '✅ ${rescheduleResult.summary}',
              ),
              backgroundColor: AppTheme.successColor,
              duration: const Duration(seconds: 4),
            ),
          );
        } else if (mounted) {
          // If course reschedule fails, still update individual event
          widget.onEventAdded(event);
          Navigator.pop(context);

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Event updated. Note: Could not reschedule all lessons - ${result.errorMessage}',
              ),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } else {
        // Standard single event update
        widget.onEventAdded(event);
        Navigator.pop(context);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.existingEvent != null
                    ? 'Event "${_titleController.text}" updated successfully!'
                    : 'Event "${_titleController.text}" added successfully!',
              ),
              backgroundColor: AppTheme.successColor,
            ),
          );
        }
      }
    }
  }
}
