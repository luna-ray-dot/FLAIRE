import 'package:flutter/material.dart';
import 'dart:async';
import '../../models/group_study_session.dart';
import '../../theme/app_theme.dart';
import '../../services/group_study_session_service.dart';
import '../../screens/groups/group_study_session_screen.dart';

/// Lobby widget for group study session
/// Shows waiting participants and countdown until host starts
class GroupStudySessionLobby extends StatefulWidget {
  final GroupStudySession session;
  final String currentUserId;
  final VoidCallback? onLeave;

  const GroupStudySessionLobby({
    super.key,
    required this.session,
    required this.currentUserId,
    this.onLeave,
  });

  @override
  State<GroupStudySessionLobby> createState() => _GroupStudySessionLobbyState();
}

class _GroupStudySessionLobbyState extends State<GroupStudySessionLobby>
    with SingleTickerProviderStateMixin {
  final GroupStudySessionService _sessionService = GroupStudySessionService();
  late StreamSubscription<GroupStudySession> _sessionSubscription;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  GroupStudySession? _currentSession;
  bool _isStarting = false;

  @override
  void initState() {
    super.initState();
    _currentSession = widget.session;

    // Setup pulse animation
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Listen for session updates
    _sessionSubscription =
        _sessionService.getSessionStream(widget.session.id).listen((session) {
      if (mounted) {
        setState(() {
          _currentSession = session;
        });

        // Navigate to session screen when started
        if (session.status == SessionStatus.active && !_isStarting) {
          _isStarting = true;
          _navigateToSession();
        }
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _sessionSubscription.cancel();
    super.dispose();
  }

  void _navigateToSession() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => GroupStudySessionScreen(
          sessionId: widget.session.id,
          currentUserId: widget.currentUserId,
        ),
      ),
    );
  }

  Future<void> _startSession() async {
    try {
      setState(() {
        _isStarting = true;
      });

      await _sessionService.startSession(
        sessionId: widget.session.id,
        hostId: widget.currentUserId,
      );

      // Navigation handled by stream listener
    } catch (e) {
      if (mounted) {
        setState(() {
          _isStarting = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to start session: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _leaveSession() async {
    try {
      await _sessionService.leaveSession(
        sessionId: widget.session.id,
        userId: widget.currentUserId,
      );

      if (mounted) {
        widget.onLeave?.call();
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to leave: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_currentSession == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final session = _currentSession!;
    final isHost = session.isHost(widget.currentUserId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Session Lobby'),
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: _leaveSession,
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppTheme.primaryColor,
              AppTheme.primaryColor.withValues(alpha: 0.8),
              Colors.white,
            ],
            stops: const [0.0, 0.3, 0.5],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Session info card
              Padding(
                padding: const EdgeInsets.all(20),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 20,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Deck icon
                      ScaleTransition(
                        scale: _pulseAnimation,
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: AppTheme.primaryGradient,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.style,
                            size: 40,
                            color: Colors.white,
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Deck name
                      Text(
                        session.deckName,
                        style: AppTheme.headline2.copyWith(
                          color: AppTheme.textPrimary,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: 8),

                      // Subject badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppTheme.primaryColor.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          session.subject.toUpperCase(),
                          style: AppTheme.labelMedium.copyWith(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Stats row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildStatItem(
                            Icons.layers,
                            '${session.totalCards}',
                            'Cards',
                          ),
                          _buildStatItem(
                            Icons.people,
                            '${session.participantCount}/${session.maxParticipants}',
                            'Players',
                          ),
                          _buildStatItem(
                            Icons.timer,
                            '${session.cardTimeLimit}s',
                            'Per Card',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Waiting message
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.warningColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.warningColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.hourglass_empty,
                        color: AppTheme.warningColor,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          isHost
                              ? 'Waiting for you to start the session'
                              : 'Waiting for host to start...',
                          style: AppTheme.bodyMedium.copyWith(
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Participants list
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Participants',
                        style: AppTheme.headline3.copyWith(
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: ListView.builder(
                          itemCount: session.participantCount,
                          itemBuilder: (context, index) {
                            final participant =
                                session.participants.values.elementAt(index);
                            final isCurrentUser =
                                participant.userId == widget.currentUserId;
                            final isSessionHost =
                                participant.userId == session.hostId;

                            return _buildParticipantTile(
                              participant,
                              isCurrentUser,
                              isSessionHost,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Action buttons
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    if (isHost)
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _isStarting ? null : _startSession,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.successColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 4,
                          ),
                          child: _isStarting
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
                                    const Icon(Icons.play_arrow, size: 28),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Start Session',
                                      style: AppTheme.bodyLarge.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    if (!isHost) ...[
                      Text(
                        'Ready to study!',
                        style: AppTheme.bodyLarge.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton(
                        onPressed: _leaveSession,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.errorColor,
                          side: BorderSide(color: AppTheme.errorColor),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          'Leave Lobby',
                          style: AppTheme.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.primaryColor, size: 28),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTheme.headline3.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: AppTheme.caption.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildParticipantTile(
    SessionParticipant participant,
    bool isCurrentUser,
    bool isHost,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isCurrentUser
            ? AppTheme.primaryColor.withValues(alpha: 0.1)
            : Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCurrentUser
              ? AppTheme.primaryColor.withValues(alpha: 0.3)
              : Colors.grey[200]!,
        ),
      ),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            radius: 20,
            backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
            child: Text(
              participant.userName.isNotEmpty
                  ? participant.userName[0].toUpperCase()
                  : '?',
              style: AppTheme.bodyLarge.copyWith(
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Name
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      participant.userName,
                      style: AppTheme.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    if (isCurrentUser) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'YOU',
                          style: AppTheme.caption.copyWith(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (isHost)
                  Text(
                    'Host',
                    style: AppTheme.caption.copyWith(
                      color: AppTheme.warningColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),

          // Ready indicator
          if (participant.isReady)
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.successColor,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check,
                size: 16,
                color: Colors.white,
              ),
            ),
        ],
      ),
    );
  }
}
