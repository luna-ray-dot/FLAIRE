import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/dashboard_2_service.dart';
import '../../services/marketplace/lp_economy_service.dart';
import '../../models/marketplace/lp_wallet.dart';
import '../../services/haptic_feedback_service.dart';

/// Streak Freeze Management Widget
/// Allows users to purchase and manage streak freezes using LP
class StreakFreezeWidget extends StatefulWidget {
  const StreakFreezeWidget({super.key});

  @override
  State<StreakFreezeWidget> createState() => _StreakFreezeWidgetState();
}

class _StreakFreezeWidgetState extends State<StreakFreezeWidget> {
  final _dashboardService = Dashboard2Service();
  final _lpService = LPEconomyService();
  bool _isLoading = true;
  bool _isPurchasing = false;
  StreakFreezeStatus? _freezeStatus;
  int _lpBalance = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      setState(() => _isLoading = true);

      // Load freeze status and LP balance in parallel
      final results = await Future.wait([
        _dashboardService.getStreakFreezeStatus(user.uid),
        _lpService.getWallet(user.uid),
      ]);

      if (mounted) {
        final wallet = results[1] as LPWallet;
        setState(() {
          _freezeStatus = results[0] as StreakFreezeStatus;
          _lpBalance = wallet.balance;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _purchaseFreeze() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _freezeStatus == null) return;

    if (_lpBalance < _freezeStatus!.freezeCost) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Not enough LP! Need ${_freezeStatus!.freezeCost} LP'),
          backgroundColor: Colors.red.shade700,
        ),
      );
      return;
    }

    try {
      setState(() => _isPurchasing = true);

      await _dashboardService.purchaseStreakFreeze(user.uid);

      if (mounted) {
        // Haptic feedback for successful purchase
        HapticFeedbackService().freezePurchased();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.ac_unit, color: Colors.white),
                SizedBox(width: 8),
                Text('Streak Freeze purchased!'),
              ],
            ),
            backgroundColor: Colors.blue.shade700,
          ),
        );

        // Reload data
        await _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to purchase: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
        setState(() => _isPurchasing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Don't show widget if streak is not at risk and user has freezes
    if (!_isLoading &&
        _freezeStatus != null &&
        !_freezeStatus!.streakAtRisk &&
        _freezeStatus!.freezesOwned > 0) {
      return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _freezeStatus?.streakAtRisk == true
              ? [
                  Colors.orange.withValues(alpha: 0.3),
                  Colors.red.withValues(alpha: 0.2),
                ]
              : [
                  Colors.blue.withValues(alpha: 0.3),
                  Colors.cyan.withValues(alpha: 0.2),
                ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _freezeStatus?.streakAtRisk == true
              ? Colors.orange.withValues(alpha: 0.3)
              : Colors.blue.withValues(alpha: 0.3),
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: _isLoading
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : _error != null
              ? Center(
                  child: Text(
                    'Failed to load',
                    style: TextStyle(color: Colors.red.shade300),
                  ),
                )
              : _buildContent(),
    );
  }

  Widget _buildContent() {
    if (_freezeStatus == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with warning if at risk
        Row(
          children: [
            Icon(
              _freezeStatus!.streakAtRisk
                  ? Icons.warning_amber_rounded
                  : Icons.ac_unit,
              color: _freezeStatus!.streakAtRisk ? Colors.orange : Colors.cyan,
              size: 24,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _freezeStatus!.streakAtRisk
                        ? 'Streak at Risk!'
                        : 'Streak Freeze',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _freezeStatus!.streakAtRisk
                          ? Colors.orange
                          : Colors.white,
                    ),
                  ),
                  if (_freezeStatus!.streakAtRisk)
                    Text(
                      'Study today or use a freeze to protect your ${_freezeStatus!.currentStreak}-day streak',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Freeze inventory
        Row(
          children: [
            // Current freezes
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        3,
                        (index) => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Icon(
                            Icons.ac_unit,
                            color: index < _freezeStatus!.freezesOwned
                                ? Colors.cyan
                                : Colors.grey.shade700,
                            size: 24,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_freezeStatus!.freezesOwned}/3 Freezes',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(width: 12),

            // Purchase button
            if (_freezeStatus!.freezesOwned < 3)
              Expanded(
                child: ElevatedButton(
                  onPressed:
                      _isPurchasing || _lpBalance < _freezeStatus!.freezeCost
                          ? null
                          : _purchaseFreeze,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyan.withValues(alpha: 0.3),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isPurchasing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Column(
                          children: [
                            const Text(
                              'Buy Freeze',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              '${_freezeStatus!.freezeCost} LP',
                              style: TextStyle(
                                fontSize: 12,
                                color: _lpBalance >= _freezeStatus!.freezeCost
                                    ? Colors.cyan.shade200
                                    : Colors.red.shade300,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
          ],
        ),

        // Weekly usage info
        if (_freezeStatus!.freezesUsedThisWeek > 0) ...[
          const SizedBox(height: 8),
          Text(
            '${_freezeStatus!.freezesUsedThisWeek} freeze(s) used this week',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 11,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}
