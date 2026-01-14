import 'dart:async';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

/// Widget that displays connection status during battles
class BattleConnectionIndicator extends StatefulWidget {
  final VoidCallback? onReconnect;

  const BattleConnectionIndicator({
    super.key,
    this.onReconnect,
  });

  @override
  State<BattleConnectionIndicator> createState() =>
      _BattleConnectionIndicatorState();
}

class _BattleConnectionIndicatorState extends State<BattleConnectionIndicator>
    with SingleTickerProviderStateMixin {
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  bool _isConnected = true;
  bool _wasDisconnected = false;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _checkInitialConnection();
    _listenToConnectivity();
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _checkInitialConnection() async {
    final result = await Connectivity().checkConnectivity();
    if (mounted) {
      setState(() {
        _isConnected =
            result.isNotEmpty && !result.contains(ConnectivityResult.none);
      });
    }
  }

  void _listenToConnectivity() {
    _connectivitySubscription =
        Connectivity().onConnectivityChanged.listen((results) {
      final result =
          results.isNotEmpty ? results.first : ConnectivityResult.none;
      final wasConnected = _isConnected;
      final isNowConnected = result != ConnectivityResult.none;

      if (mounted) {
        setState(() {
          _isConnected = isNowConnected;
          if (!wasConnected && isNowConnected) {
            // Just reconnected
            _wasDisconnected = true;
            _hideReconnectedMessageAfterDelay();
          }
        });
      }
    });
  }

  void _hideReconnectedMessageAfterDelay() {
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _wasDisconnected = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isConnected && !_wasDisconnected) {
      return const SizedBox.shrink();
    }

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Opacity(
          opacity: _isConnected ? 1.0 : (0.6 + (_pulseController.value * 0.4)),
          child: Material(
            color: _isConnected ? Colors.green : Colors.orange,
            elevation: 4,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    _isConnected ? Icons.wifi : Icons.wifi_off,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _isConnected
                          ? 'Connection restored!'
                          : 'Connection lost. Reconnecting...',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (!_isConnected && widget.onReconnect != null)
                    TextButton(
                      onPressed: widget.onReconnect,
                      child: const Text(
                        'Retry',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Widget that displays a countdown timer for battle turns
class BattleTurnTimer extends StatefulWidget {
  final DateTime turnStartedAt;
  final int turnTimeoutSeconds;
  final VoidCallback onTimeout;
  final VoidCallback? onWarning;

  const BattleTurnTimer({
    super.key,
    required this.turnStartedAt,
    required this.turnTimeoutSeconds,
    required this.onTimeout,
    this.onWarning,
  });

  @override
  State<BattleTurnTimer> createState() => _BattleTurnTimerState();
}

class _BattleTurnTimerState extends State<BattleTurnTimer>
    with SingleTickerProviderStateMixin {
  late Timer _timer;
  int _remainingSeconds = 0;
  bool _hasWarned = false;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _calculateRemainingTime();
    _startTimer();
  }

  @override
  void dispose() {
    _timer.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _calculateRemainingTime() {
    final elapsed = DateTime.now().difference(widget.turnStartedAt).inSeconds;
    _remainingSeconds = widget.turnTimeoutSeconds - elapsed;

    if (_remainingSeconds <= 0) {
      _remainingSeconds = 0;
      widget.onTimeout();
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        _remainingSeconds--;

        // Warning at 10 seconds
        if (_remainingSeconds == 10 && !_hasWarned) {
          _hasWarned = true;
          widget.onWarning?.call();
          _pulseController.repeat(reverse: true);
        }

        // Timeout
        if (_remainingSeconds <= 0) {
          _remainingSeconds = 0;
          timer.cancel();
          widget.onTimeout();
        }
      });
    });
  }

  Color _getTimerColor() {
    if (_remainingSeconds <= 10) {
      return Colors.red;
    } else if (_remainingSeconds <= 30) {
      return Colors.orange;
    } else {
      return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;
    final timeString =
        '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final scale = _remainingSeconds <= 10
            ? 1.0 + (_pulseController.value * 0.1)
            : 1.0;

        return Transform.scale(
          scale: scale,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: _getTimerColor(),
              borderRadius: BorderRadius.circular(20),
              boxShadow: _remainingSeconds <= 10
                  ? [
                      BoxShadow(
                        color: Colors.red.withValues(alpha: 0.5),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _remainingSeconds <= 10 ? Icons.warning : Icons.timer,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  timeString,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFeatures: [
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Widget that shows a warning when time is running out
class BattleTimeoutWarning extends StatefulWidget {
  final int secondsRemaining;

  const BattleTimeoutWarning({
    super.key,
    required this.secondsRemaining,
  });

  @override
  State<BattleTimeoutWarning> createState() => _BattleTimeoutWarningState();
}

class _BattleTimeoutWarningState extends State<BattleTimeoutWarning>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Opacity(
          opacity: _opacityAnimation.value,
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.red.shade700,
                    Colors.red.shade900,
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withValues(alpha: 0.5),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Time Running Out!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Answer within ${widget.secondsRemaining} seconds',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
