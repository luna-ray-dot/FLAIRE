import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../utils/logger.dart';

class SecurityService {
  factory SecurityService() => _instance;
  SecurityService._internal();
  static final SecurityService _instance = SecurityService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  static const String _encryptionKeyKey = 'flaire_encryption_key';
  late final Encrypter _encrypter;
  late final Key _encryptionKey;

  // Security settings
  static const int _minPasswordLength = 8;
  static const int _maxPasswordLength = 128;
  static const int _maxLoginAttempts = 5;
  static const Duration _lockoutDuration = Duration(minutes: 15);
  // Note: Session timeout is managed server-side; remove unused local constant to keep analyzer green.

  // Initialize security service
  Future<void> initialize() async {
    try {
      // Generate or retrieve encryption key
      _encryptionKey = await _getOrCreateEncryptionKey();
      _encrypter = Encrypter(AES(_encryptionKey));

      Logger.info('Security service initialized');
    } catch (e) {
      Logger.error('Failed to initialize security service: $e');
      rethrow;
    }
  }

  // Password validation
  PasswordValidationResult validatePassword(String password) {
    final errors = <String>[];

    if (password.length < _minPasswordLength) {
      errors
          .add('Password must be at least $_minPasswordLength characters long');
    }

    if (password.length > _maxPasswordLength) {
      errors.add(
          'Password must be no more than $_maxPasswordLength characters long');
    }

    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      errors.add('Password must contain at least one uppercase letter');
    }

    if (!RegExp(r'[a-z]').hasMatch(password)) {
      errors.add('Password must contain at least one lowercase letter');
    }

    if (!RegExp(r'[0-9]').hasMatch(password)) {
      errors.add('Password must contain at least one number');
    }

    if (!RegExp(r'[!@#\$&*~]').hasMatch(password)) {
      errors.add('Password must contain at least one special character');
    }

    // Check for common passwords
    if (_isCommonPassword(password)) {
      errors
          .add('Password is too common. Please choose a more unique password');
    }

    // Check for sequential characters
    if (_hasSequentialCharacters(password)) {
      errors.add('Password contains sequential characters');
    }

    // Check for repeated characters
    if (_hasRepeatedCharacters(password)) {
      errors.add('Password contains too many repeated characters');
    }

