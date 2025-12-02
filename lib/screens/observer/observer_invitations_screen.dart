import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/parent_teacher_dashboard_service.dart';
import '../../utils/logger.dart';

/// Screen for managing observer invitations
///
/// Students can:
/// - Invite parents/teachers to observe their progress
/// - View pending/accepted invitations
/// - Revoke observer access
///
/// Observers can:
/// - View received invitations
/// - Accept/decline invitations
/// - Enter invitation codes
class ObserverInvitationsScreen extends StatefulWidget {
  const ObserverInvitationsScreen({super.key});

  @override
  State<ObserverInvitationsScreen> createState() =>
      _ObserverInvitationsScreenState();
}

class _ObserverInvitationsScreenState extends State<ObserverInvitationsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ParentTeacherDashboardService _dashboardService =
      ParentTeacherDashboardService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Observer Access'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Send Invitations', icon: Icon(Icons.person_add)),
            Tab(text: 'Received Invitations', icon: Icon(Icons.mail)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _SendInvitationsTab(dashboardService: _dashboardService),
          _ReceivedInvitationsTab(dashboardService: _dashboardService),
        ],
      ),
    );
  }
}

/// Tab for sending invitations (student view)
class _SendInvitationsTab extends StatefulWidget {
  final ParentTeacherDashboardService dashboardService;

  const _SendInvitationsTab({required this.dashboardService});

  @override
  State<_SendInvitationsTab> createState() => _SendInvitationsTabState();
}

