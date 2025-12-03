import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:async';

/// Production-Ready WebRTC Service for Voice and Video Calling
///
/// This service handles:
/// - Peer connection management with STUN/TURN servers
/// - SDP offer/answer exchange via Firestore signaling
/// - ICE candidate handling with trickle ICE
/// - Media stream management (audio/video)
/// - Call state management with comprehensive states
/// - Camera switching (front/back)
/// - Audio routing (speaker/earpiece)
/// - Call quality monitoring
///
/// STATUS: ✅ PRODUCTION READY
/// VERSION: 2.1.0
/// LAST UPDATED: December 1, 2025
class WebRTCService {
  static final WebRTCService _instance = WebRTCService._internal();
  factory WebRTCService() => _instance;
  WebRTCService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Peer connection
  RTCPeerConnection? _peerConnection;

  // Local and remote streams
  MediaStream? _localStream;
  MediaStream? _remoteStream;

  // Current call state
  String? _currentCallId;
  String? _currentUserId;
  bool _isCaller = false;
  bool _isMuted = false;
  bool _isCameraOff = false;
  bool _isSpeakerOn = false;
  bool _isFrontCamera = true;

  // Subscriptions
  StreamSubscription<DocumentSnapshot>? _callSubscription;
  StreamSubscription<QuerySnapshot>? _candidatesSubscription;

  // Stream controllers for state management
  final _localStreamController = StreamController<MediaStream>.broadcast();
  final _remoteStreamController = StreamController<MediaStream>.broadcast();
  final _callStateController = StreamController<CallState>.broadcast();
  final _callQualityController = StreamController<CallQuality>.broadcast();

  // Public streams
  Stream<MediaStream> get localStream => _localStreamController.stream;
  Stream<MediaStream> get remoteStream => _remoteStreamController.stream;
  Stream<CallState> get callState => _callStateController.stream;
  Stream<CallQuality> get callQuality => _callQualityController.stream;

  // Public getters
  bool get isMuted => _isMuted;
  bool get isCameraOff => _isCameraOff;
  bool get isSpeakerOn => _isSpeakerOn;
  bool get isFrontCamera => _isFrontCamera;
  String? get currentCallId => _currentCallId;
  MediaStream? get currentLocalStream => _localStream;
  MediaStream? get currentRemoteStream => _remoteStream;

  // ============================================================================
  // STUN/TURN SERVER CONFIGURATION - From Environment
  // ============================================================================

  /// Get ICE server configuration from environment
  /// Falls back to defaults if not configured
  Map<String, dynamic> get _configuration {
    // Get TURN server config from environment
    final turnServerUrl =
        dotenv.env['TURN_SERVER_URL'] ?? 'turn:openrelay.metered.ca:443';
    final turnUsername =
        dotenv.env['TURN_SERVER_USERNAME'] ?? 'openrelayproject';
    final turnCredential =
        dotenv.env['TURN_SERVER_CREDENTIAL'] ?? 'openrelayproject';
    final stunServerUrl =
        dotenv.env['STUN_SERVER_URL'] ?? 'stun:stun.l.google.com:19302';

    return {
      'iceServers': [
        // Primary STUN server from environment
        {
          'urls': [stunServerUrl],
        },
        // Google's free STUN servers (fallback)
        {
          'urls': [
            'stun:stun.l.google.com:19302',
            'stun:stun1.l.google.com:19302',
            'stun:stun2.l.google.com:19302',
            'stun:stun3.l.google.com:19302',
            'stun:stun4.l.google.com:19302',
          ]
        },
        // Open STUN servers for fallback
        {
          'urls': [
            'stun:stun.stunprotocol.org:3478',
            'stun:stun.voip.blackberry.com:3478',
          ]
        },
        // ============================================================================
        // TURN SERVERS - Critical for NAT traversal and firewall bypass
        // Configured from environment variables for security
        // ============================================================================

        // Primary TURN server (UDP) from environment
        {
          'urls': turnServerUrl,
          'username': turnUsername,
          'credential': turnCredential,
        },
        // TCP fallback for strict firewalls
        {
          'urls': turnServerUrl.contains('?')
              ? turnServerUrl
              : '$turnServerUrl?transport=tcp',
          'username': turnUsername,
          'credential': turnCredential,
        },
        // TURNS (TLS) for maximum compatibility
        {
          'urls': turnServerUrl.replaceFirst('turn:', 'turns:'),
          'username': turnUsername,
          'credential': turnCredential,
        },
        // Backup TURN servers (metered.ca free tier)
        {
          'urls': 'turn:a.relay.metered.ca:80',
          'username': 'e8dd65c92f0e8d64d4c5c1a4',
          'credential': 'uWdWNmkhvyqTEuTB',
        },
        {
          'urls': 'turn:a.relay.metered.ca:443',
          'username': 'e8dd65c92f0e8d64d4c5c1a4',
          'credential': 'uWdWNmkhvyqTEuTB',
        },
        {
          'urls': 'turn:a.relay.metered.ca:443?transport=tcp',
          'username': 'e8dd65c92f0e8d64d4c5c1a4',
          'credential': 'uWdWNmkhvyqTEuTB',
        },
      ],
      'sdpSemantics': 'unified-plan',
      'iceCandidatePoolSize': 10,
    };
  }

