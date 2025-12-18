import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../services/connection_monitor_service.dart';

/// Banner that shows connection status at the top of battle screens
class ConnectionStatusBanner extends StatefulWidget {
  final ConnectionMonitorService connectionService;
  final VoidCallback? onDisconnected;
  final VoidCallback? onReconnected;

  const ConnectionStatusBanner({
    Key? key,
    required this.connectionService,
    this.onDisconnected,
    this.onReconnected,
  }) : super(key: key);

  @override
  State<ConnectionStatusBanner> createState() => _ConnectionStatusBannerState();
}

class _ConnectionStatusBannerState extends State<ConnectionStatusBanner> {
  ConnectionStatus _currentStatus = ConnectionStatus.connected;

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.connectionService.currentStatus;

    // Listen to connection status changes
    widget.connectionService.statusStream.listen((status) {
      if (mounted) {
        setState(() {
          final previousStatus = _currentStatus;
          _currentStatus = status;

          // Trigger callbacks
          if (status == ConnectionStatus.disconnected &&
              previousStatus == ConnectionStatus.connected) {
            widget.onDisconnected?.call();
          } else if (status == ConnectionStatus.connected &&
              previousStatus != ConnectionStatus.connected) {
            widget.onReconnected?.call();
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Don't show banner when connected
    if (_currentStatus == ConnectionStatus.connected) {
      return const SizedBox.shrink();
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      height: _currentStatus == ConnectionStatus.connected ? 0 : 48,
      child: Material(
        color: _getBackgroundColor(),
        elevation: 4,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              // Status icon
              _buildStatusIcon(),
              const SizedBox(width: 12),

              // Status text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _getStatusTitle(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    if (_currentStatus == ConnectionStatus.reconnecting)
                      Text(
                        _getStatusSubtitle(),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),

              // Retry button for disconnected state
              if (_currentStatus == ConnectionStatus.disconnected)
                TextButton.icon(
                  onPressed: () {
                    widget.connectionService.forceCheck();
                  },
                  icon: const Icon(
                    Icons.refresh,
                    color: Colors.white,
                    size: 18,
                  ),
                  label: const Text(
                    'Retry',
                    style: TextStyle(color: Colors.white),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    )
        .animate(
          onPlay: (controller) => controller.repeat(),
        )
        .shimmer(
          duration: 2000.ms,
          color: Colors.white.withValues(alpha: 0.1),
        );
  }

  Widget _buildStatusIcon() {
    switch (_currentStatus) {
      case ConnectionStatus.disconnected:
        return const Icon(
          Icons.cloud_off,
          color: Colors.white,
          size: 24,
        );
      case ConnectionStatus.reconnecting:
        return SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(
              Colors.white.withValues(alpha: 0.8),
            ),
          ),
        );
      case ConnectionStatus.connected:
        return const Icon(
          Icons.cloud_done,
          color: Colors.white,
          size: 24,
        );
    }
  }

  Color _getBackgroundColor() {
    switch (_currentStatus) {
      case ConnectionStatus.disconnected:
        return Colors.red.shade700;
      case ConnectionStatus.reconnecting:
        return Colors.orange.shade700;
      case ConnectionStatus.connected:
        return Colors.green.shade700;
    }
  }

  String _getStatusTitle() {
    switch (_currentStatus) {
      case ConnectionStatus.disconnected:
        return 'No Internet Connection';
      case ConnectionStatus.reconnecting:
        return 'Reconnecting...';
      case ConnectionStatus.connected:
        return 'Connected';
    }
  }

  String _getStatusSubtitle() {
    switch (_currentStatus) {
      case ConnectionStatus.reconnecting:
        return 'Attempting to restore connection';
      default:
        return '';
    }
  }
}

/// Compact version for smaller UI elements
class ConnectionStatusIndicator extends StatefulWidget {
  final ConnectionMonitorService connectionService;

  const ConnectionStatusIndicator({
    Key? key,
    required this.connectionService,
  }) : super(key: key);

  @override
  State<ConnectionStatusIndicator> createState() =>
      _ConnectionStatusIndicatorState();
}

class _ConnectionStatusIndicatorState extends State<ConnectionStatusIndicator> {
  ConnectionStatus _currentStatus = ConnectionStatus.connected;

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.connectionService.currentStatus;

    widget.connectionService.statusStream.listen((status) {
      if (mounted) {
        setState(() => _currentStatus = status);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: _getStatusColor(),
            shape: BoxShape.circle,
          ),
        )
            .animate(
              onPlay: (controller) =>
                  _currentStatus == ConnectionStatus.reconnecting
                      ? controller.repeat()
                      : null,
            )
            .fadeIn(duration: 500.ms)
            .then()
            .fadeOut(duration: 500.ms),
        const SizedBox(width: 6),
        Text(
          _getStatusText(),
          style: TextStyle(
            fontSize: 12,
            color: _getStatusColor(),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Color _getStatusColor() {
    switch (_currentStatus) {
      case ConnectionStatus.connected:
        return Colors.green;
      case ConnectionStatus.disconnected:
        return Colors.red;
      case ConnectionStatus.reconnecting:
        return Colors.orange;
    }
  }

  String _getStatusText() {
    switch (_currentStatus) {
      case ConnectionStatus.connected:
        return 'Online';
      case ConnectionStatus.disconnected:
        return 'Offline';
      case ConnectionStatus.reconnecting:
        return 'Reconnecting';
    }
  }
}
