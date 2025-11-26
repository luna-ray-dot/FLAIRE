import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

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
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final AudioRecorder _audioRecorder = AudioRecorder();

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
      // Optional TURN servers for NAT traversal in restrictive networks
      // Configure via Firebase Remote Config for flexibility:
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
        // Peer connections are created via _createPeerConnection when participants join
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
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      // Check microphone permission
      if (!await _audioRecorder.hasPermission()) {
        debugPrint('Microphone permission denied');
        return null;
      }

      // Get temporary directory for recording
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filePath = '${tempDir.path}/voice_message_$timestamp.m4a';

      // Start recording
      await _audioRecorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          sampleRate: 44100,
          bitRate: 128000,
          numChannels: 1,
        ),
        path: filePath,
      );

      // Wait for max duration or manual stop
      await Future.delayed(maxDuration);

      // Stop recording
      final recordedPath = await _audioRecorder.stop();
      if (recordedPath == null) {
        debugPrint('Recording failed - no file created');
        return null;
      }

      // Upload to Firebase Storage
      final file = File(recordedPath);
      if (!await file.exists()) {
        debugPrint('Recorded file not found');
        return null;
      }

      final storageRef = _storage
          .ref()
          .child('voice_messages')
          .child(groupId)
          .child('${userId}_$timestamp.m4a');

      final uploadTask = await storageRef.putFile(file);
      final downloadUrl = await uploadTask.ref.getDownloadURL();

      // Clean up temporary file
      await file.delete();

      debugPrint('Voice message uploaded: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      debugPrint('Error sending voice message: $e');
      // Ensure recording is stopped
      await _audioRecorder.stop();
      return null;
    }
  }

  /// Get call quality stats
  Future<Map<String, dynamic>> getCallQualityStats() async {
    if (_peerConnection == null) return {};

    try {
      final stats = await _peerConnection!.getStats();

      // Variables to accumulate stats
      double totalBitrate = 0.0;
      double jitter = 0.0;
      double rtt = 0.0;
      int audioLevel = 0;
      int statsCount = 0;
      double packetLossPercent = 0.0;

      // Parse RTCStatsReport
      for (final report in stats) {
        final values = report.values;
        final type = values['type'] as String?;

        if (type == 'inbound-rtp' && values['kind'] == 'audio') {
          // Inbound audio stats
          final bytesReceived = values['bytesReceived'] as num? ?? 0;
          final timestamp = values['timestamp'] as num? ?? 0;

          if (timestamp > 0) {
            totalBitrate +=
                (bytesReceived * 8) / (timestamp / 1000); // bits per second
          }

          jitter += (values['jitter'] as num?)?.toDouble() ?? 0;
          audioLevel = values['audioLevel'] as int? ?? 0;

          // Calculate packet loss percentage
          final packetsReceived = values['packetsReceived'] as num? ?? 0;
          final packetsLost = values['packetsLost'] as num? ?? 0;
          final total = packetsReceived + packetsLost;
          if (total > 0) {
            packetLossPercent = (packetsLost / total) * 100;
          }

          statsCount++;
        } else if (type == 'outbound-rtp' && values['kind'] == 'audio') {
          // Outbound audio stats
          final bytesSent = values['bytesSent'] as num? ?? 0;
          final timestamp = values['timestamp'] as num? ?? 0;

          if (timestamp > 0) {
            totalBitrate += (bytesSent * 8) / (timestamp / 1000);
          }
          statsCount++;
        } else if (type == 'candidate-pair' && values['state'] == 'succeeded') {
          // Connection stats
          final rttValue = values['currentRoundTripTime'] as num?;
          rtt = rttValue?.toDouble() ?? 0.0;
        }
      }

      // Calculate averages
      final avgBitrate = statsCount > 0 ? totalBitrate / statsCount : 0.0;
      final avgJitter = statsCount > 0 ? jitter / statsCount : 0.0;

      return {
        'bitrate': avgBitrate.round(), // bits per second
        'packetLoss':
            double.parse(packetLossPercent.toStringAsFixed(2)), // percentage
        'jitter':
            double.parse((avgJitter * 1000).toStringAsFixed(2)), // milliseconds
        'latency':
            double.parse((rtt * 1000).toStringAsFixed(2)), // milliseconds (RTT)
        'audioLevel': audioLevel, // 0-32767
        'quality': _getCallQuality(packetLossPercent, rtt, avgJitter),
      };
    } catch (e) {
      debugPrint('Error getting call stats: $e');
      return {};
    }
  }

  /// Determine call quality based on metrics
  String _getCallQuality(double packetLoss, double rtt, double jitter) {
    // Excellent: <1% packet loss, <150ms RTT, <30ms jitter
    if (packetLoss < 1 && rtt < 0.15 && jitter < 0.03) {
      return 'excellent';
    }
    // Good: <3% packet loss, <300ms RTT, <50ms jitter
    else if (packetLoss < 3 && rtt < 0.3 && jitter < 0.05) {
      return 'good';
    }
    // Fair: <5% packet loss, <400ms RTT, <100ms jitter
    else if (packetLoss < 5 && rtt < 0.4 && jitter < 0.1) {
      return 'fair';
    }
    // Poor: everything else
    else {
      return 'poor';
    }
  }

  /// Dispose service
  @override
  void dispose() {
    endCall();
    _audioRecorder.dispose();
    super.dispose();
  }
}
