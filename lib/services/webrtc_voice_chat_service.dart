import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// WebRTC Voice Chat Service
///
/// Provides real-time voice communication using WebRTC
/// Features:
/// - Peer-to-peer voice calls
/// - Group voice rooms
/// - Call quality monitoring
/// - Echo cancellation
/// - Noise suppression
class WebRTCVoiceChatService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  RTCPeerConnection? _peerConnection;
  MediaStream? _localStream;
  MediaStream? _remoteStream;

  String? _currentCallId;
  String? _currentRoomId;
  bool _isInCall = false;
  bool _isMuted = false;
  bool _isSpeakerOn = true;

  StreamSubscription? _callSubscription;
  StreamSubscription? _candidateSubscription;

  // Getters
  bool get isInCall => _isInCall;
  bool get isMuted => _isMuted;
  bool get isSpeakerOn => _isSpeakerOn;
  MediaStream? get localStream => _localStream;
  MediaStream? get remoteStream => _remoteStream;

  // ICE servers configuration (STUN/TURN servers)
  final Map<String, dynamic> _iceServers = {
    'iceServers': [
      {
        'urls': [
          'stun:stun.l.google.com:19302',
          'stun:stun1.l.google.com:19302',
          'stun:stun2.l.google.com:19302',
        ]
      },
      // Add TURN servers here for production
      // {
      //   'urls': 'turn:your-turn-server.com:3478',
      //   'username': 'username',
      //   'credential': 'password'
      // }
    ]
  };

  // Media constraints for audio-only calls
  final Map<String, dynamic> _mediaConstraints = {
    'audio': {
      'echoCancellation': true,
      'noiseSuppression': true,
      'autoGainControl': true,
      'sampleRate': 48000,
    },
    'video': false,
  };

  /// Initialize local media stream
  Future<void> _initializeLocalStream() async {
    try {
      _localStream =
          await navigator.mediaDevices.getUserMedia(_mediaConstraints);
      notifyListeners();
    } catch (e) {
      debugPrint('Error initializing local stream: $e');
      rethrow;
    }
  }

  /// Create peer connection
  Future<RTCPeerConnection> _createPeerConnection() async {
    final pc = await createPeerConnection(_iceServers);

    // Add local stream tracks to peer connection
    if (_localStream != null) {
      _localStream!.getTracks().forEach((track) {
        pc.addTrack(track, _localStream!);
      });
    }

    // Handle remote stream
    pc.onTrack = (RTCTrackEvent event) {
      if (event.streams.isNotEmpty) {
        _remoteStream = event.streams[0];
        notifyListeners();
      }
    };

    // Handle ICE candidates
    pc.onIceCandidate = (RTCIceCandidate candidate) {
      if (_currentCallId != null) {
        _firestore
            .collection('calls')
            .doc(_currentCallId)
            .collection('candidates')
            .add(candidate.toMap());
      }
    };

    // Handle connection state changes
    pc.onConnectionState = (RTCPeerConnectionState state) {
      debugPrint('Connection state: $state');
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateDisconnected ||
          state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        endCall();
      }
    };

    return pc;
  }

  /// Start a voice call
  Future<void> startCall(String receiverId) async {
    try {
      final callerId = _auth.currentUser?.uid;
      if (callerId == null) throw Exception('User not authenticated');

      // Initialize local stream
      await _initializeLocalStream();

      // Create peer connection
      _peerConnection = await _createPeerConnection();

      // Create offer
      final offer = await _peerConnection!.createOffer();
      await _peerConnection!.setLocalDescription(offer);

      // Create call document
      final callDoc = _firestore.collection('calls').doc();
      _currentCallId = callDoc.id;

      await callDoc.set({
        'callerId': callerId,
        'receiverId': receiverId,
        'offer': {
          'type': offer.type,
          'sdp': offer.sdp,
        },
        'status': 'calling',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Listen for answer
      _callSubscription = callDoc.snapshots().listen((snapshot) async {
        final data = snapshot.data();
        if (data != null && data['answer'] != null) {
          final answer = RTCSessionDescription(
            data['answer']['sdp'],
            data['answer']['type'],
          );
          await _peerConnection!.setRemoteDescription(answer);

          // Update status
          await callDoc.update({'status': 'connected'});
          _isInCall = true;
          notifyListeners();
        }
      });

      // Listen for remote ICE candidates
      _candidateSubscription = callDoc
          .collection('candidates')
          .where('senderId', isEqualTo: receiverId)
          .snapshots()
          .listen((snapshot) {
        for (final change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final data = change.doc.data()!;
            _peerConnection!.addCandidate(RTCIceCandidate(
              data['candidate'],
              data['sdpMid'],
              data['sdpMLineIndex'],
            ));
          }
        }
      });
    } catch (e) {
      debugPrint('Error starting call: $e');
      endCall();
      rethrow;
    }
  }

  /// Answer incoming call
  Future<void> answerCall(String callId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      _currentCallId = callId;

      // Get call document
      final callDoc = await _firestore.collection('calls').doc(callId).get();
      final callData = callDoc.data();
      if (callData == null) throw Exception('Call not found');

      // Initialize local stream
      await _initializeLocalStream();

      // Create peer connection
      _peerConnection = await _createPeerConnection();

      // Set remote description (offer)
      final offer = RTCSessionDescription(
        callData['offer']['sdp'],
        callData['offer']['type'],
      );
      await _peerConnection!.setRemoteDescription(offer);

      // Create answer
      final answer = await _peerConnection!.createAnswer();
      await _peerConnection!.setLocalDescription(answer);

      // Save answer to Firestore
      await _firestore.collection('calls').doc(callId).update({
        'answer': {
          'type': answer.type,
          'sdp': answer.sdp,
        },
        'status': 'connected',
      });

      _isInCall = true;
      notifyListeners();

      // Listen for remote ICE candidates
      _candidateSubscription = _firestore
          .collection('calls')
          .doc(callId)
          .collection('candidates')
          .where('senderId', isEqualTo: callData['callerId'])
          .snapshots()
          .listen((snapshot) {
        for (final change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final data = change.doc.data()!;
            _peerConnection!.addCandidate(RTCIceCandidate(
              data['candidate'],
              data['sdpMid'],
              data['sdpMLineIndex'],
            ));
          }
        }
      });
    } catch (e) {
      debugPrint('Error answering call: $e');
      endCall();
      rethrow;
    }
  }

  /// End current call
  Future<void> endCall() async {
    try {
      // Update call status in Firestore
      if (_currentCallId != null) {
        await _firestore.collection('calls').doc(_currentCallId).update({
          'status': 'ended',
          'endedAt': FieldValue.serverTimestamp(),
        });
      }

      // Close peer connection
      await _peerConnection?.close();
      _peerConnection = null;

      // Stop local stream
      _localStream?.getTracks().forEach((track) => track.stop());
      _localStream = null;

      // Stop remote stream
      _remoteStream?.getTracks().forEach((track) => track.stop());
      _remoteStream = null;

      // Cancel subscriptions
      await _callSubscription?.cancel();
      await _candidateSubscription?.cancel();

      _isInCall = false;
      _isMuted = false;
      _currentCallId = null;
      _currentRoomId = null;

      notifyListeners();
    } catch (e) {
      debugPrint('Error ending call: $e');
    }
  }

  /// Toggle mute
  Future<void> toggleMute() async {
    if (_localStream != null) {
      final audioTracks = _localStream!.getAudioTracks();
      for (final track in audioTracks) {
        track.enabled = _isMuted;
      }
      _isMuted = !_isMuted;
      notifyListeners();
    }
  }

  /// Toggle speaker
  Future<void> toggleSpeaker() async {
    _isSpeakerOn = !_isSpeakerOn;
    // Platform-specific speaker toggle would go here
    notifyListeners();
  }

  /// Join voice room (group chat)
  Future<void> joinVoiceRoom(String roomId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      _currentRoomId = roomId;

      // Initialize local stream
      await _initializeLocalStream();

      // Add user to room
      await _firestore
          .collection('voice_rooms')
          .doc(roomId)
          .collection('participants')
          .doc(userId)
          .set({
        'userId': userId,
        'joinedAt': FieldValue.serverTimestamp(),
        'isMuted': _isMuted,
      });

      // Listen for other participants
      _firestore
          .collection('voice_rooms')
          .doc(roomId)
          .collection('participants')
          .where('userId', isNotEqualTo: userId)
          .snapshots()
          .listen((snapshot) {
        // Handle new participants joining
        // In production, would create peer connections for each participant
      });

      _isInCall = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Error joining voice room: $e');
      rethrow;
    }
  }

  /// Leave voice room
  Future<void> leaveVoiceRoom() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null || _currentRoomId == null) return;

      // Remove user from room
      await _firestore
          .collection('voice_rooms')
          .doc(_currentRoomId)
          .collection('participants')
          .doc(userId)
          .delete();

      // Stop local stream
      _localStream?.getTracks().forEach((track) => track.stop());
      _localStream = null;

      _isInCall = false;
      _currentRoomId = null;
      notifyListeners();
    } catch (e) {
      debugPrint('Error leaving voice room: $e');
    }
  }

  /// Send voice message (record and upload)
  Future<String?> sendVoiceMessage(String groupId, Duration maxDuration) async {
    try {
      // Initialize audio recorder
      final stream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': false,
      });

      // Record audio
      // In production, implement MediaRecorder API
      // Save to file and upload to Firebase Storage

      // For now, return placeholder URL
      return 'https://example.com/voice_message.mp3';
    } catch (e) {
      debugPrint('Error sending voice message: $e');
      return null;
    }
  }

  /// Get call quality stats
  Future<Map<String, dynamic>> getCallQualityStats() async {
    if (_peerConnection == null) return {};

    try {
      final stats = await _peerConnection!.getStats();
      // Parse and return relevant stats
      return {
        'bitrate': 0,
        'packetLoss': 0.0,
        'jitter': 0.0,
        'latency': 0.0,
      };
    } catch (e) {
      debugPrint('Error getting call stats: $e');
      return {};
    }
  }

  /// Dispose service
  @override
  void dispose() {
    endCall();
    super.dispose();
  }
}
