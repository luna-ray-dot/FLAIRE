import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'logger.dart';

/// Network connectivity helper for checking online/offline status
class NetworkHelper {
  static final NetworkHelper _instance = NetworkHelper._internal();
  factory NetworkHelper() => _instance;
  NetworkHelper._internal();

  final Connectivity _connectivity = Connectivity();

  /// Check if device has internet connectivity
  Future<bool> isConnected() async {
    try {
      final connectivityResult = await _connectivity.checkConnectivity();

      // Check if we have any network connection
      if (connectivityResult.contains(ConnectivityResult.none)) {
        Logger.warning('⚠️ No network connection detected');
        return false;
      }

      // Even if connected to WiFi/mobile, verify actual internet access
      return await hasInternetAccess();
    } catch (e) {
      Logger.error('❌ Error checking connectivity: $e');
      return false;
    }
  }

  /// Verify actual internet access by attempting to reach a reliable server
  Future<bool> hasInternetAccess() async {
    try {
      // Try to lookup Google's DNS
      final result = await InternetAddress.lookup('google.com');
      final hasAccess = result.isNotEmpty && result[0].rawAddress.isNotEmpty;

      if (!hasAccess) {
        Logger.warning('⚠️ Network connected but no internet access');
      }

      return hasAccess;
    } on SocketException catch (_) {
      Logger.warning('⚠️ No internet access - DNS lookup failed');
      return false;
    } catch (e) {
      Logger.error('❌ Error verifying internet access: $e');
      return false;
    }
  }

  /// Get current connectivity type
  Future<List<ConnectivityResult>> getConnectivityType() async {
    return await _connectivity.checkConnectivity();
  }

  /// Get human-readable connectivity status
  Future<String> getConnectivityStatus() async {
    final results = await getConnectivityType();

    if (results.isEmpty || results.contains(ConnectivityResult.none)) {
      return 'No Connection';
    }

    if (results.contains(ConnectivityResult.wifi)) {
      return 'WiFi';
    }

    if (results.contains(ConnectivityResult.mobile)) {
      return 'Mobile Data';
    }

    if (results.contains(ConnectivityResult.ethernet)) {
      return 'Ethernet';
    }

    return 'Unknown';
  }

  /// Stream of connectivity changes
  Stream<List<ConnectivityResult>> get onConnectivityChanged {
    return _connectivity.onConnectivityChanged;
  }

  /// Check if connectivity is good enough for large uploads
  /// Returns true if WiFi or Ethernet, false if mobile data or no connection
  Future<bool> isGoodForLargeUploads() async {
    final results = await getConnectivityType();

    if (results.isEmpty || results.contains(ConnectivityResult.none)) {
      return false;
    }

    // WiFi and Ethernet are good for large uploads
    return results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet);
  }

  /// Wait for internet connection with timeout
  /// Returns true if connection established, false if timeout
  Future<bool> waitForConnection({
    Duration timeout = const Duration(seconds: 30),
    Duration checkInterval = const Duration(seconds: 2),
  }) async {
    final startTime = DateTime.now();

    while (DateTime.now().difference(startTime) < timeout) {
      if (await isConnected()) {
        Logger.info('✅ Internet connection established');
        return true;
      }

      await Future.delayed(checkInterval);
    }

    Logger.warning(
        '⚠️ Connection timeout - no internet after ${timeout.inSeconds}s');
    return false;
  }
}

/// Exception thrown when network is unavailable
class NetworkUnavailableException implements Exception {
  final String message;
  final String? connectivityType;

  NetworkUnavailableException(this.message, {this.connectivityType});

  @override
  String toString() => 'NetworkUnavailableException: $message'
      '${connectivityType != null ? ' (Connection: $connectivityType)' : ''}';
}
