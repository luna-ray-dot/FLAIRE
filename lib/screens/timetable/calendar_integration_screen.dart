import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/calendar_integration_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui/glass_card.dart';
import '../../providers/gradient_theme_provider.dart';
import 'package:provider/provider.dart';
import '../../utils/logger.dart';
import 'package:table_calendar/table_calendar.dart';

/// Calendar Integration Screen with glassmorphic/gradient UI
/// Features: Export to device calendar, conflict detection, sync settings
class CalendarIntegrationScreen extends StatefulWidget {
  const CalendarIntegrationScreen({super.key});

  @override
  State<CalendarIntegrationScreen> createState() =>
      _CalendarIntegrationScreenState();
}

class _CalendarIntegrationScreenState extends State<CalendarIntegrationScreen>
    with SingleTickerProviderStateMixin {
  final CalendarIntegrationService _calendarService =
      CalendarIntegrationService();

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  CalendarFormat _calendarFormat = CalendarFormat.week;
  List<Map<String, dynamic>> _studySessions = [];
  bool _isLoading = false;
  bool _syncEnabled = false;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _loadStudySessions();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadStudySessions() async {
    setState(() => _isLoading = true);

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;

      // Load timetable data
      final timetableSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('timetable')
          .get();

      setState(() {
        _studySessions = timetableSnapshot.docs.map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'subject': data['subject'] ?? 'Study Session',
            'startTime': (data['startTime'] as Timestamp?)?.toDate(),
            'endTime': (data['endTime'] as Timestamp?)?.toDate(),
            'description': data['description'] ?? '',
            'location': data['location'] ?? 'FLAIRE Study App',
          };
        }).toList();
      });
    } catch (e) {
      Logger.error('Error loading study sessions: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.getGradientForType(GradientType.primary),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppTheme.spacingM),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildCalendarWidget(),
                      const SizedBox(height: AppTheme.spacingM),
                      _buildSyncToggle(),
                      const SizedBox(height: AppTheme.spacingM),
                      _buildStudySessionsList(),
                      const SizedBox(height: AppTheme.spacingM),
                      _buildBulkExportButton(),
                      const SizedBox(height: AppTheme.spacingM),
                      _buildConflictDetectionCard(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: AppTheme.spacingS),
          Expanded(
            child: AppTheme.gradientText(
              'Calendar Sync',
              style: AppTheme.headline2.copyWith(color: Colors.white),
            ),
          ),
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Transform.scale(
                scale: 1.0 + (_pulseController.value * 0.1),
                child: Container(
                  padding: const EdgeInsets.all(AppTheme.spacingS),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.sync,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarWidget() {
    return GlassCard(
      child: TableCalendar(
        firstDay: DateTime.utc(2020, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: _focusedDay,
        calendarFormat: _calendarFormat,
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        onDaySelected: (selectedDay, focusedDay) {
          setState(() {
            _selectedDay = selectedDay;
            _focusedDay = focusedDay;
          });
        },
        onFormatChanged: (format) {
          setState(() {
            _calendarFormat = format;
          });
        },
        onPageChanged: (focusedDay) {
          _focusedDay = focusedDay;
        },
        calendarStyle: CalendarStyle(
          selectedDecoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
            shape: BoxShape.circle,
          ),
          todayDecoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.5),
            shape: BoxShape.circle,
          ),
          markerDecoration: const BoxDecoration(
            color: AppTheme.accentColor,
            shape: BoxShape.circle,
          ),
        ),
        headerStyle: HeaderStyle(
          formatButtonDecoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
            borderRadius: BorderRadius.circular(AppTheme.radiusM),
          ),
          formatButtonTextStyle: const TextStyle(color: Colors.white),
          titleTextStyle: AppTheme.headline4.copyWith(
            color: AppTheme.textPrimary,
          ),
        ),
        eventLoader: (day) {
          // Return events for this day
          return _studySessions.where((session) {
            final sessionDate = session['startTime'] as DateTime?;
            return sessionDate != null && isSameDay(sessionDate, day);
          }).toList();
        },
      ),
    );
  }

  Widget _buildSyncToggle() {
    return GlassCard(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingS),
            decoration: BoxDecoration(
              gradient: _syncEnabled
                  ? AppTheme.successGradient
                  : LinearGradient(
                      colors: [Colors.grey.shade400, Colors.grey.shade600],
                    ),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.sync, color: Colors.white, size: 24),
          ),
          const SizedBox(width: AppTheme.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Auto-Sync Calendar',
                  style: AppTheme.headline4.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingXS),
                Text(
                  _syncEnabled
                      ? 'Sessions automatically exported'
                      : 'Enable to sync study sessions',
                  style: AppTheme.bodySmall.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _syncEnabled,
            onChanged: (value) {
              setState(() => _syncEnabled = value);
              _saveSyncSettings(value);
            },
            activeTrackColor: AppTheme.successColor,
            activeThumbColor: Colors.white,
          ),
        ],
      ),
    );
  }

  Widget _buildStudySessionsList() {
    final sessionsForSelectedDay = _studySessions.where((session) {
      final sessionDate = session['startTime'] as DateTime?;
      return sessionDate != null && isSameDay(sessionDate, _selectedDay!);
    }).toList();

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.event_note, color: AppTheme.primaryColor),
              const SizedBox(width: AppTheme.spacingS),
              Text(
                'Study Sessions',
                style: AppTheme.headline4.copyWith(color: AppTheme.textPrimary),
              ),
              const Spacer(),
              Text(
                '${sessionsForSelectedDay.length} session(s)',
                style: AppTheme.bodySmall.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          if (sessionsForSelectedDay.isEmpty) ...[
            const SizedBox(height: AppTheme.spacingM),
            Center(
              child: Column(
                children: [
                  Icon(
                    Icons.event_busy,
                    size: 48,
                    color: AppTheme.textSecondary.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: AppTheme.spacingS),
                  Text(
                    'No sessions for selected day',
                    style: AppTheme.bodySmall.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: AppTheme.spacingM),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: sessionsForSelectedDay.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: AppTheme.spacingS),
              itemBuilder: (context, index) {
                final session = sessionsForSelectedDay[index];
                return _buildSessionCard(session);
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSessionCard(Map<String, dynamic> session) {
    final startTime = session['startTime'] as DateTime?;
    final endTime = session['endTime'] as DateTime?;

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.primaryColor.withValues(alpha: 0.1),
            AppTheme.secondaryColor.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingS),
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(AppTheme.radiusS),
            ),
            child: const Icon(Icons.school, color: Colors.white, size: 20),
          ),
          const SizedBox(width: AppTheme.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session['subject'] ?? 'Study Session',
                  style: AppTheme.headline6.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingXS),
                Row(
                  children: [
                    const Icon(Icons.access_time,
                        size: 14, color: AppTheme.textSecondary),
                    const SizedBox(width: AppTheme.spacingXS),
                    Text(
                      startTime != null && endTime != null
                          ? '${_formatTime(startTime)} - ${_formatTime(endTime)}'
                          : 'No time set',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_to_home_screen),
            color: AppTheme.primaryColor,
            onPressed: () => _exportSessionToCalendar(session),
          ),
        ],
      ),
    );
  }

  Widget _buildBulkExportButton() {
    return _buildGradientButton(
      label: 'Export All to Calendar',
      icon: Icons.cloud_upload,
      onPressed: _isLoading ? null : _exportAllSessions,
    );
  }

  Widget _buildConflictDetectionCard() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber, color: AppTheme.warningColor),
              const SizedBox(width: AppTheme.spacingS),
              Text(
                'Conflict Detection',
                style: AppTheme.headline4.copyWith(color: AppTheme.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          Text(
            'Enable calendar sync to automatically detect scheduling conflicts and get smart alternative suggestions.',
            style: AppTheme.bodySmall.copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: AppTheme.spacingM),
          Row(
            children: [
              Icon(Icons.check_circle, color: AppTheme.successColor, size: 18),
              const SizedBox(width: AppTheme.spacingS),
              Expanded(
                child: Text(
                  'Real-time conflict detection',
                  style: AppTheme.bodySmall.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingS),
          Row(
            children: [
              Icon(Icons.check_circle, color: AppTheme.successColor, size: 18),
              const SizedBox(width: AppTheme.spacingS),
              Expanded(
                child: Text(
                  'AI-powered alternative suggestions',
                  style: AppTheme.bodySmall.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingS),
          Row(
            children: [
              Icon(Icons.check_circle, color: AppTheme.successColor, size: 18),
              const SizedBox(width: AppTheme.spacingS),
              Expanded(
                child: Text(
                  'Sync with Google, Apple, Outlook',
                  style: AppTheme.bodySmall.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGradientButton({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
    Gradient? gradient,
  }) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        gradient: gradient ?? AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        boxShadow: [
          BoxShadow(
            color: (gradient ?? AppTheme.primaryGradient)
                .colors
                .first
                .withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          child: Center(
            child: _isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: Colors.white),
                      const SizedBox(width: AppTheme.spacingS),
                      Text(
                        label,
                        style: AppTheme.labelLarge
                            .copyWith(color: Colors.white, fontSize: 16),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Future<void> _exportSessionToCalendar(Map<String, dynamic> session) async {
    try {
      final startTime = session['startTime'] as DateTime?;
      final endTime = session['endTime'] as DateTime?;

      if (startTime == null || endTime == null) {
        _showSnackBar('Invalid session time', isError: true);
        return;
      }

      final success = await _calendarService.addStudySessionToCalendar(
        title: session['subject'] ?? 'Study Session',
        startTime: startTime,
        endTime: endTime,
        subject: session['subject'] ?? '',
        description: session['description'] ?? '',
        location: session['location'] ?? '',
      );

      if (success) {
        _showSnackBar('Session exported to calendar!');
      } else {
        _showSnackBar('Failed to export session', isError: true);
      }
    } catch (e) {
      Logger.error('Error exporting session: $e');
      _showSnackBar('Error: ${e.toString()}', isError: true);
    }
  }

  Future<void> _exportAllSessions() async {
    if (_studySessions.isEmpty) {
      _showSnackBar('No sessions to export', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        _showSnackBar('Please sign in to export sessions', isError: true);
        return;
      }

      // Convert sessions to the format expected by the service
      final timetableEntries = _studySessions.map((session) {
        return {
          'title': session['subject'] ?? 'Study Session',
          'subject': session['subject'] ?? '',
          'startTime':
              Timestamp.fromDate(session['startTime'] ?? DateTime.now()),
          'endTime': Timestamp.fromDate(session['endTime'] ??
              DateTime.now().add(const Duration(hours: 1))),
          'description': session['description'] ?? '',
        };
      }).toList();

      final result = await _calendarService.exportTimetableToCalendar(
        userId: userId,
        timetableEntries: timetableEntries,
      );

      _showSnackBar('Exported ${result['successCount']} sessions to calendar!');
    } catch (e) {
      Logger.error('Error exporting all sessions: $e');
      _showSnackBar('Failed to export sessions: ${e.toString()}',
          isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSyncSettings(bool enabled) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;

      await _calendarService.saveCalendarSyncSettings(
        userId: userId,
        autoSync: enabled,
        preferredCalendar: 'default',
        reminderMinutes: 15,
      );

      _showSnackBar(
        enabled ? 'Auto-sync enabled!' : 'Auto-sync disabled',
      );
    } catch (e) {
      Logger.error('Error saving sync settings: $e');
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
            ),
            const SizedBox(width: AppTheme.spacingS),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? AppTheme.errorColor : AppTheme.successColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
        ),
      ),
    );
  }
}