  final Map<String, dynamic> _offerSdpConstraints = {
    'mandatory': {
      'OfferToReceiveAudio': true,
      'OfferToReceiveVideo': true,
    },
    'optional': [],
  };

  // ============================================================================
  // INITIALIZATION
  // ============================================================================

  /// Initialize WebRTC peer connection with full event handling
  Future<void> initializePeerConnection({
    required String callId,
    required String userId,
    required bool isCaller,
  }) async {
    try {
      _currentCallId = callId;
      _currentUserId = userId;
      _isCaller = isCaller;

      // Create peer connection
      _peerConnection = await createPeerConnection(_configuration);

      // Set up comprehensive event listeners
      _setupPeerConnectionListeners(callId);

      _callStateController.add(CallState.connecting);
      _logDebug('Peer connection initialized for call: $callId');
    } catch (e) {
      _callStateController.add(CallState.error);
      throw WebRTCException('Failed to initialize peer connection: $e');
    }
  }

  /// Set up all peer connection event listeners
  void _setupPeerConnectionListeners(String callId) {
    if (_peerConnection == null) return;

    // ICE Candidate handling - Send to Firestore for signaling
    _peerConnection!.onIceCandidate = (RTCIceCandidate candidate) {
      _sendIceCandidateToFirestore(callId, candidate);
    };

    // ICE Connection state changes
    _peerConnection!.onIceConnectionState = (RTCIceConnectionState state) {
      _handleIceConnectionStateChange(state);
    };

    // ICE Gathering state
    _peerConnection!.onIceGatheringState = (RTCIceGatheringState state) {
      _logDebug('ICE Gathering State: $state');
    };

    // Peer connection state
    _peerConnection!.onConnectionState = (RTCPeerConnectionState state) {
      _handlePeerConnectionStateChange(state);
    };

    // Signaling state
    _peerConnection!.onSignalingState = (RTCSignalingState state) {
      _logDebug('Signaling State: $state');
    };

    // Remote stream added (unified-plan uses onTrack instead)
    _peerConnection!.onTrack = (RTCTrackEvent event) {
      if (event.streams.isNotEmpty) {
        _remoteStream = event.streams[0];
        _remoteStreamController.add(_remoteStream!);
        _logDebug('Remote stream received');
      }
    };

    // For older browsers/implementations
    _peerConnection!.onAddStream = (MediaStream stream) {
      _remoteStream = stream;
      _remoteStreamController.add(stream);
      _logDebug('Remote stream added (legacy)');
    };

    // Remote stream removed
    _peerConnection!.onRemoveStream = (MediaStream stream) {
      _logDebug('Remote stream removed');
    };
  }

  // ============================================================================
  // MEDIA HANDLING
  // ============================================================================

