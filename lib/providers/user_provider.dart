import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class UserProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  User? _user;
  bool _isLoading = false;

  User? get user => _user;
  bool get isLoading => _isLoading;

  Future<void> loadUser(String uid) async {
    // Don't notify immediately to avoid setState during build
    _isLoading = true;

    // Use a microtask to defer the first notification
    Future.microtask(() => notifyListeners());

    try {
      final result = await _authService.getUserData(uid);
      _user = result.isSuccess ? result.data : null;
    } catch (e) {
      // Handle error
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateUser(Map<String, dynamic> data) async {
    if (_user == null) return;

    try {
      await _authService.updateUserData(_user!.id, data);
      final result = await _authService.getUserData(_user!.id);
      _user = result.isSuccess ? result.data : _user;
      notifyListeners();
    } catch (e) {
      // Handle error
    }
  }

  void setUser(User? user) {
    _user = user;
    notifyListeners();
  }

  /// Load user profile (alias for loadUser)
  Future<void> loadUserProfile(String uid) async {
    await loadUser(uid);
  }
}
