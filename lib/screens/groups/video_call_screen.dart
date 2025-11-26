import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:ui';
import 'dart:async';

/// FaceTime/WhatsApp-style video call screen
/// Professional UI with camera preview, effects, and controls
class VideoCallScreen extends StatefulWidget {
  final String recipientId;
  final String recipientName;
  final String? recipientAvatar;
  final bool isGroupCall;
  final List<VideoCallParticipant>? participants;
  final bool isIncoming;
  final VoidCallback? onEndCall;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;
  final VoidCallback? onFlipCamera;
  final VoidCallback? onMuteToggle;
  final VoidCallback? onVideoToggle;

  const VideoCallScreen({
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
    this.onFlipCamera,
    this.onMuteToggle,
    this.onVideoToggle,
  });

  @override
  State<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends State<VideoCallScreen>
    with TickerProviderStateMixin {
  late AnimationController _controlsController;
  late Animation<double> _controlsFadeAnimation;

  VideoCallState _callState = VideoCallState.connecting;
  Duration _callDuration = Duration.zero;
  Timer? _durationTimer;
  Timer? _hideControlsTimer;

  bool _isMuted = false;
  bool _isVideoOff = false;
  bool _isFrontCamera = true;
  bool _showControls = true;
  bool _isPiPMode = false;
  bool _isScreenSharing = false;

  // Draggable local video preview position
  Offset _localVideoPosition = const Offset(0, 0);
  late Size _screenSize;

  // Effect filters
  VideoEffect _currentEffect = VideoEffect.none;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    _controlsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _controlsFadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controlsController, curve: Curves.easeOut),
    );
    _controlsController.forward();

    if (!widget.isIncoming) {
      _startCall();
    }

    _startHideControlsTimer();
  }

  void _startCall() {
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _callState = VideoCallState.ringing);
      }
    });

    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && _callState == VideoCallState.ringing) {
        _onCallConnected();
      }
    });
  }

  void _onCallConnected() {
    setState(() => _callState = VideoCallState.connected);
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _callDuration += const Duration(seconds: 1);
        });
      }
    });
    HapticFeedback.mediumImpact();
  }

  void _startHideControlsTimer() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _showControls && _callState == VideoCallState.connected) {
        _toggleControls();
      }
    });
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) {
      _controlsController.forward();
      _startHideControlsTimer();
    } else {
      _controlsController.reverse();
    }
  }

  @override
  void dispose() {
    _controlsController.dispose();
    _durationTimer?.cancel();
    _hideControlsTimer?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  void _toggleMute() {
    HapticFeedback.selectionClick();
    setState(() => _isMuted = !_isMuted);
    widget.onMuteToggle?.call();
  }

  void _toggleVideo() {
    HapticFeedback.selectionClick();
    setState(() => _isVideoOff = !_isVideoOff);
    widget.onVideoToggle?.call();
  }

  void _flipCamera() {
    HapticFeedback.selectionClick();
    setState(() => _isFrontCamera = !_isFrontCamera);
    widget.onFlipCamera?.call();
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

  void _togglePiP() {
    HapticFeedback.selectionClick();
    setState(() => _isPiPMode = !_isPiPMode);
    if (_isPiPMode) {
      // Minimize call to floating overlay - requires native implementation
      // For iOS: ReplayKit + CallKit integration
      // For Android: PiP mode via AndroidManifest + Activity configuration
      // Currently showing minimized call banner as fallback
      Navigator.of(context).pop({'minimized': true, 'callState': _callState});
    }
  }

  void _toggleScreenShare() {
    HapticFeedback.selectionClick();
    setState(() => _isScreenSharing = !_isScreenSharing);
  }

  void _showEffectsPanel() {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildEffectsPanel(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: _toggleControls,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Remote video (full screen)
            _buildRemoteVideo(),
            // Local video preview (PiP)
            _buildLocalVideoPreview(),
            // Participant grid (group calls)
            if (widget.isGroupCall && _callState == VideoCallState.connected)
              _buildParticipantGrid(),
            // Controls overlay
            if (_showControls || _callState != VideoCallState.connected)
              FadeTransition(
                opacity: _controlsFadeAnimation,
                child: _buildControlsOverlay(),
              ),
            // Incoming call overlay
            if (widget.isIncoming && _callState != VideoCallState.connected)
              _buildIncomingOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildRemoteVideo() {
    // Remote video view - integrate with WebRTC/Agora here
    // When integrating with flutter_webrtc, replace Container with RTCVideoView
    // When integrating with Agora, use AgoraVideoView with remote uid
    if (_callState != VideoCallState.connected) {
      // Show avatar while connecting
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.grey.shade900,
              Colors.black,
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Pulsing avatar
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 1.0, end: 1.1),
                duration: const Duration(milliseconds: 800),
                builder: (context, scale, child) {
                  return Transform.scale(
                    scale: _callState == VideoCallState.ringing ? scale : 1.0,
                    child: CircleAvatar(
                      radius: 70,
                      backgroundImage: widget.recipientAvatar != null
                          ? CachedNetworkImageProvider(widget.recipientAvatar!)
                          : null,
                      backgroundColor: Colors.grey.shade800,
                      child: widget.recipientAvatar == null
                          ? Text(
                              widget.recipientName[0].toUpperCase(),
                              style: const TextStyle(
                                fontSize: 50,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            )
                          : null,
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
              Text(
                widget.recipientName,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _getStatusText(),
                style: TextStyle(
                  fontSize: 16,
                  color: _getStatusColor(),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Connected - show video container with effect
    return Container(
      color: Colors.grey.shade900,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Remote video integration point - replace with RTCVideoView/AgoraVideoView
          Center(
            child: Icon(
              Icons.person,
              size: 200,
              color: Colors.white.withValues(alpha: 0.2),
            ),
          ),
          // Effect overlay
          if (_currentEffect != VideoEffect.none) _buildEffectOverlay(),
        ],
      ),
    );
  }

  Widget _buildEffectOverlay() {
    switch (_currentEffect) {
      case VideoEffect.blur:
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(color: Colors.transparent),
        );
      case VideoEffect.dim:
        return Container(color: Colors.black.withValues(alpha: 0.5));
      case VideoEffect.vivid:
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.purple.withValues(alpha: 0.2),
                Colors.blue.withValues(alpha: 0.2),
              ],
            ),
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildLocalVideoPreview() {
    if (_isVideoOff) return const SizedBox.shrink();

    _screenSize = MediaQuery.of(context).size;
    final previewWidth = 120.0;
    final previewHeight = 170.0;
    final padding = 16.0;
    final topPadding = MediaQuery.of(context).padding.top + 60;

    // Initialize position on first build
    if (_localVideoPosition == Offset.zero) {
      _localVideoPosition = Offset(
        _screenSize.width - previewWidth - padding,
        topPadding,
      );
    }

    return Positioned(
      left: _localVideoPosition.dx,
      top: _localVideoPosition.dy,
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            // Calculate new position with bounds checking
            final newX = (_localVideoPosition.dx + details.delta.dx)
                .clamp(padding, _screenSize.width - previewWidth - padding);
            final newY = (_localVideoPosition.dy + details.delta.dy)
                .clamp(topPadding, _screenSize.height - previewHeight - 200);
            _localVideoPosition = Offset(newX, newY);
          });
        },
        onPanEnd: (details) {
          // Snap to nearest edge for better UX
          HapticFeedback.selectionClick();
          final centerX = _localVideoPosition.dx + previewWidth / 2;
          final screenCenterX = _screenSize.width / 2;

          setState(() {
            if (centerX < screenCenterX) {
              // Snap to left edge
              _localVideoPosition = Offset(padding, _localVideoPosition.dy);
            } else {
              // Snap to right edge
              _localVideoPosition = Offset(
                _screenSize.width - previewWidth - padding,
                _localVideoPosition.dy,
              );
            }
          });
        },
        onDoubleTap: () {
          // Swap local and remote video
          HapticFeedback.selectionClick();
        },
        child: Container(
          width: previewWidth,
          height: previewHeight,
          decoration: BoxDecoration(
            color: Colors.grey.shade800,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 10,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Local video view - integrate with camera/WebRTC here
                // When integrating with flutter_webrtc or agora_rtc_engine,
                // replace this Container with RTCVideoView or AgoraVideoView
                Container(
                  color: Colors.grey.shade900,
                  child: Center(
                    child: Icon(
                      Icons.person,
                      size: 50,
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                ),
                // Muted indicator
                if (_isMuted)
                  Positioned(
                    bottom: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.mic_off,
                        size: 12,
                        color: Colors.white,
                      ),
                    ),
                  ),
                // Flip camera button
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: _flipCamera,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.flip_camera_ios,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildParticipantGrid() {
    if (widget.participants == null || widget.participants!.isEmpty) {
      return const SizedBox.shrink();
    }

    final participants = widget.participants!;
    final crossAxisCount = participants.length <= 2 ? 1 : 2;

    return Positioned.fill(
      child: GridView.builder(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 60,
          bottom: 200,
          left: 8,
          right: 8,
        ),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 3 / 4,
        ),
        itemCount: participants.length,
        itemBuilder: (context, index) {
          return _buildParticipantTile(participants[index]);
        },
      ),
    );
  }

  Widget _buildParticipantTile(VideoCallParticipant participant) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: BorderRadius.circular(12),
        border: participant.isSpeaking
            ? Border.all(color: Colors.green, width: 3)
            : null,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Video or avatar
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: participant.isVideoOn
                ? Container(
                    color: Colors.grey.shade800,
                    child: Center(
                      child: Icon(
                        Icons.person,
                        size: 60,
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                  )
                : Container(
                    color: Colors.grey.shade800,
                    child: Center(
                      child: CircleAvatar(
                        radius: 40,
                        backgroundImage: participant.avatar != null
                            ? CachedNetworkImageProvider(participant.avatar!)
                            : null,
                        backgroundColor: Colors.grey.shade700,
                        child: participant.avatar == null
                            ? Text(
                                participant.name[0],
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
          ),
          // Name and status
          Positioned(
            bottom: 8,
            left: 8,
            right: 8,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    participant.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (participant.isMuted)
                  const Icon(
                    Icons.mic_off,
                    size: 14,
                    color: Colors.red,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsOverlay() {
    return Stack(
      children: [
        // Top bar
        _buildTopBar(),
        // Bottom controls
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: _buildBottomControls(),
        ),
      ],
    );
  }

  Widget _buildTopBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 8,
          left: 16,
          right: 16,
          bottom: 8,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.7),
              Colors.transparent,
            ],
          ),
        ),
        child: Row(
          children: [
            // Minimize
            IconButton(
              onPressed: _togglePiP,
              icon: Icon(
                Icons.picture_in_picture_alt,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
            const Spacer(),
            // Call info
            Column(
              children: [
                Text(
                  widget.recipientName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                if (_callState == VideoCallState.connected)
                  Text(
                    _formatDuration(_callDuration),
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
              ],
            ),
            const Spacer(),
            // Effects
            IconButton(
              onPressed: _showEffectsPanel,
              icon: Icon(
                Icons.auto_awesome,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomControls() {
    return Container(
      padding: EdgeInsets.only(
        top: 20,
        bottom: MediaQuery.of(context).padding.bottom + 20,
        left: 20,
        right: 20,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.black.withValues(alpha: 0.8),
            Colors.transparent,
          ],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Main controls
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Flip camera
              _buildControlButton(
                icon: Icons.flip_camera_ios,
                label: 'Flip',
                onPressed: _flipCamera,
              ),
              // Video toggle
              _buildControlButton(
                icon: _isVideoOff ? Icons.videocam_off : Icons.videocam,
                label: _isVideoOff ? 'Video Off' : 'Video',
                isActive: _isVideoOff,
                activeColor: Colors.red,
                onPressed: _toggleVideo,
              ),
              // Mute
              _buildControlButton(
                icon: _isMuted ? Icons.mic_off : Icons.mic,
                label: _isMuted ? 'Unmute' : 'Mute',
                isActive: _isMuted,
                activeColor: Colors.red,
                onPressed: _toggleMute,
              ),
              // Screen share
              _buildControlButton(
                icon: Icons.screen_share,
                label: 'Share',
                isActive: _isScreenSharing,
                onPressed: _toggleScreenShare,
              ),
            ],
          ),
          const SizedBox(height: 20),
          // End call button
          GestureDetector(
            onTap: _endCall,
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withValues(alpha: 0.5),
                    blurRadius: 15,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Icon(
                Icons.call_end,
                color: Colors.white,
                size: 32,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    bool isActive = false,
    Color? activeColor,
    VoidCallback? onPressed,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: isActive
                  ? (activeColor ?? Colors.white)
                  : Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: isActive ? Colors.white : Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIncomingOverlay() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.8),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(),
              // Avatar
              CircleAvatar(
                radius: 70,
                backgroundImage: widget.recipientAvatar != null
                    ? CachedNetworkImageProvider(widget.recipientAvatar!)
                    : null,
                backgroundColor: Colors.grey.shade800,
                child: widget.recipientAvatar == null
                    ? Text(
                        widget.recipientName[0],
                        style: const TextStyle(
                          fontSize: 50,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 24),
              Text(
                widget.recipientName,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Video Call',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white70,
                ),
              ),
              const Spacer(),
              // Actions
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 60),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Decline
                    _buildIncomingButton(
                      icon: Icons.call_end,
                      color: Colors.red,
                      label: 'Decline',
                      onPressed: _declineCall,
                    ),
                    // Accept
                    _buildIncomingButton(
                      icon: Icons.videocam,
                      color: Colors.green,
                      label: 'Accept',
                      onPressed: _acceptCall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 50),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIncomingButton({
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

  Widget _buildEffectsPanel() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade600,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Video Effects',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 20),
          // Effects grid
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildEffectOption(VideoEffect.none, 'None', Icons.block),
              _buildEffectOption(VideoEffect.blur, 'Blur', Icons.blur_on),
              _buildEffectOption(VideoEffect.dim, 'Dim', Icons.brightness_low),
              _buildEffectOption(
                  VideoEffect.vivid, 'Vivid', Icons.auto_awesome),
            ],
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 20),
        ],
      ),
    );
  }

  Widget _buildEffectOption(VideoEffect effect, String label, IconData icon) {
    final isSelected = _currentEffect == effect;
    return GestureDetector(
      onTap: () {
        setState(() => _currentEffect = effect);
        Navigator.pop(context);
      },
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: isSelected
                  ? Colors.blue.withValues(alpha: 0.3)
                  : Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border:
                  isSelected ? Border.all(color: Colors.blue, width: 2) : null,
            ),
            child: Icon(
              icon,
              color: isSelected ? Colors.blue.shade300 : Colors.white70,
              size: 28,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: isSelected ? Colors.blue.shade300 : Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  String _getStatusText() {
    switch (_callState) {
      case VideoCallState.connecting:
        return 'Connecting...';
      case VideoCallState.ringing:
        return 'Ringing...';
      case VideoCallState.connected:
        return 'Video call';
      case VideoCallState.ended:
        return 'Call ended';
    }
  }

  Color _getStatusColor() {
    switch (_callState) {
      case VideoCallState.connecting:
        return Colors.amber;
      case VideoCallState.ringing:
        return Colors.blue.shade300;
      case VideoCallState.connected:
        return Colors.green.shade300;
      case VideoCallState.ended:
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

enum VideoCallState {
  connecting,
  ringing,
  connected,
  ended,
}

enum VideoEffect {
  none,
  blur,
  dim,
  vivid,
}

class VideoCallParticipant {
  final String id;
  final String name;
  final String? avatar;
  final bool isMuted;
  final bool isVideoOn;
  final bool isSpeaking;

  VideoCallParticipant({
    required this.id,
    required this.name,
    this.avatar,
    this.isMuted = false,
    this.isVideoOn = true,
    this.isSpeaking = false,
  });
}
