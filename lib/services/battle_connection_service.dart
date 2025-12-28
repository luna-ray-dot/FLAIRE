import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/enhanced_battle.dart';
import '../utils/logger.dart';

/// Service for handling battle connection monitoring and disconnect scenarios
/// Critical for fair play and user experience during battles
class BattleConnectionService {
  factory BattleConnectionService() => _instance;
  BattleConnectionService._internal();
  static final BattleConnectionService _instance =
      BattleConnectionService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Connectivity _connectivity = Connectivity();

  // Connection monitoring
  final Map<String, StreamSubscription> _connectionListeners = {};
  final Map<String, DateTime> _lastHeartbeat = {};
  final Map<String, Timer> _heartbeatTimers = {};
  final Map<String, ConnectionStatus> _connectionStatus = {};

  // Disconnect handling
  final Map<String, Timer> _disconnectTimers = {};
  final Map<String, bool> _isPaused = {};

  // Constants
  static const Duration heartbeatInterval = Duration(seconds: 5);
  static const Duration disconnectGracePeriod = Duration(seconds: 5);
  static const Duration disconnectTimeout = Duration(seconds: 30);
  static const Duration reconnectionWindow = Duration(seconds: 60);

  /// Start monitoring connection for a specific battle and player
  Future<void> startMonitoring({
    required String battleId,
    required String userId,
  }) async {
    try {
      Logger.info(
          'Starting connection monitoring for battle: $battleId, user: $userId');

      // Initialize connection status
      _connectionStatus[userId] = ConnectionStatus.online;
      _lastHeartbeat[userId] = DateTime.now();

      // Start heartbeat monitoring
      _startHeartbeat(battleId, userId);

      // Monitor network connectivity
      _listenToConnectivity(battleId, userId);

      // Update player connection status in Firestore
      await _updatePlayerConnectionStatus(
        battleId: battleId,
        userId: userId,
        status: ConnectionStatus.online,
      );
    } catch (e) {
      Logger.error('Error starting connection monitoring: $e');
    }
  }

  /// Stop monitoring when player leaves or battle ends
  Future<void> stopMonitoring({
    required String battleId,
    required String userId,
  }) async {
    try {
      Logger.info(
          'Stopping connection monitoring for battle: $battleId, user: $userId');

      // Cancel all timers and listeners
      _heartbeatTimers[userId]?.cancel();
      _disconnectTimers[userId]?.cancel();
      _connectionListeners[userId]?.cancel();

      // Clean up
      _heartbeatTimers.remove(userId);
      _disconnectTimers.remove(userId);
      _connectionListeners.remove(userId);
      _connectionStatus.remove(userId);
      _lastHeartbeat.remove(userId);
      _isPaused.remove(userId);

      // Update Firestore
      await _updatePlayerConnectionStatus(
        battleId: battleId,
        userId: userId,
        status: ConnectionStatus.offline,
      );
    } catch (e) {
      Logger.error('Error stopping connection monitoring: $e');
    }
  }

  /// Send heartbeat to indicate player is still connected
  Future<void> sendHeartbeat({
    required String battleId,
    required String userId,
  }) async {
    try {
      _lastHeartbeat[userId] = DateTime.now();

      await _firestore
          .collection('battles')
          .doc(battleId)
          .collection('heartbeats')
          .doc(userId)
          .set({
        'timestamp': FieldValue.serverTimestamp(),
        'userId': userId,
      }, SetOptions(merge: true));

      // If connection was degraded, update to online
      if (_connectionStatus[userId] != ConnectionStatus.online) {
        _connectionStatus[userId] = ConnectionStatus.online;
        await _updatePlayerConnectionStatus(
          battleId: battleId,
          userId: userId,
          status: ConnectionStatus.online,
        );
      }
    } catch (e) {
      Logger.error('Error sending heartbeat: $e');
      // Mark as slow connection if heartbeat fails
      _handleSlowConnection(battleId, userId);
    }
  }