class _SendInvitationsTabState extends State<_SendInvitationsTab> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  ObserverRole _selectedRole = ObserverRole.parent;
  List<String> _selectedPermissions = [];
  bool _isLoading = false;

  final List<String> _availablePermissions = [
    'view_progress',
    'view_analytics',
    'view_achievements',
    'view_study_time',
    'view_performance',
    'view_reports',
    'view_notifications',
  ];

  @override
  void initState() {
    super.initState();
    // Default permissions for parents
    _selectedPermissions = [
      'view_progress',
      'view_analytics',
      'view_achievements',
      'view_study_time',
      'view_performance',
    ];
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendInvitation() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final authProvider = context.read<AuthProvider>();
      final userId = authProvider.user?.id;

      if (userId == null) {
        throw Exception('User not logged in');
      }

      await widget.dashboardService.sendObserverInvitation(
        studentId: userId,
        observerEmail: _emailController.text.trim(),
        role: _selectedRole,
        permissions: _selectedPermissions,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('Invitation sent successfully!'),
              ],
            ),
            backgroundColor: Colors.green,
          ),
        );
        _emailController.clear();
      }
    } catch (e) {
      Logger.error('Error sending invitation: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info card
            Card(
              color: Colors.blue.withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Colors.blue),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Invite parents or teachers to view your progress in read-only mode',
                        style: TextStyle(color: Colors.blue[800]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Email field
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Observer Email',
                hintText: 'parent@example.com',
                prefixIcon: Icon(Icons.email),
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter an email';
                }
                if (!value.contains('@')) {
                  return 'Please enter a valid email';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Role selector
            DropdownButtonFormField<ObserverRole>(
              // ignore: deprecated_member_use
              value: _selectedRole,
              decoration: const InputDecoration(
                labelText: 'Role',
                prefixIcon: Icon(Icons.person),
                border: OutlineInputBorder(),
              ),
              items: ObserverRole.values.map((role) {
                return DropdownMenuItem(
                  value: role,
                  child: Text(role.name.toUpperCase()),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedRole = value);
                }
              },
            ),
            const SizedBox(height: 24),

            // Permissions section
            Text(
              'Permissions',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: _availablePermissions.map((permission) {
                    final isSelected =
                        _selectedPermissions.contains(permission);
                    return CheckboxListTile(
                      title: Text(_formatPermissionName(permission)),
                      subtitle: Text(_getPermissionDescription(permission)),
                      value: isSelected,
                      onChanged: (value) {
                        setState(() {
                          if (value == true) {
                            _selectedPermissions.add(permission);
                          } else {
                            _selectedPermissions.remove(permission);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Send button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _sendInvitation,
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
                label: Text(_isLoading ? 'Sending...' : 'Send Invitation'),
              ),
            ),

            const SizedBox(height: 24),

            // My observers section
            _buildMyObserversSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildMyObserversSection() {
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.user?.id;

    if (userId == null) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Active Observers',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        FutureBuilder<List<ObserverRelationship>>(
          future: widget.dashboardService.getStudentObservers(userId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      'No active observers',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ),
                ),
              );
            }

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: snapshot.data!.length,
              itemBuilder: (context, index) {
                final observer = snapshot.data![index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Icon(_getRoleIcon(observer.role)),
                    ),
                    title: Text(observer.observerId),
                    subtitle: Text(observer.role.name.toUpperCase()),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _revokeObserverAccess(observer),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Future<void> _revokeObserverAccess(ObserverRelationship observer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Revoke Access'),
        content: Text(
          'Are you sure you want to revoke access for this ${observer.role.name}? '
          'They will no longer be able to view your progress.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Revoke'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await widget.dashboardService.removeObserver(observer.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('Observer access revoked successfully'),
              ],
            ),
            backgroundColor: Colors.green,
          ),
        );
        setState(() {}); // Refresh the list
      }
    } catch (e) {
      Logger.error('Error revoking observer access: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _formatPermissionName(String permission) {
    return permission
        .replaceAll('_', ' ')
        .split(' ')
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  String _getPermissionDescription(String permission) {
    switch (permission) {
      case 'view_progress':
        return 'See learning progress and goals';
      case 'view_analytics':
        return 'View detailed analytics';
      case 'view_achievements':
        return 'See earned achievements';
      case 'view_study_time':
        return 'View study time statistics';
      case 'view_performance':
        return 'See performance metrics';
      case 'view_reports':
        return 'Access progress reports';
      case 'view_notifications':
        return 'See notifications';
      default:
        return '';
    }
  }

  IconData _getRoleIcon(ObserverRole role) {
    switch (role) {
      case ObserverRole.parent:
        return Icons.family_restroom;
      case ObserverRole.teacher:
        return Icons.school;
      case ObserverRole.mentor:
        return Icons.person;
    }
  }
}

/// Tab for receiving invitations (observer view)
class _ReceivedInvitationsTab extends StatefulWidget {
  final ParentTeacherDashboardService dashboardService;

  const _ReceivedInvitationsTab({required this.dashboardService});

  @override
  State<_ReceivedInvitationsTab> createState() =>
      _ReceivedInvitationsTabState();
}

class _ReceivedInvitationsTabState extends State<_ReceivedInvitationsTab> {
  final _invitationCodeController = TextEditingController();
  bool _isAccepting = false;

  @override
  void dispose() {
    _invitationCodeController.dispose();
    super.dispose();
  }

  Future<void> _acceptInvitation() async {
    final code = _invitationCodeController.text.trim();
    if (code.isEmpty) return;

    setState(() => _isAccepting = true);

    try {
      final authProvider = context.read<AuthProvider>();
      final observerId = authProvider.user?.id;

      if (observerId == null) {
        throw Exception('Observer not logged in');
      }

      await widget.dashboardService.acceptObserverInvitation(
        invitationId: code,
        observerId: observerId,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('Invitation accepted!'),
              ],
            ),
            backgroundColor: Colors.green,
          ),
        );
        _invitationCodeController.clear();
        setState(() {}); // Refresh the list
      }
    } catch (e) {
      Logger.error('Error accepting invitation: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isAccepting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Enter invitation code
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Enter Invitation Code',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _invitationCodeController,
                    decoration: const InputDecoration(
                      hintText: 'Paste invitation code here',
                      prefixIcon: Icon(Icons.vpn_key),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isAccepting ? null : _acceptInvitation,
                      icon: _isAccepting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check),
                      label: Text(
                          _isAccepting ? 'Accepting...' : 'Accept Invitation'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // My students section
          _buildMyStudentsSection(),
        ],
      ),
    );
  }

  Widget _buildMyStudentsSection() {
    final authProvider = context.read<AuthProvider>();
    final observerId = authProvider.user?.id;

    if (observerId == null) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'My Students',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        FutureBuilder<List<ObserverRelationship>>(
          future: widget.dashboardService.getObserverStudents(observerId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
              );
            }

            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      'No students yet. Enter an invitation code above.',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ),
                ),
              );
            }

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: snapshot.data!.length,
              itemBuilder: (context, index) {
                final relationship = snapshot.data![index];
                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.school),
                    ),
                    title: Text('Student ID: ${relationship.studentId}'),
                    subtitle: Text('Role: ${relationship.role.name}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      // Navigate to parent dashboard for this student
                      Navigator.of(context).pushNamed(
                        '/parent-observer-dashboard',
                      );
                    },
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
