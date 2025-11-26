import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:ui';
import 'dart:async';
import 'dart:math' as math;
import '../../navigation/app_router.dart';

/// WhatsApp/FaceTime-style voice call screen
/// Professional UI with waveform animation and call controls
class VoiceCallScreen extends StatefulWidget {
  final String recipientId;
  final String recipientName;
  final String? recipientAvatar;
  final bool isGroupCall;
  final List<CallParticipant>? participants;
  final bool isIncoming;
  final VoidCallback? onEndCall;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;
  final VoidCallback? onSpeakerToggle;
  final VoidCallback? onMuteToggle;
  final VoidCallback? onVideoToggle;

  const VoiceCallScreen({
    super.key,
    required this.recipientId,
    required this.recipientName,
    this.recipientAvatar,
    this.isGroupCall = false,
    this.participants,
    this.isIncoming = false,
    this.onEndCall,
    this.onAccept,
    this.onDecline,
    this.onSpeakerToggle,
    this.onMuteToggle,
    this.onVideoToggle,
  });

  @override
  State<VoiceCallScreen> createState() => _VoiceCallScreenState();
}

class _VoiceCallScreenState extends State<VoiceCallScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _waveController;
  late Animation<double> _pulseAnimation;

  CallState _callState = CallState.connecting;
  Duration _callDuration = Duration.zero;
  Timer? _durationTimer;
  bool _isMuted = false;
  bool _isSpeakerOn = false;
  bool _isOnHold = false;

  @override
  void initState() {
    super.initState();
    // Set fullscreen mode
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    if (!widget.isIncoming) {
      _startCall();
    }
  }

  void _startCall() {
    // Simulate connecting
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _callState = CallState.ringing);
      }
    });

    // Simulate answer (for demo)
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted && _callState == CallState.ringing) {
        _onCallConnected();
      }
    });
  }

  void _onCallConnected() {
    setState(() => _callState = CallState.connected);
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _callDuration += const Duration(seconds: 1);
        });
      }
    });
    HapticFeedback.mediumImpact();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _waveController.dispose();
    _durationTimer?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _toggleMute() {
    HapticFeedback.selectionClick();
    setState(() => _isMuted = !_isMuted);
    widget.onMuteToggle?.call();
  }

  void _toggleSpeaker() {
    HapticFeedback.selectionClick();
    setState(() => _isSpeakerOn = !_isSpeakerOn);
    widget.onSpeakerToggle?.call();
  }

  void _toggleHold() {
    HapticFeedback.selectionClick();
    setState(() => _isOnHold = !_isOnHold);
  }

  void _endCall() {
    HapticFeedback.heavyImpact();
    widget.onEndCall?.call();
    Navigator.pop(context);
  }

  void _acceptCall() {
    HapticFeedback.mediumImpact();
    widget.onAccept?.call();
    _onCallConnected();
  }

  void _declineCall() {
    HapticFeedback.heavyImpact();
    widget.onDecline?.call();
    Navigator.pop(context);
  }

  void _showAddParticipantSheet() {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          color: Colors.grey.shade900,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade700,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Title
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Add to Call',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            // Search bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search contacts...',
                  hintStyle: TextStyle(color: Colors.grey.shade500),
                  prefixIcon: Icon(Icons.search, color: Colors.grey.shade500),
                  filled: true,
                  fillColor: Colors.grey.shade800,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Current participants
            if (widget.participants != null &&
                widget.participants!.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'In Call (${widget.participants!.length})',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade400,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 80,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: widget.participants!.length,
                  itemBuilder: (context, index) {
                    final participant = widget.participants![index];
                    return Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: GestureDetector(
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            AppRouter.userProfileRoute,
                            arguments: {'userId': participant.id},
                          );
                        },
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 25,
                              backgroundImage: participant.avatar != null
                                  ? CachedNetworkImageProvider(
                                      participant.avatar!)
                                  : null,
                              backgroundColor: Colors.grey.shade700,
                              child: participant.avatar == null
                                  ? Text(
                                      participant.name[0].toUpperCase(),
                                      style:
                                          const TextStyle(color: Colors.white),
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              participant.name.split(' ').first,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const Divider(color: Colors.grey),
            ],
            // Contacts selection area - contacts retrieved from group members
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.contacts,
                      size: 64,
                      color: Colors.grey.shade600,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Select contacts to add',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Animated background
          _buildAnimatedBackground(),
          // Content
          SafeArea(
            child: Column(
              children: [
                // Top bar
                _buildTopBar(),
                const Spacer(),
                // Avatar and info
                _buildCallerInfo(),
                const SizedBox(height: 40),
                // Audio waveform (when connected)
                if (_callState == CallState.connected) _buildAudioWaveform(),
                const Spacer(),
                // Controls
                widget.isIncoming && _callState != CallState.connected
                    ? _buildIncomingControls()
                    : _buildCallControls(),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedBackground() {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 1.5 * _pulseAnimation.value,
              colors: [
                Colors.blue.shade900.withValues(alpha: 0.3),
                Colors.black,
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          // Minimize button
          IconButton(
            onPressed: () {
              // Minimize call to floating overlay - requires native implementation
              // For iOS: CallKit integration for background calls
              // For Android: PiP mode via AndroidManifest + Activity configuration
              // Currently returns to previous screen with call state for overlay
              HapticFeedback.selectionClick();
              Navigator.of(context)
                  .pop({'minimized': true, 'callState': _callState});
            },
            icon: Icon(
              Icons.picture_in_picture_alt,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const Spacer(),
          // Encryption indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock,
                  size: 14,
                  color: Colors.green.shade300,
                ),
                const SizedBox(width: 4),
                Text(
                  'End-to-end encrypted',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.green.shade300,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          // Add participant (group calls)
          if (widget.isGroupCall)
            IconButton(
              onPressed: _showAddParticipantSheet,
              icon: Icon(
                Icons.person_add,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCallerInfo() {
    return Column(
      children: [
        // Pulsing avatar
        AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            return Transform.scale(
              scale:
                  _callState == CallState.ringing ? _pulseAnimation.value : 1.0,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Pulse rings
                  if (_callState == CallState.ringing) ...[
                    _buildPulseRing(1.6, 0.1),
                    _buildPulseRing(1.3, 0.2),
                  ],
                  // Avatar
                  Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withValues(alpha: 0.3),
                          blurRadius: 30,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: widget.recipientAvatar != null
                          ? CachedNetworkImage(
                              imageUrl: widget.recipientAvatar!,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              color: Colors.grey.shade800,
                              child: Center(
                                child: Text(
                                  widget.recipientName[0].toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 56,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                  // Muted indicator
                  if (_isMuted)
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.black, width: 2),
                        ),
                        child: const Icon(
                          Icons.mic_off,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 24),
        // Name
        Text(
          widget.recipientName,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        // Status
        Text(
          _getStatusText(),
          style: TextStyle(
            fontSize: 16,
            color: _getStatusColor(),
          ),
        ),
        // Duration (when connected)
        if (_callState == CallState.connected) ...[
          const SizedBox(height: 4),
          Text(
            _formatDuration(_callDuration),
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withValues(alpha: 0.6),
            ),
          ),
        ],
        // Participants (group call)
        if (widget.isGroupCall && widget.participants != null) ...[
          const SizedBox(height: 16),
          _buildParticipantsList(),
        ],
      ],
    );
  }

  Widget _buildPulseRing(double scale, double opacity) {
    return Container(
      width: 140 * scale,
      height: 140 * scale,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.blue.withValues(alpha: opacity),
          width: 2,
        ),
      ),
    );
  }

  Widget _buildParticipantsList() {
    return SizedBox(
      height: 60,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        shrinkWrap: true,
        itemCount: widget.participants!.length,
        itemBuilder: (context, index) {
          final participant = widget.participants![index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: GestureDetector(
              onTap: () {
                Navigator.pushNamed(
                  context,
                  AppRouter.userProfileRoute,
                  arguments: {'userId': participant.id},
                );
              },
              child: Column(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundImage: participant.avatar != null
                            ? CachedNetworkImageProvider(participant.avatar!)
                            : null,
                        backgroundColor: Colors.grey.shade800,
                        child: participant.avatar == null
                            ? Text(
                                participant.name[0],
                                style: const TextStyle(color: Colors.white),
                              )
                            : null,
                      ),
                      if (participant.isMuted)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.mic_off,
                              size: 10,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    participant.name.split(' ').first,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAudioWaveform() {
    return AnimatedBuilder(
      animation: _waveController,
      builder: (context, child) {
        return SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(20, (index) {
              final phase = index * 0.3 + _waveController.value * math.pi * 2;
              final height =
                  20 + 30 * math.sin(phase).abs() * (_isMuted ? 0.1 : 1.0);
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                width: 4,
                height: height,
                decoration: BoxDecoration(
                  color: Colors.blue.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }),
          ),
        );
      },
    );
  }

  Widget _buildCallControls() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Mute
            _buildControlButton(
              icon: _isMuted ? Icons.mic_off : Icons.mic,
              label: _isMuted ? 'Unmute' : 'Mute',
              isActive: _isMuted,
              onPressed: _toggleMute,
            ),
            // Video
            _buildControlButton(
              icon: Icons.videocam,
              label: 'Video',
              onPressed: widget.onVideoToggle,
            ),
            // Speaker
            _buildControlButton(
              icon: _isSpeakerOn ? Icons.volume_up : Icons.volume_down,
              label: _isSpeakerOn ? 'Speaker' : 'Phone',
              isActive: _isSpeakerOn,
              onPressed: _toggleSpeaker,
            ),
            // Hold
            _buildControlButton(
              icon: Icons.pause,
              label: _isOnHold ? 'Resume' : 'Hold',
              isActive: _isOnHold,
              onPressed: _toggleHold,
            ),
          ],
        ),
        const SizedBox(height: 30),
        // End call button
        _buildActionButton(
          icon: Icons.call_end,
          color: Colors.red,
          label: 'End Call',
          onPressed: _endCall,
        ),
      ],
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    bool isActive = false,
    VoidCallback? onPressed,
  }) {
    return Column(
      children: [
        GestureDetector(
          onTap: onPressed,
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: isActive
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isActive ? Colors.black : Colors.white,
              size: 26,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  Widget _buildIncomingControls() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Decline
          _buildActionButton(
            icon: Icons.call_end,
            color: Colors.red,
            label: 'Decline',
            onPressed: _declineCall,
          ),
          // Accept
          _buildActionButton(
            icon: Icons.call,
            color: Colors.green,
            label: 'Accept',
            onPressed: _acceptCall,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onPressed,
  }) {
    return Column(
      children: [
        GestureDetector(
          onTap: onPressed,
          child: Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.5),
                  blurRadius: 15,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 32,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  String _getStatusText() {
    switch (_callState) {
      case CallState.connecting:
        return 'Connecting...';
      case CallState.ringing:
        return 'Ringing...';
      case CallState.connected:
        return _isOnHold ? 'On Hold' : 'Voice call';
      case CallState.ended:
        return 'Call ended';
    }
  }

  Color _getStatusColor() {
    switch (_callState) {
      case CallState.connecting:
        return Colors.amber;
      case CallState.ringing:
        return Colors.blue.shade300;
      case CallState.connected:
        return _isOnHold ? Colors.orange : Colors.green.shade300;
      case CallState.ended:
        return Colors.red.shade300;
    }
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    if (duration.inHours > 0) {
      final hours = duration.inHours.toString().padLeft(2, '0');
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }
}

enum CallState {
  connecting,
  ringing,
  connected,
  ended,
}

class CallParticipant {
  final String id;
  final String name;
  final String? avatar;
  final bool isMuted;
  final bool isSpeaking;

  CallParticipant({
    required this.id,
    required this.name,
    this.avatar,
    this.isMuted = false,
    this.isSpeaking = false,
  });
}

/// Incoming call notification overlay
class IncomingCallOverlay extends StatefulWidget {
  final String callerName;
  final String? callerAvatar;
  final bool isVideoCall;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const IncomingCallOverlay({
    super.key,
    required this.callerName,
    this.callerAvatar,
    this.isVideoCall = false,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  State<IncomingCallOverlay> createState() => _IncomingCallOverlayState();
}

class _IncomingCallOverlayState extends State<IncomingCallOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _slideAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _slideAnimation = Tween<double>(begin: -100, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0, 0.3, curve: Curves.easeOut),
      ),
    );

    _pulseAnimation = Tween<double>(begin: 1, end: 1.05).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    // Vibrate
    HapticFeedback.heavyImpact();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _slideAnimation.value),
          child: Transform.scale(
            scale: _pulseAnimation.value,
            child: _buildContent(),
          ),
        );
      },
    );
  }

  Widget _buildContent() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 30,
                backgroundImage: widget.callerAvatar != null
                    ? CachedNetworkImageProvider(widget.callerAvatar!)
                    : null,
                backgroundColor: Colors.grey.shade800,
                child: widget.callerAvatar == null
                    ? Text(
                        widget.callerName[0],
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 16),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.callerName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      widget.isVideoCall
                          ? 'Incoming video call...'
                          : 'Incoming voice call...',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              // Actions
              Row(
                children: [
                  // Decline
                  GestureDetector(
                    onTap: widget.onDecline,
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.call_end,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Accept
                  GestureDetector(
                    onTap: widget.onAccept,
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: const BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        widget.isVideoCall ? Icons.videocam : Icons.call,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Call ended summary dialog
class CallEndedDialog extends StatelessWidget {
  final String recipientName;
  final Duration duration;
  final bool wasDeclined;
  final VoidCallback? onCallBack;
  final VoidCallback? onMessage;

  const CallEndedDialog({
    super.key,
    required this.recipientName,
    required this.duration,
    this.wasDeclined = false,
    this.onCallBack,
    this.onMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.grey.shade900,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: wasDeclined
                    ? Colors.red.withValues(alpha: 0.2)
                    : Colors.blue.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                wasDeclined ? Icons.call_end : Icons.call,
                size: 32,
                color: wasDeclined ? Colors.red.shade300 : Colors.blue.shade300,
              ),
            ),
            const SizedBox(height: 16),
            // Title
            Text(
              wasDeclined ? 'Call Declined' : 'Call Ended',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            // Details
            Text(
              wasDeclined
                  ? '$recipientName didn\'t answer'
                  : 'Call with $recipientName',
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withValues(alpha: 0.6),
              ),
            ),
            if (!wasDeclined && duration.inSeconds > 0) ...[
              const SizedBox(height: 4),
              Text(
                _formatDuration(duration),
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.white.withValues(alpha: 0.6),
                ),
              ),
            ],
            const SizedBox(height: 24),
            // Actions
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onMessage?.call();
                    },
                    icon: const Icon(Icons.message),
                    label: const Text('Message'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onCallBack?.call();
                    },
                    icon: const Icon(Icons.call),
                    label: const Text('Call Back'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade600,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    if (minutes > 0) {
      return '$minutes min $seconds sec';
    }
    return '$seconds seconds';
  }
}
