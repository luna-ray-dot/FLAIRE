import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import '../core/services/service_registry.dart';

/// Connection status enum
enum ConnectionStatus {
  connected,
  disconnected,
  reconnecting,
}

/// Service for monitoring network connectivity
class ConnectionMonitorService implements Disposable {
  final Connectivity _connectivity = Connectivity();

  // Stream controller for connection status
  final _statusController = StreamController<ConnectionStatus>.broadcast();

  // Current connection status
  ConnectionStatus _currentStatus = ConnectionStatus.connected;

  // Subscription to connectivity changes (connectivity_plus 6.x emits List<ConnectivityResult>)
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  // Timer for reconnection attempts
  Timer? _reconnectionTimer;

  // Number of reconnection attempts
  int _reconnectionAttempts = 0;
  static const int _maxReconnectionAttempts = 5;

  ConnectionMonitorService() {
    _initialize();
  }

  /// Get current connection status
  ConnectionStatus get currentStatus => _currentStatus;

  /// Stream of connection status changes
  Stream<ConnectionStatus> get statusStream => _statusController.stream;

  /// Initialize connectivity monitoring
  void _initialize() async {
    // Check initial connectivity
    await _checkConnectivity();

    // Listen for connectivity changes (connectivity_plus 6.x returns List<ConnectivityResult>)
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      (List<ConnectivityResult> results) {
        _handleConnectivityChange(_pickPrimaryResult(results));
      },
      onError: (error) {
        debugPrint(
            'ConnectionMonitorService: Error monitoring connectivity: $error');
      },
    );
  }

  /// Check current connectivity status
  Future<void> _checkConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _handleConnectivityChange(_pickPrimaryResult(results));
    } catch (e) {
      debugPrint('ConnectionMonitorService: Error checking connectivity: $e');
      _updateStatus(ConnectionStatus.disconnected);
    }
  }

  /// Pick a primary result from the list emitted by connectivity_plus.
  /// Preference order: wifi > ethernet > mobile > others/none.
  ConnectivityResult _pickPrimaryResult(List<ConnectivityResult> results) {
    if (results.isEmpty) return ConnectivityResult.none;
    if (results.contains(ConnectivityResult.wifi)) {
      return ConnectivityResult.wifi;
    }
    if (results.contains(ConnectivityResult.ethernet)) {
      return ConnectivityResult.ethernet;
    }
    if (results.contains(ConnectivityResult.mobile)) {
      return ConnectivityResult.mobile;
    }
    // Fallback: first result
    return results.first;
  }

  /// Handle connectivity changes
  void _handleConnectivityChange(ConnectivityResult result) {
    debugPrint('ConnectionMonitorService: Connectivity changed: $result');

    // Check if we have active connection
    final hasConnection = result == ConnectivityResult.wifi ||
        result == ConnectivityResult.mobile ||
        result == ConnectivityResult.ethernet;

    if (hasConnection) {
      // Connection restored
      if (_currentStatus != ConnectionStatus.connected) {
        _onConnectionRestored();
      }
    } else {
      // Connection lost
      if (_currentStatus == ConnectionStatus.connected) {
        _onConnectionLost();
      }
    }
  }

  /// Handle connection lost
  void _onConnectionLost() {
    debugPrint('ConnectionMonitorService: Connection lost');
    _updateStatus(ConnectionStatus.disconnected);
    _startReconnectionAttempts();
  }

  /// Handle connection restored
  void _onConnectionRestored() {
    debugPrint('ConnectionMonitorService: Connection restored');
    _stopReconnectionAttempts();
    _reconnectionAttempts = 0;
    _updateStatus(ConnectionStatus.connected);
  }

  /// Start reconnection attempts
  void _startReconnectionAttempts() {
    _reconnectionAttempts = 0;
    _updateStatus(ConnectionStatus.reconnecting);

    // Try to reconnect every 3 seconds
    _reconnectionTimer = Timer.periodic(
      const Duration(seconds: 3),
      (timer) async {
        _reconnectionAttempts++;

        if (_reconnectionAttempts > _maxReconnectionAttempts) {
          debugPrint(
              'ConnectionMonitorService: Max reconnection attempts reached');
          _stopReconnectionAttempts();
          _updateStatus(ConnectionStatus.disconnected);
          return;
        }

        debugPrint(
            'ConnectionMonitorService: Reconnection attempt $_reconnectionAttempts/$_maxReconnectionAttempts');
        await _checkConnectivity();
      },
    );
  }

  /// Stop reconnection attempts
  void _stopReconnectionAttempts() {
    _reconnectionTimer?.cancel();
    _reconnectionTimer = null;
  }

  /// Update connection status
  void _updateStatus(ConnectionStatus status) {
    if (_currentStatus != status) {
      _currentStatus = status;
      _statusController.add(status);
      debugPrint('ConnectionMonitorService: Status updated to ${status.name}');
    }
  }

  /// Check if currently connected
  bool get isConnected => _currentStatus == ConnectionStatus.connected;

  /// Check if currently disconnected
  bool get isDisconnected => _currentStatus == ConnectionStatus.disconnected;

  /// Check if currently reconnecting
  bool get isReconnecting => _currentStatus == ConnectionStatus.reconnecting;

  /// Force a connectivity check
  Future<void> forceCheck() async {
    await _checkConnectivity();
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _reconnectionTimer?.cancel();
    _statusController.close();
    debugPrint('ConnectionMonitorService: Disposed');
  }
}
