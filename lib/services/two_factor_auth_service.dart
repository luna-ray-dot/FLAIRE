import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:crypto/crypto.dart';
import '../utils/logger.dart';

class TwoFactorAuthService {
  factory TwoFactorAuthService() => _instance;
  TwoFactorAuthService._internal();
  static final TwoFactorAuthService _instance = TwoFactorAuthService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Generate a secret key for TOTP
  String generateSecretKey() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
    final random = Random.secure();
    return List.generate(32, (index) => chars[random.nextInt(chars.length)]).join();
  }

  // Generate backup codes
  List<String> generateBackupCodes() {
    final random = Random.secure();
    return List.generate(10, (index) {
      final code = random.nextInt(100000000);
      return code.toString().padLeft(8, '0');
    });
  }

  // Generate QR code data for authenticator app
  String generateQRCodeData({
    required String secretKey,
    required String userEmail,
    required String appName,
  }) {
    final issuer = Uri.encodeComponent(appName);
    final accountName = Uri.encodeComponent(userEmail);
    final secret = Uri.encodeComponent(secretKey);
    
    return 'otpauth://totp/$issuer:$accountName?secret=$secret&issuer=$issuer';
  }

  // Enable 2FA for a user
  Future<Map<String, dynamic>> enable2FA({
    required String userId,
    required String userEmail,
  }) async {
    try {
      // Generate secret key and backup codes
      final secretKey = generateSecretKey();
      final backupCodes = generateBackupCodes();
      
      // Hash backup codes for storage
      final hashedBackupCodes = backupCodes.map((code) {
        final bytes = utf8.encode(code);
        final digest = sha256.convert(bytes);
        return digest.toString();
      }).toList();

      // Save 2FA data to Firestore
      await _firestore.collection('user_2fa').doc(userId).set({
        'userId': userId,
        'secretKey': secretKey,
        'backupCodes': hashedBackupCodes,
        'isEnabled': true,
        'enabledAt': FieldValue.serverTimestamp(),
        'lastUsed': null,
      });

      // Generate QR code data
      final qrCodeData = generateQRCodeData(
        secretKey: secretKey,
        userEmail: userEmail,
        appName: 'Flaire',
      );

      Logger.info('2FA enabled for user: $userId');
      
      return {
        'success': true,
        'secretKey': secretKey,
        'backupCodes': backupCodes,
        'qrCodeData': qrCodeData,
      };
    } catch (e) {
      Logger.error('Error enabling 2FA: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  // Disable 2FA for a user
  Future<Map<String, dynamic>> disable2FA({
    required String userId,
    required String password,
  }) async {
    try {
      // Verify password
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Re-authenticate user
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );
      
      await user.reauthenticateWithCredential(credential);

      // Remove 2FA data from Firestore
      await _firestore.collection('user_2fa').doc(userId).delete();

      Logger.info('2FA disabled for user: $userId');
      
      return {'success': true};
    } catch (e) {
      Logger.error('Error disabling 2FA: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  // Check if 2FA is enabled for a user
  Future<bool> is2FAEnabled(String userId) async {
    try {
      final doc = await _firestore.collection('user_2fa').doc(userId).get();
      return doc.exists && (doc.data()?['isEnabled'] ?? false);
    } catch (e) {
      Logger.error('Error checking 2FA status: $e');
      return false;
    }
  }

  // Get 2FA data for a user
  Future<Map<String, dynamic>?> get2FAData(String userId) async {
    try {
      final doc = await _firestore.collection('user_2fa').doc(userId).get();
      if (doc.exists) {
        return doc.data();
      }
      return null;
    } catch (e) {
      Logger.error('Error getting 2FA data: $e');
      return null;
    }
  }

  // Verify TOTP code
  Future<Map<String, dynamic>> verifyTOTPCode({
    required String userId,
    required String code,
  }) async {
    try {
      final data = await get2FAData(userId);
      if (data == null || !(data['isEnabled'] ?? false)) {
        return {
          'success': false,
          'error': '2FA not enabled',
        };
      }

      final secretKey = data['secretKey'] as String;
      final currentTime = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      const timeWindow = 30; // 30 seconds window

      // Check current and previous/next time windows
      for (int i = -1; i <= 1; i++) {
        final time = currentTime + (i * timeWindow);
        final expectedCode = _generateTOTPCode(secretKey, time);
        
        if (code == expectedCode) {
          // Update last used timestamp
          await _firestore.collection('user_2fa').doc(userId).update({
            'lastUsed': FieldValue.serverTimestamp(),
          });
          
          return {'success': true};
        }
      }

      return {
        'success': false,
        'error': 'Invalid code',
      };
    } catch (e) {
      Logger.error('Error verifying TOTP code: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  // Verify backup code
  Future<Map<String, dynamic>> verifyBackupCode({
    required String userId,
    required String code,
  }) async {
    try {
      final data = await get2FAData(userId);
      if (data == null || !(data['isEnabled'] ?? false)) {
        return {
          'success': false,
          'error': '2FA not enabled',
        };
      }

      final hashedBackupCodes = List<String>.from(data['backupCodes'] ?? []);
      final hashedCode = sha256.convert(utf8.encode(code)).toString();

      if (hashedBackupCodes.contains(hashedCode)) {
        // Remove used backup code
        hashedBackupCodes.remove(hashedCode);
        await _firestore.collection('user_2fa').doc(userId).update({
          'backupCodes': hashedBackupCodes,
          'lastUsed': FieldValue.serverTimestamp(),
        });

        return {'success': true};
      }

      return {
        'success': false,
        'error': 'Invalid backup code',
      };
    } catch (e) {
      Logger.error('Error verifying backup code: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  // Generate TOTP code
  String _generateTOTPCode(String secretKey, int time) {
    // This is a simplified TOTP implementation
    // In production, you would use a proper TOTP library
    final key = base32Decode(secretKey);
    final timeBytes = _intToBytes(time);
    final hmac = Hmac(sha1, key);
    final digest = hmac.convert(timeBytes);
    final offset = digest.bytes.last & 0x0f;
    final code = ((digest.bytes[offset] & 0x7f) << 24) |
                 ((digest.bytes[offset + 1] & 0xff) << 16) |
                 ((digest.bytes[offset + 2] & 0xff) << 8) |
                 (digest.bytes[offset + 3] & 0xff);
    return (code % 1000000).toString().padLeft(6, '0');
  }

  // Base32 decode (simplified)
  List<int> base32Decode(String input) {
    const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
    final output = <int>[];
    int buffer = 0;
    int bitsLeft = 0;

    for (int i = 0; i < input.length; i++) {
      final char = input[i].toUpperCase();
      if (char == '=') break;
      
      final value = alphabet.indexOf(char);
      if (value == -1) continue;

      buffer = (buffer << 5) | value;
      bitsLeft += 5;

      if (bitsLeft >= 8) {
        output.add((buffer >> (bitsLeft - 8)) & 0xff);
        bitsLeft -= 8;
      }
    }

    return output;
  }

  // Convert integer to bytes
  List<int> _intToBytes(int value) {
    return [
      (value >> 24) & 0xff,
      (value >> 16) & 0xff,
      (value >> 8) & 0xff,
      value & 0xff,
    ];
  }

  // Get remaining backup codes count
  Future<int> getRemainingBackupCodes(String userId) async {
    try {
      final data = await get2FAData(userId);
      if (data == null) return 0;
      
      final backupCodes = data['backupCodes'] as List<dynamic>?;
      return backupCodes?.length ?? 0;
    } catch (e) {
      Logger.error('Error getting remaining backup codes: $e');
      return 0;
    }
  }

  // Regenerate backup codes
  Future<Map<String, dynamic>> regenerateBackupCodes({
    required String userId,
    required String password,
  }) async {
    try {
      // Verify password
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );
      
      await user.reauthenticateWithCredential(credential);

      // Generate new backup codes
      final backupCodes = generateBackupCodes();
      final hashedBackupCodes = backupCodes.map((code) {
        final bytes = utf8.encode(code);
        final digest = sha256.convert(bytes);
        return digest.toString();
      }).toList();

      // Update backup codes in Firestore
      await _firestore.collection('user_2fa').doc(userId).update({
        'backupCodes': hashedBackupCodes,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Backup codes regenerated for user: $userId');
      
      return {
        'success': true,
        'backupCodes': backupCodes,
      };
    } catch (e) {
      Logger.error('Error regenerating backup codes: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }
}
