import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io';
import '../utils/logger.dart';

/// Model representing a connected device
class ConnectedDevice {
  final String id;
  final String userId;
  final String deviceName;
  final String deviceType; // 'ios', 'android', 'web'
  final String deviceModel;
  final String? osVersion;
  final DateTime lastActive;
  final DateTime firstConnected;
  final bool isCurrentDevice;
  final String? ipAddress;
  final String? location;
  final bool isActive;

  ConnectedDevice({
    required this.id,
    required this.userId,
    required this.deviceName,
    required this.deviceType,
    required this.deviceModel,
    this.osVersion,
    required this.lastActive,
    required this.firstConnected,
    this.isCurrentDevice = false,
    this.ipAddress,
    this.location,
    this.isActive = true,
  });

  factory ConnectedDevice.fromMap(Map<String, dynamic> map, String id) {
    return ConnectedDevice(
      id: id,
      userId: map['userId'] ?? '',
      deviceName: map['deviceName'] ?? 'Unknown Device',
      deviceType: map['deviceType'] ?? 'unknown',
      deviceModel: map['deviceModel'] ?? 'Unknown',
      osVersion: map['osVersion'],
      lastActive: (map['lastActive'] as Timestamp?)?.toDate() ?? DateTime.now(),
      firstConnected:
          (map['firstConnected'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isCurrentDevice: map['isCurrentDevice'] ?? false,
      ipAddress: map['ipAddress'],
      location: map['location'],
      isActive: map['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'deviceName': deviceName,
      'deviceType': deviceType,
      'deviceModel': deviceModel,
      'osVersion': osVersion,
      'lastActive': Timestamp.fromDate(lastActive),
      'firstConnected': Timestamp.fromDate(firstConnected),
      'isCurrentDevice': isCurrentDevice,
      'ipAddress': ipAddress,
      'location': location,
      'isActive': isActive,
    };
  }

  ConnectedDevice copyWith({
    String? id,
    String? userId,
    String? deviceName,
    String? deviceType,
    String? deviceModel,
    String? osVersion,
    DateTime? lastActive,
    DateTime? firstConnected,
    bool? isCurrentDevice,
    String? ipAddress,
    String? location,
    bool? isActive,
  }) {
    return ConnectedDevice(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      deviceName: deviceName ?? this.deviceName,
      deviceType: deviceType ?? this.deviceType,
      deviceModel: deviceModel ?? this.deviceModel,
      osVersion: osVersion ?? this.osVersion,
      lastActive: lastActive ?? this.lastActive,
      firstConnected: firstConnected ?? this.firstConnected,
      isCurrentDevice: isCurrentDevice ?? this.isCurrentDevice,
      ipAddress: ipAddress ?? this.ipAddress,
      location: location ?? this.location,
      isActive: isActive ?? this.isActive,
    );
  }
}

/// Service for managing connected devices and sessions
class DeviceManagementService {
  factory DeviceManagementService() => _instance;
  DeviceManagementService._internal();
  static final DeviceManagementService _instance =
      DeviceManagementService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  String? _currentDeviceId;
  String? get currentDeviceId => _currentDeviceId;

  /// Initialize current device tracking
  Future<void> initializeDevice(String userId) async {
    try {
      final deviceId = await _getOrCreateDeviceId(userId);
      _currentDeviceId = deviceId;
      await _updateDeviceActivity(userId, deviceId);
      Logger.info('Device initialized: $deviceId');
    } catch (e) {
      Logger.error('Error initializing device: $e');
    }
  }

  /// Get device info for current platform
  Future<Map<String, dynamic>> _getDeviceInfo() async {
    final Map<String, dynamic> info = {};

    try {
      if (Platform.isIOS) {
        final iosInfo = await _deviceInfo.iosInfo;
        info['deviceType'] = 'ios';
        info['deviceName'] = iosInfo.name;
        info['deviceModel'] = iosInfo.model;
        info['osVersion'] = iosInfo.systemVersion;
        info['identifier'] = iosInfo.identifierForVendor;
      } else if (Platform.isAndroid) {
        final androidInfo = await _deviceInfo.androidInfo;
        info['deviceType'] = 'android';
        info['deviceName'] = androidInfo.model;
        info['deviceModel'] =
            '${androidInfo.manufacturer} ${androidInfo.model}';
        info['osVersion'] = 'Android ${androidInfo.version.release}';
        info['identifier'] = androidInfo.id;
      } else {
        info['deviceType'] = 'other';
        info['deviceName'] = 'Desktop';
        info['deviceModel'] = Platform.operatingSystem;
        info['osVersion'] = Platform.operatingSystemVersion;
      }
    } catch (e) {
      Logger.error('Error getting device info: $e');
      info['deviceType'] = 'unknown';
      info['deviceName'] = 'Unknown Device';
      info['deviceModel'] = 'Unknown';
    }

    return info;
  }

  /// Get or create device ID for this device
  Future<String> _getOrCreateDeviceId(String userId) async {
    final deviceInfo = await _getDeviceInfo();
    final identifier = deviceInfo['identifier'] ??
        DateTime.now().millisecondsSinceEpoch.toString();
    final deviceId = '${userId}_$identifier';

    // Check if device exists
    final docRef = _firestore.collection('connected_devices').doc(deviceId);
    final doc = await docRef.get();

    if (!doc.exists) {
      // Create new device entry
      await docRef.set({
        'userId': userId,
        'deviceName': deviceInfo['deviceName'],
        'deviceType': deviceInfo['deviceType'],
        'deviceModel': deviceInfo['deviceModel'],
        'osVersion': deviceInfo['osVersion'],
        'firstConnected': FieldValue.serverTimestamp(),
        'lastActive': FieldValue.serverTimestamp(),
        'isActive': true,
        'isCurrentDevice': true,
      });
      Logger.info('New device registered: $deviceId');
    }

    return deviceId;
  }

  /// Update device activity timestamp
  Future<void> _updateDeviceActivity(String userId, String deviceId) async {
    try {
      await _firestore.collection('connected_devices').doc(deviceId).update({
        'lastActive': FieldValue.serverTimestamp(),
        'isActive': true,
      });
    } catch (e) {
      Logger.error('Error updating device activity: $e');
    }
  }

  /// Get all connected devices for a user
  Future<List<ConnectedDevice>> getConnectedDevices(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('connected_devices')
          .where('userId', isEqualTo: userId)
          .orderBy('lastActive', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final device = ConnectedDevice.fromMap(doc.data(), doc.id);
        // Mark current device
        return device.copyWith(isCurrentDevice: doc.id == _currentDeviceId);
      }).toList();
    } catch (e) {
      Logger.error('Error getting connected devices: $e');
      return [];
    }
  }

  /// Get device count for a user
  Future<int> getDeviceCount(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('connected_devices')
          .where('userId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .get();

      return snapshot.docs.length;
    } catch (e) {
      Logger.error('Error getting device count: $e');
      return 0;
    }
  }

  /// Rename a device
  Future<void> renameDevice(String deviceId, String newName) async {
    try {
      await _firestore.collection('connected_devices').doc(deviceId).update({
        'deviceName': newName,
      });
      Logger.info('Device renamed: $deviceId → $newName');
    } catch (e) {
      Logger.error('Error renaming device: $e');
      rethrow;
    }
  }

  /// Remove/logout from a device remotely
  Future<void> removeDevice(String deviceId) async {
    try {
      await _firestore.collection('connected_devices').doc(deviceId).update({
        'isActive': false,
        'removedAt': FieldValue.serverTimestamp(),
      });
      Logger.info('Device removed: $deviceId');
    } catch (e) {
      Logger.error('Error removing device: $e');
      rethrow;
    }
  }

  /// Delete device permanently
  Future<void> deleteDevice(String deviceId) async {
    try {
      await _firestore.collection('connected_devices').doc(deviceId).delete();
      Logger.info('Device deleted: $deviceId');
    } catch (e) {
      Logger.error('Error deleting device: $e');
      rethrow;
    }
  }

  /// Remove all devices except current
  Future<void> removeAllOtherDevices(String userId) async {
    try {
      final devices = await getConnectedDevices(userId);

      for (final device in devices) {
        if (device.id != _currentDeviceId) {
          await removeDevice(device.id);
        }
      }

      Logger.info('Removed all other devices for user: $userId');
    } catch (e) {
      Logger.error('Error removing all other devices: $e');
      rethrow;
    }
  }

  /// Check if current device is authorized
  Future<bool> isDeviceAuthorized(String userId) async {
    if (_currentDeviceId == null) return false;

    try {
      final doc = await _firestore
          .collection('connected_devices')
          .doc(_currentDeviceId)
          .get();

      return doc.exists && (doc.data()?['isActive'] ?? false);
    } catch (e) {
      Logger.error('Error checking device authorization: $e');
      return false;
    }
  }

  /// Get recently active devices (within last 7 days)
  Future<List<ConnectedDevice>> getRecentlyActiveDevices(String userId) async {
    try {
      final cutoffDate = DateTime.now().subtract(const Duration(days: 7));

      final snapshot = await _firestore
          .collection('connected_devices')
          .where('userId', isEqualTo: userId)
          .where('lastActive', isGreaterThan: Timestamp.fromDate(cutoffDate))
          .get();

      return snapshot.docs.map((doc) {
        final device = ConnectedDevice.fromMap(doc.data(), doc.id);
        return device.copyWith(isCurrentDevice: doc.id == _currentDeviceId);
      }).toList();
    } catch (e) {
      Logger.error('Error getting recently active devices: $e');
      return [];
    }
  }

  /// Get device activity summary
  Future<Map<String, dynamic>> getDeviceSummary(String userId) async {
    try {
      final devices = await getConnectedDevices(userId);

      final now = DateTime.now();
      int activeToday = 0;
      int activeThisWeek = 0;
      int totalDevices = devices.length;

      for (final device in devices) {
        if (device.isActive) {
          final diff = now.difference(device.lastActive);
          if (diff.inHours < 24) {
            activeToday++;
          }
          if (diff.inDays < 7) {
            activeThisWeek++;
          }
        }
      }

      return {
        'totalDevices': totalDevices,
        'activeToday': activeToday,
        'activeThisWeek': activeThisWeek,
        'iosDevices': devices.where((d) => d.deviceType == 'ios').length,
        'androidDevices':
            devices.where((d) => d.deviceType == 'android').length,
        'otherDevices': devices
            .where((d) => !['ios', 'android'].contains(d.deviceType))
            .length,
      };
    } catch (e) {
      Logger.error('Error getting device summary: $e');
      return {
        'totalDevices': 0,
        'activeToday': 0,
        'activeThisWeek': 0,
        'iosDevices': 0,
        'androidDevices': 0,
        'otherDevices': 0,
      };
    }
  }

  /// Stream device updates in real-time
  Stream<List<ConnectedDevice>> watchConnectedDevices(String userId) {
    return _firestore
        .collection('connected_devices')
        .where('userId', isEqualTo: userId)
        .orderBy('lastActive', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final device = ConnectedDevice.fromMap(doc.data(), doc.id);
              return device.copyWith(
                  isCurrentDevice: doc.id == _currentDeviceId);
            }).toList());
  }
}
