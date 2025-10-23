import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io';
import '../../providers/auth_provider.dart';
import '../../utils/logger.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';

class ConnectedDevicesScreen extends StatefulWidget {
  const ConnectedDevicesScreen({super.key});

  @override
  State<ConnectedDevicesScreen> createState() => _ConnectedDevicesScreenState();
}

class _ConnectedDevicesScreenState extends State<ConnectedDevicesScreen> {
  List<Map<String, dynamic>> _connectedDevices = [];
  bool _isLoading = false;
  String _currentDeviceId = '';

  @override
  void initState() {
    super.initState();
    _getCurrentDeviceInfo();
    _loadConnectedDevices();
  }

  Future<void> _getCurrentDeviceInfo() async {
    try {
      final deviceInfo = DeviceInfoPlugin();
      String deviceId = '';
      // Device meta not used in UI here; only ID needed to mark current device

      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        deviceId = androidInfo.id;
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        deviceId = iosInfo.identifierForVendor ?? 'unknown';
      } else if (Platform.isWindows) {
        final windowsInfo = await deviceInfo.windowsInfo;
        deviceId = windowsInfo.deviceId;
      } else if (Platform.isMacOS) {
        final macInfo = await deviceInfo.macOsInfo;
        deviceId = macInfo.systemGUID ?? 'unknown';
      } else if (Platform.isLinux) {
        final linuxInfo = await deviceInfo.linuxInfo;
        deviceId = linuxInfo.machineId ?? 'unknown';
      }

      setState(() {
        _currentDeviceId = deviceId;
      });
    } catch (e) {
      Logger.error('Error getting device info: $e');
    }
  }

  Future<void> _loadConnectedDevices() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      // Load connected devices from Firestore
      final querySnapshot = await FirebaseFirestore.instance
          .collection('user_devices')
          .where('userId', isEqualTo: authProvider.user!.id)
          .orderBy('lastSeen', descending: true)
          .get();

      final devices = querySnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'deviceId': data['deviceId'],
          'deviceName': data['deviceName'],
          'deviceType': data['deviceType'],
          'platform': data['platform'],
          'appVersion': data['appVersion'],
          'lastSeen': (data['lastSeen'] as Timestamp).toDate(),
          'isActive': data['isActive'] ?? false,
          'isTrusted': data['isTrusted'] ?? false,
          'firstSeen': (data['firstSeen'] as Timestamp).toDate(),
          'pushToken': data['pushToken'],
        };
      }).toList();

      if (mounted) {
        setState(() {
          _connectedDevices = devices;
          _isLoading = false;
        });
      }
    } catch (e) {
      Logger.error('Error loading connected devices: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading connected devices: ${e.toString()}')
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Connected Devices',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadConnectedDevices,
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _connectedDevices.isEmpty
                ? _buildEmptyState()
                : _buildDevicesList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.devices,
              size: 64,
              color:
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No Connected Devices',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Devices that have logged into your account will appear here.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDevicesList() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text(
            'Connected Devices',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Manage devices that have access to your account. You can revoke access for any device.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
          ),
          const SizedBox(height: 24),

          // Devices List
          ..._connectedDevices.map((device) => _buildDeviceCard(device)),
        ],
      ),
    );
  }

  Widget _buildDeviceCard(Map<String, dynamic> device) {
    final isCurrentDevice = device['deviceId'] == _currentDeviceId;
    // final isActive = device['isActive'] as bool; // not used currently
    final isTrusted = device['isTrusted'] as bool;
    final lastSeen = device['lastSeen'] as DateTime;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _getDeviceColor(device['deviceType'])
                        .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _getDeviceIcon(device['deviceType']),
                    color: _getDeviceColor(device['deviceType']),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            device['deviceName'],
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          if (isCurrentDevice) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.blue,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'This Device',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                          if (isTrusted) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.green,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Trusted',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        '${device['platform']} • ${device['appVersion']}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.7),
                            ),
                      ),
                    ],
                  ),
                ),
                if (!isCurrentDevice)
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'trust') {
                        _toggleTrust(device['id'], !isTrusted);
                      } else if (value == 'revoke') {
                        _revokeDevice(device['id']);
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'trust',
                        child: Row(
                          children: [
                            Icon(isTrusted ? Icons.block : Icons.verified_user),
                            const SizedBox(width: 8),
                            Text(
                                isTrusted ? 'Remove Trust' : 'Mark as Trusted'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'revoke',
                        child: Row(
                          children: [
                            Icon(Icons.logout, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Revoke Access',
                                style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),

            const SizedBox(height: 12),

            // Device Details
            Row(
              children: [
                Icon(
                  Icons.access_time,
                  size: 16,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
                const SizedBox(width: 4),
                Text(
                  'Last seen: ${_formatLastSeen(lastSeen)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.6),
                      ),
                ),
              ],
            ),

            const SizedBox(height: 4),

            Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 16,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
                const SizedBox(width: 4),
                Text(
                  'First seen: ${_formatDate(device['firstSeen'])}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.6),
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _getDeviceIcon(String deviceType) {
    switch (deviceType.toLowerCase()) {
      case 'mobile':
        return Icons.phone_android;
      case 'tablet':
        return Icons.tablet;
      case 'desktop':
        return Icons.computer;
      case 'web':
        return Icons.web;
      default:
        return Icons.device_unknown;
    }
  }

  Color _getDeviceColor(String deviceType) {
    switch (deviceType.toLowerCase()) {
      case 'mobile':
        return Colors.blue;
      case 'tablet':
        return Colors.purple;
      case 'desktop':
        return Colors.green;
      case 'web':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  String _formatLastSeen(DateTime lastSeen) {
    final now = DateTime.now();
    final difference = now.difference(lastSeen);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} minutes ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${lastSeen.day}/${lastSeen.month}/${lastSeen.year}';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Future<void> _toggleTrust(String deviceId, bool isTrusted) async {
    try {
      await FirebaseFirestore.instance
          .collection('user_devices')
          .doc(deviceId)
          .update({
        'isTrusted': isTrusted,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isTrusted
                ? 'Device marked as trusted'
                : 'Device trust removed')
          ),
        );
        _loadConnectedDevices();
      }
    } catch (e) {
      Logger.error('Error toggling device trust: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating device trust: ${e.toString()}')
          ),
        );
      }
    }
  }

  Future<void> _revokeDevice(String deviceId) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Revoke Device Access'),
        content: const Text(
            'Are you sure you want to revoke access for this device? The user will be logged out from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _performRevokeDevice(deviceId);
            },
            style: ElevatedButton.styleFrom(
            ),
            child: const Text('Revoke Access'),
          ),
        ],
      ),
    );
  }

  Future<void> _performRevokeDevice(String deviceId) async {
    try {
      await FirebaseFirestore.instance
          .collection('user_devices')
          .doc(deviceId)
          .update({
        'isActive': false,
        'revokedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Device access revoked successfully')
          ),
        );
        _loadConnectedDevices();
      }
    } catch (e) {
      Logger.error('Error revoking device access: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error revoking device access: ${e.toString()}')
          ),
        );
      }
    }
  }
}
