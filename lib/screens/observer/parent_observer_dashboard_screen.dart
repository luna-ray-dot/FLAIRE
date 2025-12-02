import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/observer_mode_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/parent_teacher_dashboard_service.dart';
import '../../utils/logger.dart';
import '../../navigation/app_router.dart';

/// Parent/Observer Dashboard Screen
///
/// Allows parents and teachers to view student progress in read-only mode
/// Features:
/// - View all student screens (read-only)
/// - See progress, analytics, and achievements
/// - Cannot modify any student data
/// - Switch between multiple students if authorized
class ParentObserverDashboardScreen extends StatefulWidget {
  const ParentObserverDashboardScreen({super.key});

  @override
  State<ParentObserverDashboardScreen> createState() =>
      _ParentObserverDashboardScreenState();
}

class _ParentObserverDashboardScreenState
    extends State<ParentObserverDashboardScreen> {
  final ParentTeacherDashboardService _dashboardService =
      ParentTeacherDashboardService();

  List<ObserverRelationship> _students = [];
  ObserverRelationship? _selectedStudent;
  bool _isLoading = true;
  Map<String, dynamic>? _dashboardData;
  List<Map<String, dynamic>> _activityFeed = [];

  @override
  void initState() {
    super.initState();
    _loadObserverData();
  }

  Future<void> _loadObserverData() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = context.read<AuthProvider>();
      final observerId = authProvider.user?.id;

      if (observerId == null) {
        throw Exception('Observer not logged in');
      }

      // Get list of students this observer has access to
      _students = await _dashboardService.getObserverStudents(observerId);

      if (_students.isNotEmpty) {
        _selectedStudent = _students.first;
        await _loadStudentData();
      }
    } catch (e) {
      Logger.error('Error loading observer data: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadStudentData() async {
    if (_selectedStudent == null) return;

    try {
      final authProvider = context.read<AuthProvider>();
      final observerId = authProvider.user?.id;

      if (observerId == null) return;

      // Load dashboard data
      _dashboardData = await _dashboardService.getObserverDashboardData(
        observerId: observerId,
        studentId: _selectedStudent!.studentId,
      );

      // Load activity feed
      _activityFeed = await _dashboardService.getObserverActivityFeed(
        observerId: observerId,
        studentId: _selectedStudent!.studentId,
      );

      if (mounted) setState(() {});
    } catch (e) {
      Logger.error('Error loading student data: $e');
    }
  }

  Future<void> _enterViewOnlyMode() async {
    if (_selectedStudent == null) return;

    try {
      final authProvider = context.read<AuthProvider>();
      final observerId = authProvider.user?.id;

      if (observerId == null) return;

      final observerProvider = context.read<ObserverModeProvider>();

      await observerProvider.enableObserverMode(
        observerId: observerId,
        studentId: _selectedStudent!.studentId,
        role: _selectedStudent!.role,
      );

      if (mounted) {
        // Navigate to student dashboard in view-only mode
        Navigator.of(context).pushReplacementNamed(AppRouter.dashboardRoute);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.visibility, color: Colors.white),
                SizedBox(width: 8),
                Text('Viewing in Read-Only Mode'),
              ],
            ),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      Logger.error('Error entering view-only mode: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Parent/Observer Dashboard'),
        actions: [
          if (_selectedStudent != null)
            TextButton.icon(
              onPressed: _enterViewOnlyMode,
              icon: const Icon(Icons.visibility, color: Colors.white),
              label: const Text(
                'View Student Account',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _students.isEmpty
              ? _buildEmptyState()
              : _buildDashboard(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.family_restroom, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No Students Connected',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'You need an invitation from a student to view their progress',
            style: TextStyle(color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pushNamed(
                AppRouter.settingsRoute,
              );
            },
            icon: const Icon(Icons.mail),
            label: const Text('Check for Invitations'),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    return Column(
      children: [
        // Student selector
        if (_students.length > 1) _buildStudentSelector(),

        // Dashboard content
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadStudentData,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStudentHeader(),
                  const SizedBox(height: 24),
                  _buildQuickStats(),
                  const SizedBox(height: 24),
                  _buildActivityFeed(),
                  const SizedBox(height: 24),
                  _buildQuickActions(),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStudentSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).dividerColor,
          ),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.school),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButton<ObserverRelationship>(
              isExpanded: true,
              value: _selectedStudent,
              items: _students.map((student) {
                return DropdownMenuItem(
                  value: student,
                  child: FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance
                        .collection('users')
                        .doc(student.studentId)
                        .get(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Text('Loading...');
                      }
                      final name =
                          snapshot.data?.get('displayName') ?? 'Student';
                      return Text(name);
                    },
                  ),
                );
              }).toList(),
              onChanged: (student) async {
                setState(() {
                  _selectedStudent = student;
                });
                await _loadStudentData();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentHeader() {
    if (_selectedStudent == null) return const SizedBox();

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('users')
          .doc(_selectedStudent!.studentId)
          .get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        final userData = snapshot.data!.data() as Map<String, dynamic>?;
        final name = userData?['displayName'] ?? 'Student';
        final email = userData?['email'] ?? '';
        final photoUrl = userData?['profilePhoto'];

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundImage:
                      photoUrl != null ? NetworkImage(photoUrl) : null,
                  child: photoUrl == null ? Text(name[0].toUpperCase()) : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        email,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Viewing as ${_selectedStudent!.role.name}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.launch),
                  onPressed: _enterViewOnlyMode,
                  tooltip: 'View Full Account',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuickStats() {
    if (_dashboardData == null) return const SizedBox();

    final progress = _dashboardData!['progress'] as Map<String, dynamic>?;
    final analytics = _dashboardData!['analytics'] as Map<String, dynamic>?;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Stats',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          childAspectRatio: 1.5,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            _buildStatCard(
              'Study Time',
              progress?['totalStudyTime']?.toString() ?? '0',
              'minutes',
              Icons.access_time,
              Colors.blue,
            ),
            _buildStatCard(
              'Achievements',
              progress?['achievementsCount']?.toString() ?? '0',
              'earned',
              Icons.emoji_events,
              Colors.amber,
            ),
            _buildStatCard(
              'Average Score',
              analytics?['averageScore']?.toString() ?? '0',
              '%',
              Icons.trending_up,
              Colors.green,
            ),
            _buildStatCard(
              'Active Days',
              progress?['activeDays']?.toString() ?? '0',
              'this week',
              Icons.calendar_today,
              Colors.purple,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityFeed() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Activity',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        if (_activityFeed.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: Text('No recent activity'),
              ),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _activityFeed.length,
            itemBuilder: (context, index) {
              final activity = _activityFeed[index];
              return _buildActivityItem(activity);
            },
          ),
      ],
    );
  }

  Widget _buildActivityItem(Map<String, dynamic> activity) {
    final type = activity['type'] as String;
    final data = activity['data'] as Map<String, dynamic>;
    final timestamp = (activity['timestamp'] as Timestamp).toDate();

    IconData icon;
    String title;
    String subtitle;
    Color color;

    switch (type) {
      case 'achievement':
        icon = Icons.emoji_events;
        title = data['title'] ?? 'Achievement Earned';
        subtitle = data['description'] ?? '';
        color = Colors.amber;
        break;
      case 'study_session':
        icon = Icons.book;
        title = 'Study Session';
        subtitle = 'Duration: ${data['duration'] ?? 0} minutes';
        color = Colors.blue;
        break;
      default:
        icon = Icons.info;
        title = 'Activity';
        subtitle = '';
        color = Colors.grey;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.2),
          child: Icon(icon, color: color),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Text(
          _formatTimestamp(timestamp),
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    final permissions = _dashboardData?['permissions'] as List?;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (permissions?.contains('view_progress') == true)
              _buildActionChip(
                'View Progress',
                Icons.trending_up,
                () => _enterViewOnlyMode(),
              ),
            if (permissions?.contains('view_analytics') == true)
              _buildActionChip(
                'View Analytics',
                Icons.analytics,
                () => _enterViewOnlyMode(),
              ),
            if (permissions?.contains('view_reports') == true)
              _buildActionChip(
                'View Reports',
                Icons.assessment,
                () => _enterViewOnlyMode(),
              ),
            _buildActionChip(
              'Refresh Data',
              Icons.refresh,
              _loadStudentData,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionChip(String label, IconData icon, VoidCallback onTap) {
    return ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      onPressed: onTap,
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${timestamp.month}/${timestamp.day}';
    }
  }
}