    return PasswordValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
      strength: _calculatePasswordStrength(password),
    );
  }

  // Email validation
  bool validateEmail(String email) {
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(email);
  }

  // Phone number validation
  bool validatePhoneNumber(String phoneNumber) {
    final phoneRegex = RegExp(r'^\+?[1-9]\d{1,14}$');
    return phoneRegex
        .hasMatch(phoneNumber.replaceAll(RegExp(r'[\s\-\(\)]'), ''));
  }

  // Input sanitization
  String sanitizeInput(String input, {InputType type = InputType.text}) {
    switch (type) {
      case InputType.text:
        // Remove potentially dangerous characters like < > " '
        return input.trim().replaceAll(RegExp("[<>\"']"), '');
      case InputType.email:
        return input.trim().toLowerCase();
      case InputType.url:
        // Allow only RFC3986 unreserved/reserved URL characters
        return input
            .trim()
            .replaceAll(RegExp(r'[^a-zA-Z0-9\-._~:/?\[\]@!$&()*+,;=]'), '');
      case InputType.number:
        return input.replaceAll(RegExp(r'[^0-9.]'), '');
      case InputType.html:
        return input.replaceAll(RegExp(r'<[^>]*>'), '');
    }
  }

  // Encrypt sensitive data
  String encryptData(String data) {
    try {
      final encrypted = _encrypter.encrypt(data);
      return encrypted.base64;
    } catch (e) {
      Logger.error('Encryption failed: $e');
      throw SecurityException('Encryption failed');
    }
  }

  // Decrypt sensitive data
  String decryptData(String encryptedData) {
    try {
      final encrypted = Encrypted.fromBase64(encryptedData);
      return _encrypter.decrypt(encrypted);
    } catch (e) {
      Logger.error('Decryption failed: $e');
      throw SecurityException('Decryption failed');
    }
  }

  // Hash password
  String hashPassword(String password, String salt) {
    final bytes = utf8.encode(password + salt);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // Generate salt
  String generateSalt() {
    final random = Random.secure();
    final saltBytes = List<int>.generate(32, (i) => random.nextInt(256));
    return base64Encode(saltBytes);
  }

  // Generate secure token
  String generateSecureToken({int length = 32}) {
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final random = Random.secure();
    return String.fromCharCodes(
      Iterable.generate(
          length, (_) => chars.codeUnitAt(random.nextInt(chars.length))),
    );
  }

  // Check if account is locked
  Future<bool> isAccountLocked(String identifier) async {
    try {
      final doc =
          await _firestore.collection('security_locks').doc(identifier).get();

      if (!doc.exists) return false;

      final data = doc.data()!;
      final lockTime = (data['lockedAt'] as Timestamp).toDate();
      final attempts = data['attempts'] as int;

      if (attempts >= _maxLoginAttempts) {
        if (DateTime.now().difference(lockTime) < _lockoutDuration) {
          return true;
        } else {
          // Lock expired, remove it
          await _firestore
              .collection('security_locks')
              .doc(identifier)
              .delete();
        }
      }

      return false;
    } catch (e) {
      Logger.error('Error checking account lock: $e');
      return false;
    }
  }

  // Record failed login attempt
  Future<void> recordFailedAttempt(String identifier) async {
    try {
      final docRef = _firestore.collection('security_locks').doc(identifier);
      final doc = await docRef.get();

      if (doc.exists) {
        final data = doc.data()!;
        final attempts = (data['attempts'] as int) + 1;

        if (attempts >= _maxLoginAttempts) {
          await docRef.set({
            'attempts': attempts,
            'lockedAt': Timestamp.now(),
            'identifier': identifier,
          });
        } else {
          await docRef.update({'attempts': attempts});
        }
      } else {
        await docRef.set({
          'attempts': 1,
          'lockedAt': null,
          'identifier': identifier,
        });
      }
    } catch (e) {
      Logger.error('Error recording failed attempt: $e');
    }
  }

  // Clear failed attempts
  Future<void> clearFailedAttempts(String identifier) async {
    try {
      await _firestore.collection('security_locks').doc(identifier).delete();
    } catch (e) {
      Logger.error('Error clearing failed attempts: $e');
    }
  }

  // Validate session
  Future<bool> validateSession(String sessionId, String userId) async {
    try {
      final doc =
          await _firestore.collection('user_sessions').doc(sessionId).get();

      if (!doc.exists) return false;

      final data = doc.data()!;
      final sessionUserId = data['userId'] as String;
      final isActive = data['isActive'] as bool;
      final expiresAt = (data['expiresAt'] as Timestamp).toDate();

      if (sessionUserId != userId ||
          !isActive ||
          expiresAt.isBefore(DateTime.now())) {
        return false;
      }

      return true;
    } catch (e) {
      Logger.error('Error validating session: $e');
      return false;
    }
  }

  // Log security event
  Future<void> logSecurityEvent({
    required String userId,
    required SecurityEventType eventType,
    required String description,
    Map<String, dynamic>? metadata,
    String? ipAddress,
    String? userAgent,
  }) async {
    try {
      final event = SecurityEvent(
        id: _generateEventId(),
        userId: userId,
        eventType: eventType,
        description: description,
        metadata: metadata ?? {},
        ipAddress: ipAddress,
        userAgent: userAgent,
        timestamp: DateTime.now(),
      );

      await _firestore
          .collection('security_events')
          .doc(event.id)
          .set(event.toFirestore());

      Logger.security(
          'Security event logged: ${eventType.toString().split('.').last}');
    } catch (e) {
      Logger.error('Error logging security event: $e');
    }
  }

  // Get security events for user
  Future<List<SecurityEvent>> getSecurityEvents({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
    SecurityEventType? eventType,
    int? limit,
  }) async {
    try {
      Query query = _firestore
          .collection('security_events')
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true);

      if (startDate != null) {
        query = query.where('timestamp', isGreaterThanOrEqualTo: startDate);
      }

      if (endDate != null) {
        query = query.where('timestamp', isLessThanOrEqualTo: endDate);
      }

      if (eventType != null) {
        query = query.where('eventType',
            isEqualTo: eventType.toString().split('.').last);
      }

      if (limit != null) {
        query = query.limit(limit);
      }

      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) => SecurityEvent.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting security events: $e');
      return [];
    }
  }

  // Helper methods
  Future<Key> _getOrCreateEncryptionKey() async {
    try {
      // Try to retrieve existing key from secure storage
      String? storedKey = await _secureStorage.read(key: _encryptionKeyKey);

      if (storedKey != null) {
        return Key.fromBase64(storedKey);
      }

      // Generate a new cryptographically secure key
      final random = Random.secure();
      final keyBytes = List<int>.generate(32, (_) => random.nextInt(256));
      final newKey = base64Encode(keyBytes);

      // Store in secure storage
      await _secureStorage.write(key: _encryptionKeyKey, value: newKey);

      return Key.fromBase64(newKey);
    } catch (e) {
      Logger.error('Error managing encryption key: $e');
      // Fallback to a device-unique key derived from secure random
      final random = Random.secure();
      final keyBytes = List<int>.generate(32, (_) => random.nextInt(256));
      return Key(Uint8List.fromList(keyBytes));
    }
  }

  bool _isCommonPassword(String password) {
    const commonPasswords = [
      'password',
      '123456',
      '123456789',
      'qwerty',
      'abc123',
      'password123',
      'admin',
      'letmein',
      'welcome',
      'monkey',
      '1234567890',
      'password1',
      'qwerty123',
      'dragon',
      'master',
    ];
    return commonPasswords.contains(password.toLowerCase());
  }

  bool _hasSequentialCharacters(String password) {
    for (int i = 0; i < password.length - 2; i++) {
      final char1 = password.codeUnitAt(i);
      final char2 = password.codeUnitAt(i + 1);
      final char3 = password.codeUnitAt(i + 2);

      if (char2 == char1 + 1 && char3 == char2 + 1) {
        return true;
      }
    }
    return false;
  }

  bool _hasRepeatedCharacters(String password) {
    int maxRepeats = 0;
    int currentRepeats = 1;

    for (int i = 1; i < password.length; i++) {
      if (password[i] == password[i - 1]) {
        currentRepeats++;
        maxRepeats = maxRepeats > currentRepeats ? maxRepeats : currentRepeats;
      } else {
        currentRepeats = 1;
      }
    }

    return maxRepeats >= 3;
  }

  PasswordStrength _calculatePasswordStrength(String password) {
    int score = 0;

    if (password.length >= 8) score += 1;
    if (password.length >= 12) score += 1;
    if (RegExp(r'[A-Z]').hasMatch(password)) score += 1;
    if (RegExp(r'[a-z]').hasMatch(password)) score += 1;
    if (RegExp(r'[0-9]').hasMatch(password)) score += 1;
    if (RegExp(r'[!@#\$&*~]').hasMatch(password)) score += 1;
    if (password.length >= 16) score += 1;

    if (score <= 2) return PasswordStrength.weak;
    if (score <= 4) return PasswordStrength.medium;
    if (score <= 6) return PasswordStrength.strong;
    return PasswordStrength.veryStrong;
  }

  String _generateEventId() {
    return 'security_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(1000)}';
  }
}

