import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

/// Network connectivity monitoring service
/// Provides real-time network status and offline detection
class NetworkService {
  static final NetworkService _instance = NetworkService._internal();
  factory NetworkService() => _instance;
  NetworkService._internal();

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  bool _isOnline = true;
  final _statusController = StreamController<bool>.broadcast();

  /// Current online status
  bool get isOnline => _isOnline;

  /// Stream of connectivity status changes
  Stream<bool> get statusStream => _statusController.stream;

  /// Initialize network monitoring
  Future<void> initialize() async {
    // Check initial connectivity
    await _updateConnectionStatus();

    // Listen for connectivity changes
    _subscription = _connectivity.onConnectivityChanged.listen(
      (List<ConnectivityResult> results) {
        final wasOnline = _isOnline;
        _isOnline =
            results.isNotEmpty && !results.contains(ConnectivityResult.none);

        if (wasOnline != _isOnline) {
          _statusController.add(_isOnline);
          print(
              '🌐 Network status changed: ${_isOnline ? "ONLINE ✅" : "OFFLINE ❌"}');
        }
      },
      onError: (error) {
        print('❌ Connectivity stream error: $error');
        _isOnline = false;
        _statusController.add(false);
      },
    );

    print(
        '🌐 Network service initialized. Status: ${_isOnline ? "ONLINE ✅" : "OFFLINE ❌"}');
  }

  /// Update internal connection status
  Future<void> _updateConnectionStatus() async {
    try {
      final result = await _connectivity.checkConnectivity();
      final wasOnline = _isOnline;

      // Check if connection is available (not none)
      _isOnline =
          result.isNotEmpty && !result.contains(ConnectivityResult.none);

      // Notify listeners if status changed
      if (wasOnline != _isOnline) {
        _statusController.add(_isOnline);
        print(
            '🌐 Network status changed: ${_isOnline ? "ONLINE ✅" : "OFFLINE ❌"}');
      }
    } catch (e) {
      print('❌ Network status check failed: $e');
      _isOnline = false;
      _statusController.add(false);
    }
  }

  /// Force refresh of connection status
  Future<void> refresh() async {
    await _updateConnectionStatus();
  }

  /// Show offline warning banner
  static void showOfflineWarning(BuildContext context,
      {VoidCallback? onRetry}) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.wifi_off, color: Colors.white, size: 22),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No Internet Connection',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Some features require an internet connection',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red.shade700,
        duration: Duration(seconds: 6),
        behavior: SnackBarBehavior.floating,
        action: onRetry != null
            ? SnackBarAction(
                label: 'Retry',
                textColor: Colors.white,
                onPressed: onRetry,
              )
            : null,
      ),
    );
  }

  /// Show connection restored notification
  static void showOnlineNotification(BuildContext context) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.wifi, color: Colors.white, size: 22),
            SizedBox(width: 12),
            Text(
              'Connection Restored',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green.shade700,
        duration: Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Show feature requires internet dialog
  static void showFeatureRequiresInternetDialog(
    BuildContext context, {
    required String featureName,
    String? description,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.wifi_off, size: 48, color: Colors.red.shade700),
        title: Text('Internet Required'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$featureName requires an active internet connection.',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            if (description != null) ...[
              SizedBox(height: 8),
              Text(description),
            ],
            SizedBox(height: 16),
            Text(
              'Please check your connection and try again.',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  /// Dispose of resources
  void dispose() {
    _subscription?.cancel();
    _statusController.close();
  }
}