  /// Get current connection status for a player
  ConnectionStatus getConnectionStatus(String userId) {
    return _connectionStatus[userId] ?? ConnectionStatus.offline;
  }

  /// Stream connection status changes for a player
  Stream<ConnectionStatus> watchConnectionStatus(String userId) {
    return Stream.periodic(const Duration(seconds: 1), (_) {
      return getConnectionStatus(userId);
    }).distinct();
  }

  /// Handle player disconnect scenario
  Future<void> handleDisconnect({
    required String battleId,
    required String userId,
  }) async {
    try {
      Logger.warning('Player disconnected: $userId in battle: $battleId');

      // Update connection status
      _connectionStatus[userId] = ConnectionStatus.offline;
      await _updatePlayerConnectionStatus(
        battleId: battleId,
        userId: userId,
        status: ConnectionStatus.offline,
      );

      // Pause battle for grace period
      await _pauseBattleForPlayer(battleId, userId);

      // Start disconnect timer (30 seconds)
      _disconnectTimers[userId]?.cancel();
      _disconnectTimers[userId] = Timer(disconnectTimeout, () {
        _handleDisconnectTimeout(battleId, userId);
      });

      // Notify other players
      await _notifyPlayersOfDisconnect(battleId, userId);
    } catch (e) {
      Logger.error('Error handling disconnect: $e');
    }
  }

