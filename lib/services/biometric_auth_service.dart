import 'package:local_auth/local_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/logger.dart';

/// Biometric Authentication Service
///
/// Provides fingerprint and Face ID authentication
/// Uses local_auth package for biometric verification
class BiometricAuthService {
  final LocalAuthentication _localAuth = LocalAuthentication();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const String _biometricEnabledKey = 'biometric_auth_enabled';
  static const String _userCredentialsKey = 'user_credentials';

  /// Check if device supports biometric authentication
  Future<bool> isBiometricAvailable() async {
    try {
      return await _localAuth.canCheckBiometrics ||
          await _localAuth.isDeviceSupported();
    } catch (e) {
      Logger.error('Error checking biometric availability: $e');
      return false;
    }
  }

  /// Get available biometric types
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } catch (e) {
      Logger.error('Error getting available biometrics: $e');
      return [];
    }
  }

  /// Authenticate using biometrics
  Future<bool> authenticateWithBiometrics({
    String reason = 'Please authenticate to continue',
  }) async {
    try {
      return await _localAuth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
    } catch (e) {
      Logger.error('Error authenticating with biometrics: $e');
      return false;
    }
  }

  /// Enable biometric login
  Future<bool> enableBiometricLogin(String email, String password) async {
    try {
      // Authenticate with biometrics first
      final authenticated = await authenticateWithBiometrics(
        reason: 'Authenticate to enable biometric login',
      );

      if (!authenticated) return false;

      // Store encrypted credentials
      final credentials = '$email:$password';
      await _secureStorage.write(
        key: _userCredentialsKey,
        value: credentials,
      );

      await _secureStorage.write(
        key: _biometricEnabledKey,
        value: 'true',
      );

      Logger.info('Biometric login enabled');
      return true;
    } catch (e) {
      Logger.error('Error enabling biometric login: $e');
      return false;
    }
  }

  /// Disable biometric login
  Future<void> disableBiometricLogin() async {
    try {
      await _secureStorage.delete(key: _userCredentialsKey);
      await _secureStorage.delete(key: _biometricEnabledKey);
      Logger.info('Biometric login disabled');
    } catch (e) {
      Logger.error('Error disabling biometric login: $e');
    }
  }

  /// Check if biometric login is enabled
  Future<bool> isBiometricLoginEnabled() async {
    try {
      final enabled = await _secureStorage.read(key: _biometricEnabledKey);
      return enabled == 'true';
    } catch (e) {
      return false;
    }
  }

  /// Login with biometrics
  Future<UserCredential?> loginWithBiometrics() async {
    try {
      // Check if biometric login is enabled
      final enabled = await isBiometricLoginEnabled();
      if (!enabled) {
        Logger.warning('Biometric login not enabled');
        return null;
      }

      // Authenticate with biometrics
      final authenticated = await authenticateWithBiometrics(
        reason: 'Authenticate to login',
      );

      if (!authenticated) return null;

      // Retrieve stored credentials
      final credentials = await _secureStorage.read(key: _userCredentialsKey);
      if (credentials == null) {
        Logger.warning('No stored credentials found');
        return null;
      }

      final parts = credentials.split(':');
      if (parts.length != 2) {
        Logger.error('Invalid credentials format');
        return null;
      }

      final email = parts[0];
      final password = parts[1];

      // Login with Firebase
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      Logger.info('Biometric login successful');
      return userCredential;
    } catch (e) {
      Logger.error('Error logging in with biometrics: $e');
      return null;
    }
  }
}