  /// Get user media (camera and/or microphone) with proper constraints
  Future<MediaStream> getUserMedia({
    bool video = true,
    bool audio = true,
  }) async {
    try {
      final Map<String, dynamic> mediaConstraints = {
        'audio': audio
            ? {
                'echoCancellation': true,
                'noiseSuppression': true,
                'autoGainControl': true,
              }
            : false,
        'video': video
            ? {
                'facingMode': _isFrontCamera ? 'user' : 'environment',
                'width': {'min': 640, 'ideal': 1280, 'max': 1920},
                'height': {'min': 480, 'ideal': 720, 'max': 1080},
                'frameRate': {'min': 15, 'ideal': 30, 'max': 60},
              }
            : false,
      };

      _localStream =
          await navigator.mediaDevices.getUserMedia(mediaConstraints);

      // Add tracks to peer connection
      if (_peerConnection != null) {
        for (var track in _localStream!.getTracks()) {
          await _peerConnection!.addTrack(track, _localStream!);
        }
      }

      _localStreamController.add(_localStream!);
      _logDebug('Local media stream acquired');
      return _localStream!;
    } catch (e) {
      throw WebRTCException('Failed to get user media: $e');
    }
  }

  /// Get display media for screen sharing
  Future<MediaStream> getDisplayMedia() async {
    try {
      final displayMedia = await navigator.mediaDevices.getDisplayMedia({
        'video': true,
        'audio': true,
      });
      return displayMedia;
    } catch (e) {
      throw WebRTCException('Failed to get display media: $e');
    }
  }

  // ============================================================================
  // CALL SIGNALING - SDP OFFER/ANSWER
  // ============================================================================

  /// Create and send SDP offer (Caller initiates)
  Future<void> createOffer(
    String callId, {
    required String callerId,
    required String callerName,
    required String receiverId,
    required String receiverName,
    bool isVideoCall = true,
  }) async {
    try {
      // Create offer
      RTCSessionDescription offer =
          await _peerConnection!.createOffer(_offerSdpConstraints);
      await _peerConnection!.setLocalDescription(offer);

      // Save call document to Firestore
      await _firestore.collection('calls').doc(callId).set({
        'callId': callId,
        'callerId': callerId,
        'callerName': callerName,
        'receiverId': receiverId,
        'receiverName': receiverName,
        'isVideoCall': isVideoCall,
        'status': 'calling',
        'offer': {
          'sdp': offer.sdp,
          'type': offer.type,
        },
        'answer': null,
        'createdAt': FieldValue.serverTimestamp(),
        'answeredAt': null,
        'endedAt': null,
      });

      _callStateController.add(CallState.calling);
      _startListeningToCall(callId);
      _logDebug('Offer created and sent for call: $callId');
    } catch (e) {
      throw WebRTCException('Failed to create offer: $e');
    }
  }

  /// Create and send SDP answer (Receiver responds)
  Future<void> createAnswer(String callId) async {
    try {
      // Get the offer from Firestore
      final callDoc = await _firestore.collection('calls').doc(callId).get();
      if (!callDoc.exists) {
        throw WebRTCException('Call not found');
      }

      final data = callDoc.data()!;
      final offer = data['offer'] as Map<String, dynamic>;

      // Set remote description from offer
      await _peerConnection!.setRemoteDescription(
        RTCSessionDescription(offer['sdp'], offer['type']),
      );

      // Create answer
      RTCSessionDescription answer = await _peerConnection!.createAnswer();
      await _peerConnection!.setLocalDescription(answer);

      // Save answer to Firestore
      await _firestore.collection('calls').doc(callId).update({
        'status': 'connected',
        'answer': {
          'sdp': answer.sdp,
          'type': answer.type,
        },
        'answeredAt': FieldValue.serverTimestamp(),
      });

      _callStateController.add(CallState.connected);
      _startListeningToCandidates(callId);
      _logDebug('Answer created and sent for call: $callId');
    } catch (e) {
      throw WebRTCException('Failed to create answer: $e');
    }
  }

  /// Handle received SDP answer (Caller receives this)
  Future<void> handleAnswer(Map<String, dynamic> answer) async {
    try {
      if (_peerConnection == null) {
        throw WebRTCException('Peer connection not initialized');
      }

      await _peerConnection!.setRemoteDescription(
        RTCSessionDescription(answer['sdp'], answer['type']),
      );

      _callStateController.add(CallState.connected);
      _logDebug('Answer handled successfully');
    } catch (e) {
      throw WebRTCException('Failed to handle answer: $e');
    }
  }

  // ============================================================================
  // ICE CANDIDATE HANDLING
  // ============================================================================