// Supporting classes
class PasswordValidationResult {
  PasswordValidationResult({
    required this.isValid,
    required this.errors,
    required this.strength,
  });
  final bool isValid;
  final List<String> errors;
  final PasswordStrength strength;
}

enum PasswordStrength {
  weak,
  medium,
  strong,
  veryStrong,
}

enum InputType {
  text,
  email,
  url,
  number,
  html,
}

enum SecurityEventType {
  loginSuccess,
  loginFailed,
  passwordChanged,
  emailChanged,
  accountLocked,
  accountUnlocked,
  suspiciousActivity,
  dataAccess,
  dataModification,
  sessionExpired,
  logout,
}

class SecurityEvent {
  SecurityEvent({
    required this.id,
    required this.userId,
    required this.eventType,
    required this.description,
    required this.metadata,
    this.ipAddress,
    this.userAgent,
    required this.timestamp,
  });

  factory SecurityEvent.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    return SecurityEvent(
      id: doc.id,
      userId: data['userId'] ?? '',
      eventType: SecurityEventType.values.firstWhere(
        (type) => type.toString().split('.').last == data['eventType'],
        orElse: () => SecurityEventType.suspiciousActivity,
      ),
      description: data['description'] ?? '',
      metadata: Map<String, dynamic>.from(data['metadata'] ?? {}),
      ipAddress: data['ipAddress'],
      userAgent: data['userAgent'],
      timestamp: (data['timestamp'] as Timestamp).toDate(),
    );
  }
  final String id;
  final String userId;
  final SecurityEventType eventType;
  final String description;
  final Map<String, dynamic> metadata;
  final String? ipAddress;
  final String? userAgent;
  final DateTime timestamp;

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'eventType': eventType.toString().split('.').last,
      'description': description,
      'metadata': metadata,
      'ipAddress': ipAddress,
      'userAgent': userAgent,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}

class SecurityException implements Exception {
  SecurityException(this.message);
  final String message;

  @override
  String toString() => 'SecurityException: $message';
}
