import 'package:flutter/widgets.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/user_presence_service.dart';

/// Manages user presence (online/offline status) automatically
/// Updates presence when app goes to background/foreground
/// Now uses UserPresenceService for real-time presence tracking
class PresenceManager with WidgetsBindingObserver {
  static final PresenceManager _instance = PresenceManager._internal();
  factory PresenceManager() => _instance;
  PresenceManager._internal();

  final UserPresenceService _presenceService = UserPresenceService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isInitialized = false;
  bool _isOnline = false;

  /// Initialize presence manager
  /// Call this in main.dart after Firebase initialization
  void initialize() {
    if (_isInitialized) return;

    WidgetsBinding.instance.addObserver(this);
    _isInitialized = true;

    // Set online when app starts
    _setOnline();

    // Listen to auth state changes
    _auth.authStateChanges().listen((user) {
      if (user != null) {
        _setOnline();
      } else {
        _setOffline();
      }
    });

    debugPrint('PresenceManager: Initialized');
  }

  /// Clean up presence manager
  void dispose() {
    if (_isInitialized) {
      WidgetsBinding.instance.removeObserver(this);
      _setOffline();
      _isInitialized = false;
      debugPrint('PresenceManager: Disposed');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        // App came to foreground
        _setOnline();
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        // App went to background
        _setOffline();
        break;
    }
  }

  /// Set user as online
  Future<void> _setOnline() async {
    final user = _auth.currentUser;
    if (user == null || _isOnline) return;

    try {
      await _presenceService.setOnline(user.uid);
      _isOnline = true;
      debugPrint('PresenceManager: User ${user.uid} is now online');
    } catch (e) {
      debugPrint('PresenceManager: Error setting online status: $e');
    }
  }

  /// Set user as offline
  Future<void> _setOffline() async {
    final user = _auth.currentUser;
    if (user == null || !_isOnline) return;

    try {
      await _presenceService.setOffline(user.uid);
      _isOnline = false;
      debugPrint('PresenceManager: User ${user.uid} is now offline');
    } catch (e) {
      debugPrint('PresenceManager: Error setting offline status: $e');
    }
  }

  /// Manually set online status (for testing or custom logic)
  Future<void> setOnline() async {
    await _setOnline();
  }

  /// Manually set offline status (for testing or custom logic)
  Future<void> setOffline() async {
    await _setOffline();
  }

  /// Check if presence tracking is active
  bool get isInitialized => _isInitialized;

  /// Get current online status
  bool get isOnline => _isOnline;
}