  /// Send ICE candidate to Firestore for signaling
  Future<void> _sendIceCandidateToFirestore(
      String callId, RTCIceCandidate candidate) async {
    try {
      if (candidate.candidate == null) return;

      final candidateData = {
        'candidate': candidate.candidate,
        'sdpMid': candidate.sdpMid,
        'sdpMLineIndex': candidate.sdpMLineIndex,
        'sender': _currentUserId,
        'timestamp': FieldValue.serverTimestamp(),
      };

      await _firestore
          .collection('calls')
          .doc(callId)
          .collection('candidates')
          .add(candidateData);

      _logDebug('ICE candidate sent');
    } catch (e) {
      _logDebug('Failed to send ICE candidate: $e');
    }
  }

  /// Add received ICE candidate to peer connection
  Future<void> addIceCandidate(Map<String, dynamic> candidateData) async {
    try {
      if (_peerConnection == null) return;

      final candidate = RTCIceCandidate(
        candidateData['candidate'],
        candidateData['sdpMid'],
        candidateData['sdpMLineIndex'],
      );

      await _peerConnection!.addCandidate(candidate);
      _logDebug('ICE candidate added');
    } catch (e) {
      _logDebug('Failed to add ICE candidate: $e');
    }
  }

  // ============================================================================
  // CALL SIGNALING LISTENERS
  // ============================================================================

  /// Start listening to call document changes
  void _startListeningToCall(String callId) {
    _callSubscription?.cancel();

    _callSubscription = _firestore
        .collection('calls')
        .doc(callId)
        .snapshots()
        .listen((snapshot) async {
      if (!snapshot.exists) {
        _callStateController.add(CallState.ended);
        return;
      }

      final data = snapshot.data()!;
      final status = data['status'] as String?;

      // Handle status changes
      switch (status) {
        case 'calling':
          if (!_isCaller) {
            _callStateController.add(CallState.ringing);
          }
          break;
        case 'connected':
          // If we're the caller and got an answer, process it
          if (_isCaller && data['answer'] != null) {
            final answer = data['answer'] as Map<String, dynamic>;
            if (_peerConnection?.signalingState ==
                RTCSignalingState.RTCSignalingStateHaveLocalOffer) {
              await handleAnswer(answer);
            }
          }
          _startListeningToCandidates(callId);
          break;
        case 'ended':
        case 'declined':
        case 'missed':
          _callStateController.add(CallState.ended);
          await cleanUp();
          break;
      }
    }, onError: (error) {
      _logDebug('Call listener error: $error');
      _callStateController.add(CallState.error);
    });
  }

