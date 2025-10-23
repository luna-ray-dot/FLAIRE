import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/offline_service.dart';
import '../utils/logger.dart';
import '../theme/flaire_design_system.dart';

class OfflineSyncIndicator extends StatefulWidget {
  const OfflineSyncIndicator({super.key});

  @override
  State<OfflineSyncIndicator> createState() => _OfflineSyncIndicatorState();
}

class _OfflineSyncIndicatorState extends State<OfflineSyncIndicator>
    with TickerProviderStateMixin {
  final OfflineService _offlineService = OfflineService();

  bool _isOffline = false;
  bool _isSyncing = false;
  int _pendingItems = 0;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _checkSyncStatus();
  }

  void _initializeAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));
  }

  Future<void> _checkSyncStatus() async {
    try {
      final isOffline = !_offlineService.isOfflineModeEnabled;
      final pendingItems = _offlineService.pendingSync.length;

      setState(() {
        _isOffline = isOffline;
        _pendingItems = pendingItems;
      });

      if (_pendingItems > 0 && !_isOffline) {
        _pulseController.repeat(reverse: true);
      } else {
        _pulseController.stop();
      }
    } catch (e) {
      Logger.error('Error checking sync status: $e');
    }
  }

  Future<void> _syncNow() async {
    if (_isSyncing) return;

    setState(() => _isSyncing = true);

    try {
      await _offlineService.syncAllData();
      await _checkSyncStatus();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Data synced successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      Logger.error('Error syncing data: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sync failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isSyncing = false);
    }
  }

  void _showSyncDetails() {
    showModalBottomSheet(
      context: context,
      builder: (context) => _buildSyncDetailsSheet(),
    );
  }

  Widget _buildSyncDetailsSheet() {
    return Container(
      padding: EdgeInsets.all(FlaireSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sync Status',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          _buildSyncStatusItem(
            'Connection',
            _isOffline ? 'Offline' : 'Online',
            _isOffline ? Icons.cloud_off : Icons.cloud,
            _isOffline ? Colors.orange : Colors.green,
          ),
          _buildSyncStatusItem(
            'Pending Items',
            '$_pendingItems items',
            Icons.sync,
            _pendingItems > 0 ? Colors.orange : Colors.green,
          ),
          _buildSyncStatusItem(
            'Last Sync',
            'Just now',
            Icons.access_time,
            Colors.blue,
          ),
          const SizedBox(height: 24),
          if (_pendingItems > 0 && !_isOffline)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isSyncing ? null : _syncNow,
                icon: _isSyncing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync),
                label: Text(_isSyncing ? 'Syncing...' : 'Sync Now'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSyncStatusItem(
      String label, String value, IconData icon, Color color) {
    return Padding(
      padding: EdgeInsets.only(bottom: FlaireSpacing.sm),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          SizedBox(width: FlaireSpacing.sm),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Only show if there are pending items or offline mode
    if (_pendingItems == 0 && !_isOffline) {
      return const SizedBox.shrink();
    }

    return Positioned(
      top: 100,
      right: 16,
      child: GestureDetector(
        onTap: _showSyncDetails,
        child: AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _pendingItems > 0 ? _pulseAnimation.value : 1.0,
              child: Container(
                padding: EdgeInsets.symmetric(
                    horizontal: FlaireSpacing.sm, vertical: FlaireSpacing.xs),
                decoration: BoxDecoration(
                  color: _isOffline ? Colors.orange : Colors.blue,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: (_isOffline ? Colors.orange : Colors.blue)
                          .withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_isSyncing)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    else
                      Icon(
                        _isOffline ? Icons.cloud_off : Icons.sync,
                        color: Colors.white,
                        size: 16,
                      ),
                    const SizedBox(width: 8),
                    Text(
                      _isOffline
                          ? 'Offline'
                          : _pendingItems > 0
                              ? '$_pendingItems pending'
                              : 'Synced',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 300.ms)
        .slideX(begin: 1.0, end: 0.0, duration: 300.ms);
  }
}