  /// Attempt to reconnect player to battle
  Future<bool> attemptReconnection({
    required String battleId,
    required String userId,
  }) async {
    try {
      Logger.info('Attempting reconnection for user: $userId');

      // Check if battle still exists and is active
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) {
        Logger.warning('Battle no longer exists: $battleId');
        return false;
      }

      final battle = EnhancedBattle.fromMap(battleDoc.data()!);
      if (battle.status == BattleStatus.completed ||
          battle.status == BattleStatus.cancelled) {
        Logger.warning('Battle already ended: $battleId');
        return false;
      }

      // Check if still within reconnection window
      final disconnectTime = _lastHeartbeat[userId];
      if (disconnectTime != null) {
        final timeSinceDisconnect = DateTime.now().difference(disconnectTime);
        if (timeSinceDisconnect > reconnectionWindow) {
          Logger.warning('Reconnection window expired for user: $userId');
          await _handleDisconnectTimeout(battleId, userId);
          return false;
        }
      }

      // Reconnect successful
      Logger.info('Reconnection successful for user: $userId');

      // Cancel disconnect timer
      _disconnectTimers[userId]?.cancel();

      // Resume battle
      await _resumeBattleForPlayer(battleId, userId);

      // Update connection status
      _connectionStatus[userId] = ConnectionStatus.online;
      await _updatePlayerConnectionStatus(
        battleId: battleId,
        userId: userId,
        status: ConnectionStatus.online,
      );

      // Restart heartbeat
      _startHeartbeat(battleId, userId);

      // Notify other players
      await _notifyPlayersOfReconnection(battleId, userId);

      return true;
    } catch (e) {
      Logger.error('Error during reconnection: $e');
      return false;
    }
  }

  /// Check if battle is currently paused due to disconnect
  bool isBattlePausedForPlayer(String userId) {
    return _isPaused[userId] ?? false;
  }

  // Private helper methods

  void _startHeartbeat(String battleId, String userId) {
    _heartbeatTimers[userId]?.cancel();
    _heartbeatTimers[userId] = Timer.periodic(heartbeatInterval, (_) {
      sendHeartbeat(battleId: battleId, userId: userId);
    });
  }

  void _listenToConnectivity(String battleId, String userId) {
    _connectionListeners[userId]?.cancel();
    _connectionListeners[userId] =
        _connectivity.onConnectivityChanged.listen((results) {
      final result =
          results.isNotEmpty ? results.first : ConnectivityResult.none;
      if (result == ConnectivityResult.none) {
        handleDisconnect(battleId: battleId, userId: userId);
      }
    });
  }

  Future<void> _updatePlayerConnectionStatus({
    required String battleId,
    required String userId,
    required ConnectionStatus status,
  }) async {
    try {
      await _firestore.collection('battles').doc(battleId).update({
        'connectionStatus.$userId': status.name,
        'lastUpdated': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error updating player connection status: $e');
    }
  }

  Future<void> _pauseBattleForPlayer(String battleId, String userId) async {
    try {
      _isPaused[userId] = true;

      await _firestore.collection('battles').doc(battleId).update({
        'pausedPlayers': FieldValue.arrayUnion([userId]),
        'pauseReason.$userId': 'Player disconnected',
        'pauseTimestamp.$userId': FieldValue.serverTimestamp(),
      });

      Logger.info('Battle paused for player: $userId');
    } catch (e) {
      Logger.error('Error pausing battle: $e');
    }
  }

  Future<void> _resumeBattleForPlayer(String battleId, String userId) async {
    try {
      _isPaused[userId] = false;

      await _firestore.collection('battles').doc(battleId).update({
        'pausedPlayers': FieldValue.arrayRemove([userId]),
        'pauseReason.$userId': FieldValue.delete(),
        'pauseTimestamp.$userId': FieldValue.delete(),
      });

      Logger.info('Battle resumed for player: $userId');
    } catch (e) {
      Logger.error('Error resuming battle: $e');
    }
  }

  Future<void> _handleDisconnectTimeout(String battleId, String userId) async {
    try {
      Logger.warning('Disconnect timeout for user: $userId');

      // Auto-forfeit the player
      await _firestore.collection('battles').doc(battleId).update({
        'forfeitedPlayers': FieldValue.arrayUnion([userId]),
        'forfeitReason.$userId': 'Disconnected for too long',
        'forfeitTimestamp.$userId': FieldValue.serverTimestamp(),
      });

      // Remove from active participants
      await _firestore.collection('battles').doc(battleId).update({
        'activeParticipants': FieldValue.arrayRemove([userId]),
      });

      // Clean up
      _isPaused[userId] = false;
      _connectionStatus[userId] = ConnectionStatus.offline;

      Logger.info('Player forfeited due to disconnect: $userId');
    } catch (e) {
      Logger.error('Error handling disconnect timeout: $e');
    }
  }

  void _handleSlowConnection(String battleId, String userId) {
    if (_connectionStatus[userId] != ConnectionStatus.slow) {
      _connectionStatus[userId] = ConnectionStatus.slow;
      _updatePlayerConnectionStatus(
        battleId: battleId,
        userId: userId,
        status: ConnectionStatus.slow,
      );
    }
  }

  Future<void> _notifyPlayersOfDisconnect(
      String battleId, String userId) async {
    try {
      // Get user's display name
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final displayName = userDoc.data()?['displayName'] ?? 'A player';

      // Add system message
      await _firestore
          .collection('battles')
          .doc(battleId)
          .collection('activity')
          .add({
        'type': 'disconnect',
        'userId': userId,
        'message': '$displayName disconnected. Waiting for reconnection...',
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error notifying players of disconnect: $e');
    }
  }

  Future<void> _notifyPlayersOfReconnection(
      String battleId, String userId) async {
    try {
      // Get user's display name
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final displayName = userDoc.data()?['displayName'] ?? 'A player';

      // Add system message
      await _firestore
          .collection('battles')
          .doc(battleId)
          .collection('activity')
          .add({
        'type': 'reconnect',
        'userId': userId,
        'message': '$displayName reconnected. Battle resumed!',
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error notifying players of reconnection: $e');
    }
  }

  /// Clean up all resources
  void dispose() {
    for (var timer in _heartbeatTimers.values) {
      timer.cancel();
    }
    for (var timer in _disconnectTimers.values) {
      timer.cancel();
    }
    for (var listener in _connectionListeners.values) {
      listener.cancel();
    }

    _heartbeatTimers.clear();
    _disconnectTimers.clear();
    _connectionListeners.clear();
    _connectionStatus.clear();
    _lastHeartbeat.clear();
    _isPaused.clear();
  }
}