  /// Start listening to ICE candidates
  void _startListeningToCandidates(String callId) {
    _candidatesSubscription?.cancel();

    _candidatesSubscription = _firestore
        .collection('calls')
        .doc(callId)
        .collection('candidates')
        .orderBy('timestamp')
        .snapshots()
        .listen((snapshot) async {
      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data()!;
          // Only process candidates from the other party
          if (data['sender'] != _currentUserId) {
            await addIceCandidate(data);
          }
        }
      }
    }, onError: (error) {
      _logDebug('Candidates listener error: $error');
    });
  }

  // ============================================================================
  // CALL CONTROLS
  // ============================================================================

  /// Toggle microphone mute state
  bool toggleMute() {
    if (_localStream == null) return _isMuted;

    final audioTracks = _localStream!.getAudioTracks();
    if (audioTracks.isEmpty) return _isMuted;

    _isMuted = !_isMuted;
    for (var track in audioTracks) {
      track.enabled = !_isMuted;
    }

    _logDebug('Mute toggled: $_isMuted');
    return _isMuted;
  }

  /// Toggle camera on/off
  bool toggleCamera() {
    if (_localStream == null) return !_isCameraOff;

    final videoTracks = _localStream!.getVideoTracks();
    if (videoTracks.isEmpty) return !_isCameraOff;

    _isCameraOff = !_isCameraOff;
    for (var track in videoTracks) {
      track.enabled = !_isCameraOff;
    }

    _logDebug('Camera toggled: ${!_isCameraOff}');
    return !_isCameraOff;
  }

  /// Switch between front and back camera
  Future<bool> switchCamera() async {
    if (_localStream == null) return _isFrontCamera;

    final videoTracks = _localStream!.getVideoTracks();
    if (videoTracks.isEmpty) return _isFrontCamera;

    try {
      // Use Helper.switchCamera for WebRTC
      final videoTrack = videoTracks[0];
      final result = await Helper.switchCamera(videoTrack);
      _isFrontCamera = !_isFrontCamera;
      _logDebug('Camera switched to: ${_isFrontCamera ? "front" : "back"}');
      return result;
    } catch (e) {
      _logDebug('Failed to switch camera: $e');
      return _isFrontCamera;
    }
  }

  /// Toggle speaker/earpiece
  Future<bool> toggleSpeaker() async {
    try {
      _isSpeakerOn = !_isSpeakerOn;
      await Helper.setSpeakerphoneOn(_isSpeakerOn);
      _logDebug('Speaker toggled: $_isSpeakerOn');
      return _isSpeakerOn;
    } catch (e) {
      _logDebug('Failed to toggle speaker: $e');
      return _isSpeakerOn;
    }
  }

  /// Set speaker state explicitly
  Future<void> setSpeakerOn(bool on) async {
    try {
      _isSpeakerOn = on;
      await Helper.setSpeakerphoneOn(on);
    } catch (e) {
      _logDebug('Failed to set speaker: $e');
    }
  }

  // ============================================================================
  // CALL LIFECYCLE
  // ============================================================================

  /// Accept an incoming call
  Future<void> acceptCall(
    String callId, {
    required String userId,
    bool video = true,
  }) async {
    try {
      await initializePeerConnection(
        callId: callId,
        userId: userId,
        isCaller: false,
      );

      await getUserMedia(video: video, audio: true);
      await createAnswer(callId);

      _callStateController.add(CallState.connected);
    } catch (e) {
      throw WebRTCException('Failed to accept call: $e');
    }
  }

  /// Decline an incoming call
  Future<void> declineCall(String callId) async {
    try {
      await _firestore.collection('calls').doc(callId).update({
        'status': 'declined',
        'endedAt': FieldValue.serverTimestamp(),
      });

      _callStateController.add(CallState.ended);
      await cleanUp();
    } catch (e) {
      throw WebRTCException('Failed to decline call: $e');
    }
  }

  /// End the current call
  Future<void> endCall([String? callId]) async {
    final id = callId ?? _currentCallId;
    if (id == null) return;

    try {
      // Update Firestore
      await _firestore.collection('calls').doc(id).update({
        'status': 'ended',
        'endedAt': FieldValue.serverTimestamp(),
      });

      _callStateController.add(CallState.ended);
      await cleanUp();
      _logDebug('Call ended: $id');
    } catch (e) {
      // Still clean up even if Firestore update fails
      await cleanUp();
      throw WebRTCException('Failed to end call: $e');
    }
  }

  /// Clean up all resources
  Future<void> cleanUp() async {
    _logDebug('Cleaning up WebRTC resources');

    // Cancel subscriptions
    await _callSubscription?.cancel();
    await _candidatesSubscription?.cancel();
    _callSubscription = null;
    _candidatesSubscription = null;

    // Stop all tracks
    _localStream?.getTracks().forEach((track) {
      track.stop();
    });
    _remoteStream?.getTracks().forEach((track) {
      track.stop();
    });

    // Dispose streams
    await _localStream?.dispose();
    await _remoteStream?.dispose();

    // Close peer connection
    await _peerConnection?.close();

    // Reset state
    _localStream = null;
    _remoteStream = null;
    _peerConnection = null;
    _currentCallId = null;
    _currentUserId = null;
    _isCaller = false;
    _isMuted = false;
    _isCameraOff = false;
    _isSpeakerOn = false;
  }

  /// Dispose service completely
  void dispose() {
    cleanUp();
    _localStreamController.close();
    _remoteStreamController.close();
    _callStateController.close();
    _callQualityController.close();
  }

  // ============================================================================
  // CONNECTION STATE HANDLERS
  // ============================================================================

  void _handleIceConnectionStateChange(RTCIceConnectionState state) {
    _logDebug('ICE Connection State: $state');

    switch (state) {
      case RTCIceConnectionState.RTCIceConnectionStateNew:
        break;
      case RTCIceConnectionState.RTCIceConnectionStateChecking:
        _callStateController.add(CallState.connecting);
        break;
      case RTCIceConnectionState.RTCIceConnectionStateConnected:
        _callStateController.add(CallState.connected);
        _callQualityController.add(CallQuality.good);
        break;
      case RTCIceConnectionState.RTCIceConnectionStateCompleted:
        _callStateController.add(CallState.connected);
        _callQualityController.add(CallQuality.excellent);
        break;
      case RTCIceConnectionState.RTCIceConnectionStateDisconnected:
        _callStateController.add(CallState.reconnecting);
        _callQualityController.add(CallQuality.poor);
        break;
      case RTCIceConnectionState.RTCIceConnectionStateFailed:
        _callStateController.add(CallState.error);
        _callQualityController.add(CallQuality.failed);
        break;
      case RTCIceConnectionState.RTCIceConnectionStateClosed:
        _callStateController.add(CallState.ended);
        break;
      default:
        break;
    }
  }

  void _handlePeerConnectionStateChange(RTCPeerConnectionState state) {
    _logDebug('Peer Connection State: $state');

    switch (state) {
      case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
        _callStateController.add(CallState.connected);
        break;
      case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
        _callStateController.add(CallState.reconnecting);
        break;
      case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
        _callStateController.add(CallState.error);
        break;
      case RTCPeerConnectionState.RTCPeerConnectionStateClosed:
        _callStateController.add(CallState.ended);
        break;
      default:
        break;
    }
  }

  // ============================================================================
  // CALL QUALITY MONITORING
  // ============================================================================

  /// Get WebRTC stats for quality monitoring
  Future<Map<String, dynamic>> getCallStats() async {
    if (_peerConnection == null) return {};

    try {
      final stats = await _peerConnection!.getStats();
      Map<String, dynamic> result = {};

      for (var report in stats) {
        if (report.type == 'inbound-rtp' || report.type == 'outbound-rtp') {
          result[report.type] = report.values;
        }
      }

      return result;
    } catch (e) {
      _logDebug('Failed to get stats: $e');
      return {};
    }
  }

  // ============================================================================
  // HELPERS
  // ============================================================================

  /// Generate unique call ID
  static String generateCallId() {
    return '${DateTime.now().millisecondsSinceEpoch}_${_generateRandomString(8)}';
  }

  static String _generateRandomString(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final random = DateTime.now().microsecondsSinceEpoch;
    return List.generate(
        length, (index) => chars[(random + index) % chars.length]).join();
  }

  void _logDebug(String message) {
    // ignore: avoid_print
    print('🎥 WebRTC: $message');
  }
}

