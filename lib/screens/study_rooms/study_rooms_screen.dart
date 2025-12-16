// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../providers/auth_provider.dart';
import '../../providers/study_rooms_provider.dart';
import '../../models/study_room.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';
import '../../navigation/app_router.dart';
// Removed unused logger import
// Removed non-existent screen imports; navigation replaced with snackbars

class StudyRoomsScreen extends StatefulWidget {
  const StudyRoomsScreen({super.key});

  @override
  State<StudyRoomsScreen> createState() => _StudyRoomsScreenState();
}

class _StudyRoomsScreenState extends State<StudyRoomsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadStudyRooms();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadStudyRooms() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user != null) {
      final provider = Provider.of<StudyRoomsProvider>(context, listen: false);
      await provider.loadStudyRooms();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Study Rooms',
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
            onPressed: _createStudyRoom,
            tooltip: 'Create Study Room',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.public), text: 'Public'),
            Tab(icon: Icon(Icons.people), text: 'My Rooms'),
            Tab(icon: Icon(Icons.join_full), text: 'Join Room'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPublicRoomsTab(),
          _buildMyRoomsTab(),
          _buildJoinRoomTab(),
        ],
      ),
    );
  }

  Widget _buildPublicRoomsTab() {
    return Consumer<StudyRoomsProvider>(
      builder: (context, studyRoomsProvider, child) {
        if (studyRoomsProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final publicRooms = studyRoomsProvider.studyRooms
            .where((room) =>
                room.type == StudyRoomType.public &&
                room.status == StudyRoomStatus.active)
            .toList();

        if (publicRooms.isEmpty) {
          return _buildEmptyState(
            'No Public Rooms',
            'Create a study room or wait for others to start one',
            Icons.public_off,
            () => _createStudyRoom(),
          );
        }

        return RefreshIndicator(
          onRefresh: _loadStudyRooms,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: publicRooms.length,
            itemBuilder: (context, index) {
              final room = publicRooms[index];
              return AnimatedListCard(
                index: index,
                child: _buildStudyRoomCard(room),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildMyRoomsTab() {
    return Consumer2<StudyRoomsProvider, AuthProvider>(
      builder: (context, studyRoomsProvider, authProvider, child) {
        if (studyRoomsProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final myRooms = studyRoomsProvider.studyRooms
            .where((room) =>
                room.hostId == authProvider.user?.id ||
                room.participantIds.contains(authProvider.user?.id))
            .toList();

        if (myRooms.isEmpty) {
          return _buildEmptyState(
            'No Rooms Yet',
            'Create your first study room or join an existing one',
            Icons.meeting_room_outlined,
            () => _createStudyRoom(),
          );
        }

        return RefreshIndicator(
          onRefresh: _loadStudyRooms,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: myRooms.length,
            itemBuilder: (context, index) {
              final room = myRooms[index];
              return AnimatedListCard(
                index: index,
                child: _buildStudyRoomCard(room),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildJoinRoomTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          AnimatedListCard(
            index: 0,
            child: _buildJoinByCodeCard(),
          ),
          const SizedBox(height: 16),
          AnimatedListCard(
            index: 1,
            child: _buildQuickJoinCard(),
          ),
          const SizedBox(height: 16),
          AnimatedListCard(
            index: 2,
            child: _buildInviteCard(),
          ),
        ],
      ),
    );
  }

  Widget _buildStudyRoomCard(StudyRoom room) {
    final isHost = room.hostId ==
        Provider.of<AuthProvider>(context, listen: false).user?.id;
    final isParticipant = room.participantIds
        .contains(Provider.of<AuthProvider>(context, listen: false).user?.id);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                // Room Status Indicator
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: _getStatusColor(room.status),
                    shape: BoxShape.circle,
                  ),
                ),

                const SizedBox(width: 8),

                // Room Title
                Expanded(
                  child: Text(
                    room.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),

                // Room Type Badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getTypeColor(room.type).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: _getTypeColor(room.type).withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    _getTypeLabel(room.type),
                    style: TextStyle(
                      fontSize: 12,
                      color: _getTypeColor(room.type),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Host Info - tappable to view profile
            Row(
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.pushNamed(
                      context,
                      AppRouter.userProfileRoute,
                      arguments: {'userId': room.hostId},
                    );
                  },
                  child: CircleAvatar(
                    radius: 12,
                    backgroundImage: room.hostProfilePhotoUrl != null
                        ? CachedNetworkImageProvider(room.hostProfilePhotoUrl!)
                        : null,
                    child: room.hostProfilePhotoUrl == null
                        ? Text(
                            room.hostName.isNotEmpty
                                ? room.hostName[0].toUpperCase()
                                : '?',
                            style: const TextStyle(fontSize: 12),
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    Navigator.pushNamed(
                      context,
                      AppRouter.userProfileRoute,
                      arguments: {'userId': room.hostId},
                    );
                  },
                  child: Text(
                    'Hosted by ${room.hostName}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.7),
                        ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Subject and Description
            Text(
              room.subjectName,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: Colors.blue,
                  ),
            ),

            if (room.description != null) ...[
              const SizedBox(height: 4),
              Text(
                room.description!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                    ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],

            const SizedBox(height: 12),

            // Participants and Duration
            Row(
              children: [
                Icon(
                  Icons.people,
                  size: 16,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
                const SizedBox(width: 4),
                Text(
                  '${room.participantIds.length}/${room.maxParticipants}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
                const SizedBox(width: 16),
                Icon(
                  Icons.timer,
                  size: 16,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
                const SizedBox(width: 4),
                Text(
                  '${room.durationMinutes} min',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                      ),
                ),
                const Spacer(),
                if (room.roomCode.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Code: ${room.roomCode}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 12),

            // Action Buttons
            Row(
              children: [
                if (isHost)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _manageRoom(room),
                      icon: const Icon(Icons.settings),
                      label: const Text('Manage'),
                    ),
                  )
                else if (isParticipant)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _joinRoom(room),
                      icon: const Icon(Icons.video_call),
                      label: const Text('Rejoin'),
                    ),
                  )
                else
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _joinRoom(room),
                      icon: const Icon(Icons.login),
                      label: const Text('Join'),
                    ),
                  ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.info),
                  onPressed: () => _showRoomInfo(room),
                  tooltip: 'Room Info',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJoinByCodeCard() {
    final codeController = TextEditingController();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Join by Room Code',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text(
              'Enter the room code shared by the host',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: codeController,
              decoration: InputDecoration(
                hintText: 'Enter room code',
                prefixIcon: const Icon(Icons.vpn_key),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              textCapitalization: TextCapitalization.characters,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _joinByCode(codeController.text),
                icon: const Icon(Icons.login),
                label: const Text('Join Room'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickJoinCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quick Join',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text(
              'Join a room with available spots',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _quickJoinPublic,
                    icon: const Icon(Icons.public),
                    label: const Text('Public Room'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _quickJoinFriends,
                    icon: const Icon(Icons.people),
                    label: const Text('Friends Room'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInviteCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Invite Friends',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              'Share your study room with friends',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _inviteFriends,
                    icon: const Icon(Icons.share),
                    label: const Text('Share Link'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _inviteByEmail,
                    icon: const Icon(Icons.email),
                    label: const Text('Email'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(
      String title, String subtitle, IconData icon, VoidCallback? onAction) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.grey,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey,
                ),
            textAlign: TextAlign.center,
          ),
          if (onAction != null) ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.add),
              label: const Text('Create Room'),
            ),
          ],
        ],
      ),
    );
  }

  Color _getStatusColor(StudyRoomStatus status) {
    switch (status) {
      case StudyRoomStatus.active:
        return Colors.green;
      case StudyRoomStatus.inactive:
        return Colors.grey;
      case StudyRoomStatus.ended:
        return Colors.red;
    }
  }

  Color _getTypeColor(StudyRoomType type) {
    switch (type) {
      case StudyRoomType.public:
        return Colors.blue;
      case StudyRoomType.private:
        return Colors.purple;
    }
  }

  String _getTypeLabel(StudyRoomType type) {
    switch (type) {
      case StudyRoomType.public:
        return 'Public';
      case StudyRoomType.private:
        return 'Private';
    }
  }

  void _createStudyRoom() {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final subjectController = TextEditingController();
    final maxParticipantsController = TextEditingController(text: '6');
    final durationController = TextEditingController(text: '60');
    StudyRoomType selectedType = StudyRoomType.public;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Create Study Room',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Title',
                        prefixIcon: Icon(Icons.title),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Description (optional)',
                        prefixIcon: Icon(Icons.description),
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: subjectController,
                      decoration: const InputDecoration(
                        labelText: 'Subject name',
                        prefixIcon: Icon(Icons.book),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: maxParticipantsController,
                            decoration: const InputDecoration(
                              labelText: 'Max participants',
                              prefixIcon: Icon(Icons.people),
                            ),
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: durationController,
                            decoration: const InputDecoration(
                              labelText: 'Duration (min)',
                              prefixIcon: Icon(Icons.timer),
                            ),
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('Public'),
                            selected: selectedType == StudyRoomType.public,
                            onSelected: (v) => setSheetState(() {
                              selectedType = StudyRoomType.public;
                            }),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('Private'),
                            selected: selectedType == StudyRoomType.private,
                            onSelected: (v) => setSheetState(() {
                              selectedType = StudyRoomType.private;
                            }),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.check),
                        label: const Text('Create Room'),
                        onPressed: () async {
                          final auth =
                              Provider.of<AuthProvider>(context, listen: false);
                          final provider = Provider.of<StudyRoomsProvider>(
                              context,
                              listen: false);
                          if (auth.user == null) return;

                          final title = titleController.text.trim();
                          final subjectName = subjectController.text.trim();
                          final maxP = int.tryParse(
                                  maxParticipantsController.text.trim()) ??
                              6;
                          final duration =
                              int.tryParse(durationController.text.trim()) ??
                                  60;
                          if (title.isEmpty || subjectName.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Title and subject are required'),
                              ),
                            );
                            return;
                          }

                          try {
                            await provider.createStudyRoom(
                              hostId: auth.user!.id,
                              hostName: auth.user!.displayName,
                              hostProfilePhotoUrl: auth.user!.profilePhoto,
                              title: title,
                              description:
                                  descriptionController.text.trim().isEmpty
                                      ? null
                                      : descriptionController.text.trim(),
                              subjectId: '',
                              subjectName: subjectName,
                              type: selectedType,
                              maxParticipants: maxP,
                              durationMinutes: duration,
                            );
                            if (mounted) {
                              Navigator.of(context).pop();
                              await provider.loadStudyRooms();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Study room created'),
                                ),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to create room: $e'),
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    ).then((_) {
      titleController.dispose();
      descriptionController.dispose();
      subjectController.dispose();
      maxParticipantsController.dispose();
      durationController.dispose();
    });
  }

  void _joinRoom(StudyRoom room) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Joining room: ${room.title}')),
    );
  }

  void _manageRoom(StudyRoom room) {
    // Navigate to room management screen
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Managing room: ${room.title}'),
      ),
    );
  }

  void _showRoomInfo(StudyRoom room) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(room.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Subject: ${room.subjectName}'),
            Text('Host: ${room.hostName}'),
            Text(
                'Participants: ${room.participantIds.length}/${room.maxParticipants}'),
            Text('Duration: ${room.durationMinutes} minutes'),
            if (room.description != null)
              Text('Description: ${room.description}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _joinByCode(String code) async {
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a room code')),
      );
      return;
    }
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final provider = Provider.of<StudyRoomsProvider>(context, listen: false);
    try {
      final room = await provider.findRoomByCode(code.trim());
      if (room == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Room not found')),
        );
        return;
      }
      if (auth.user == null) return;
      await provider.joinStudyRoom(
        roomId: room.id,
        userId: auth.user!.id,
        userName: auth.user!.displayName,
      );
      if (mounted) {
        await provider.loadStudyRooms();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Joined room: ${room.title}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to join: $e')),
        );
      }
    }
  }

  void _quickJoinPublic() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final provider = Provider.of<StudyRoomsProvider>(context, listen: false);
    await provider.loadStudyRooms();
    final candidates = provider
        .getPublicRooms()
        .where((r) => r.status == StudyRoomStatus.active)
        .toList();
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No active public rooms right now')),
      );
      return;
    }
    final room = candidates.first;
    try {
      if (auth.user == null) return;
      await provider.joinStudyRoom(
        roomId: room.id,
        userId: auth.user!.id,
        userName: auth.user!.displayName,
      );
      if (mounted) {
        await provider.loadStudyRooms();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Joined public room: ${room.title}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to join: $e')),
        );
      }
    }
  }

  void _quickJoinFriends() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Finding friends room...'),
      ),
    );
  }

  void _inviteFriends() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Sharing room link...'),
      ),
    );
  }

  void _inviteByEmail() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Sending email invites...'),
      ),
    );
  }
}
