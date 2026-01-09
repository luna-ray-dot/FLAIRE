import 'package:flutter/material.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../theme/app_theme.dart';
import '../../utils/theme_helper.dart';
import '../../config/responsive_typography.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../services/device_management_service.dart';
import '../../utils/animation_utils.dart';

/// Screen for managing connected devices
class ConnectedDevicesScreen extends StatefulWidget {
  const ConnectedDevicesScreen({super.key});

  @override
  State<ConnectedDevicesScreen> createState() => _ConnectedDevicesScreenState();
}

class _ConnectedDevicesScreenState extends State<ConnectedDevicesScreen> {
  final DeviceManagementService _deviceService = DeviceManagementService();

  bool _isLoading = true;
  List<ConnectedDevice> _devices = [];
  Map<String, dynamic> _summary = {};

  @override
  void initState() {
    super.initState();
    _loadDevices();
  }

  Future<void> _loadDevices() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    setState(() => _isLoading = true);

    try {
      await _deviceService.initializeDevice(userId);
      final devices = await _deviceService.getConnectedDevices(userId);
      final summary = await _deviceService.getDeviceSummary(userId);

      if (mounted) {
        setState(() {
          _devices = devices;
          _summary = summary;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load devices: $e')),
        );
      }
    }
  }

  Future<void> _renameDevice(ConnectedDevice device) async {
    final controller = TextEditingController(text: device.deviceName);

    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename Device'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Device Name',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty && newName != device.deviceName) {
      try {
        await _deviceService.renameDevice(device.id, newName);
        _loadDevices();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Device renamed'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to rename device: $e')),
          );
        }
      }
    }
  }

  Future<void> _removeDevice(ConnectedDevice device) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Device'),
        content: Text(
          'Log out from "${device.deviceName}"? You will need to sign in again on that device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _deviceService.removeDevice(device.id);
      _loadDevices();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Device removed'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to remove device: $e')),
        );
      }
    }
  }

  Future<void> _removeAllOtherDevices() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove All Other Devices'),
        content: const Text(
          'Log out from all other devices? This will sign you out everywhere except this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove All'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    try {
      await _deviceService.removeAllOtherDevices(userId);
      _loadDevices();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All other devices removed'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to remove devices: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return GradientScaffold(
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Connected Devices',
          style: ResponsiveTypography.headline1(context),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        actions: [
          if (_devices.length > 1)
            IconButton(
              icon: Icon(Icons.logout, color: context.overlayIconColor),
              onPressed: _removeAllOtherDevices,
              tooltip: 'Log out from all other devices',
            ),
          IconButton(
            icon: Icon(Icons.refresh, color: context.overlayIconColor),
            onPressed: _loadDevices,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadDevices,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSummarySection(gradientProvider),
                    const SizedBox(height: 24),
                    _buildCurrentDeviceSection(gradientProvider),
                    const SizedBox(height: 24),
                    _buildOtherDevicesSection(gradientProvider),
                    const SizedBox(height: 24),
                    _buildSecurityTips(gradientProvider),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSummarySection(GradientThemeProvider gradientProvider) {
    return SlideInWidget(
      direction: SlideDirection.top,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              gradientProvider.currentGradient.colors.first
                  .withValues(alpha: 0.15),
              gradientProvider.currentGradient.colors.last
                  .withValues(alpha: 0.15),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: gradientProvider.currentGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.devices,
                color: Colors.white,
                size: 32,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_summary['totalDevices'] ?? 0} Devices',
                    style: ResponsiveTypography.headline2(context),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_summary['activeToday'] ?? 0} active today',
                    style: ResponsiveTypography.body2(context).copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _buildDeviceTypeBadge(
                  Icons.phone_iphone,
                  '${_summary['iosDevices'] ?? 0}',
                ),
                const SizedBox(height: 4),
                _buildDeviceTypeBadge(
                  Icons.phone_android,
                  '${_summary['androidDevices'] ?? 0}',
                ),
                const SizedBox(height: 4),
                _buildDeviceTypeBadge(
                  Icons.computer,
                  '${_summary['otherDevices'] ?? 0}',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeviceTypeBadge(IconData icon, String count) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.grey[600]),
        const SizedBox(width: 4),
        Text(
          count,
          style: ResponsiveTypography.caption1(context).copyWith(
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildCurrentDeviceSection(GradientThemeProvider gradientProvider) {
    final currentDevice = _devices.firstWhere(
      (d) => d.isCurrentDevice,
      orElse: () => ConnectedDevice(
        id: '',
        userId: '',
        deviceName: 'This Device',
        deviceType: 'unknown',
        deviceModel: 'Unknown',
        lastActive: DateTime.now(),
        firstConnected: DateTime.now(),
        isCurrentDevice: true,
      ),
    );

    return SlideInWidget(
      direction: SlideDirection.left,
      delay: const Duration(milliseconds: 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This Device',
            style: ResponsiveTypography.headline2(context),
          ),
          const SizedBox(height: 12),
          _buildDeviceCard(currentDevice, gradientProvider,
              isCurrentDevice: true),
        ],
      ),
    );
  }

  Widget _buildOtherDevicesSection(GradientThemeProvider gradientProvider) {
    final otherDevices = _devices.where((d) => !d.isCurrentDevice).toList();

    if (otherDevices.isEmpty) {
      return SlideInWidget(
        direction: SlideDirection.left,
        delay: const Duration(milliseconds: 200),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Other Devices',
              style: ResponsiveTypography.headline2(context),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.devices_other,
                        size: 48, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      'No other devices',
                      style: ResponsiveTypography.title2(context),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Sign in on another device to see it here',
                      style: ResponsiveTypography.body2(context).copyWith(
                        color: Colors.grey[600],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SlideInWidget(
      direction: SlideDirection.left,
      delay: const Duration(milliseconds: 200),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Other Devices (${otherDevices.length})',
                style: ResponsiveTypography.headline2(context),
              ),
              if (otherDevices.length > 1)
                TextButton(
                  onPressed: _removeAllOtherDevices,
                  child: const Text('Remove All'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ...otherDevices.map((device) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildDeviceCard(device, gradientProvider),
              )),
        ],
      ),
    );
  }

  Widget _buildDeviceCard(
    ConnectedDevice device,
    GradientThemeProvider gradientProvider, {
    bool isCurrentDevice = false,
  }) {
    final isActive = device.isActive &&
        DateTime.now().difference(device.lastActive).inDays < 7;

    IconData deviceIcon;
    switch (device.deviceType) {
      case 'ios':
        deviceIcon = Icons.phone_iphone;
        break;
      case 'android':
        deviceIcon = Icons.phone_android;
        break;
      default:
        deviceIcon = Icons.devices;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isCurrentDevice
            ? gradientProvider.currentGradient.colors.first
                .withValues(alpha: 0.1)
            : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCurrentDevice
              ? gradientProvider.currentGradient.colors.first
              : Colors.grey.withValues(alpha: 0.2),
          width: isCurrentDevice ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isCurrentDevice
                  ? gradientProvider.currentGradient.colors.first
                  : Colors.grey.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              deviceIcon,
              color: isCurrentDevice ? Colors.white : Colors.grey[600],
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        device.deviceName,
                        style: ResponsiveTypography.title2(context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isCurrentDevice)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: gradientProvider.currentGradient.colors.first,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'This Device',
                          style:
                              ResponsiveTypography.caption1(context).copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  device.deviceModel,
                  style: ResponsiveTypography.body2(context).copyWith(
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: isActive ? Colors.green : Colors.grey,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isActive
                          ? 'Active ${_formatLastActive(device.lastActive)}'
                          : 'Last active ${_formatLastActive(device.lastActive)}',
                      style: ResponsiveTypography.caption1(context).copyWith(
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (!isCurrentDevice)
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: Colors.grey[400]),
              onSelected: (value) {
                switch (value) {
                  case 'rename':
                    _renameDevice(device);
                    break;
                  case 'remove':
                    _removeDevice(device);
                    break;
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'rename',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 18),
                      SizedBox(width: 8),
                      Text('Rename'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'remove',
                  child: Row(
                    children: [
                      Icon(Icons.logout, size: 18, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Remove', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  String _formatLastActive(DateTime lastActive) {
    final now = DateTime.now();
    final diff = now.difference(lastActive);

    if (diff.inMinutes < 5) {
      return 'now';
    } else if (diff.inHours < 1) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    } else {
      return DateFormat('MMM d').format(lastActive);
    }
  }

  Widget _buildSecurityTips(GradientThemeProvider gradientProvider) {
    return SlideInWidget(
      direction: SlideDirection.bottom,
      delay: const Duration(milliseconds: 300),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.blue.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.security, color: Colors.blue[700], size: 20),
                const SizedBox(width: 8),
                Text(
                  'Security Tips',
                  style: ResponsiveTypography.title2(context).copyWith(
                    color: Colors.blue[700],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildSecurityTip(
              'Remove devices you don\'t recognize or no longer use',
            ),
            _buildSecurityTip(
              'If you see suspicious activity, change your password',
            ),
            _buildSecurityTip(
              'Enable two-factor authentication for extra security',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecurityTip(String tip) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_outline, size: 16, color: Colors.blue[600]),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tip,
              style: ResponsiveTypography.body2(context).copyWith(
                color: Colors.blue[700],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