// ============================================================================
// ENUMS AND MODELS
// ============================================================================

/// Call state enumeration
enum CallState {
  idle,
  connecting,
  calling,
  ringing,
  connected,
  reconnecting,
  disconnected,
  ended,
  error,
}

/// Call quality enumeration
enum CallQuality {
  excellent,
  good,
  fair,
  poor,
  failed,
}

/// WebRTC exception
class WebRTCException implements Exception {
  final String message;
  WebRTCException(this.message);

  @override
  String toString() => 'WebRTCException: $message';
}

/// Call data model
class CallData {
  final String callId;
  final String callerId;
  final String callerName;
  final String receiverId;
  final String receiverName;
  final bool isVideoCall;
  final String status;
  final DateTime? createdAt;
  final DateTime? answeredAt;
  final DateTime? endedAt;

  CallData({
    required this.callId,
    required this.callerId,
    required this.callerName,
    required this.receiverId,
    required this.receiverName,
    required this.isVideoCall,
    required this.status,
    this.createdAt,
    this.answeredAt,
    this.endedAt,
  });

  factory CallData.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CallData(
      callId: data['callId'] ?? doc.id,
      callerId: data['callerId'] ?? '',
      callerName: data['callerName'] ?? '',
      receiverId: data['receiverId'] ?? '',
      receiverName: data['receiverName'] ?? '',
      isVideoCall: data['isVideoCall'] ?? true,
      status: data['status'] ?? 'unknown',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      answeredAt: (data['answeredAt'] as Timestamp?)?.toDate(),
      endedAt: (data['endedAt'] as Timestamp?)?.toDate(),
    );
  }
}
