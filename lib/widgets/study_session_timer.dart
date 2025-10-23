import 'package:flutter/material.dart';
import 'dart:async';
import '../services/sound_service.dart';

class StudySessionTimer extends StatefulWidget {
  const StudySessionTimer({
    super.key,
    required this.studyDuration,
    required this.breakDuration,
    this.onStudyComplete,
    this.onBreakComplete,
    this.onSessionComplete,
  });
  final Duration studyDuration;
  final Duration breakDuration;
  final VoidCallback? onStudyComplete;
  final VoidCallback? onBreakComplete;
  final VoidCallback? onSessionComplete;

  @override
  State<StudySessionTimer> createState() => _StudySessionTimerState();
}

class _StudySessionTimerState extends State<StudySessionTimer>
    with TickerProviderStateMixin {
  Timer? _timer;
  Duration _remainingTime = Duration.zero;
  bool _isStudyPhase = true;
  bool _isRunning = false;
  bool _isPaused = false;

  late AnimationController _progressController;
  late Animation<double> _progressAnimation;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _resetTimer();
  }

  void _initializeAnimations() {
    _progressController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _progressAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _progressController,
      curve: Curves.easeInOut,
    ));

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

  @override
  void dispose() {
    _timer?.cancel();
    _progressController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _resetTimer() {
    setState(() {
      _isStudyPhase = true;
      _remainingTime = widget.studyDuration;
      _isRunning = false;
      _isPaused = false;
    });
    _progressController.reset();
    _pulseController.stop();
  }

  void _startTimer() {
    if (_isPaused) {
      _resumeTimer();
      return;
    }

    setState(() {
      _isRunning = true;
      _isPaused = false;
    });

    _pulseController.repeat(reverse: true);
    _progressController.forward();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingTime.inSeconds > 0) {
        setState(() {
          _remainingTime = Duration(seconds: _remainingTime.inSeconds - 1);
        });
      } else {
        _completePhase();
      }
    });
  }

  void _pauseTimer() {
    setState(() {
      _isRunning = false;
      _isPaused = true;
    });

    _timer?.cancel();
    _pulseController.stop();
    _progressController.stop();
  }

  void _resumeTimer() {
    setState(() {
      _isRunning = true;
      _isPaused = false;
    });

    _pulseController.repeat(reverse: true);
    _progressController.forward();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingTime.inSeconds > 0) {
        setState(() {
          _remainingTime = Duration(seconds: _remainingTime.inSeconds - 1);
        });
      } else {
        _completePhase();
      }
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _pulseController.stop();
    _progressController.reset();
    _resetTimer();
  }

  Future<void> _completePhase() async {
    _timer?.cancel();
    _pulseController.stop();

    if (_isStudyPhase) {
      // Study phase completed, start break
      setState(() {
        _isStudyPhase = false;
        _remainingTime = widget.breakDuration;
        _isRunning = false;
        _isPaused = false;
      });
      _progressController.reset();

      // Play session complete sound
      await SoundService().playSessionComplete();

      widget.onStudyComplete?.call();
      _showBreakNotification();
    } else {
      // Break completed, session finished
      // Play session complete sound
      await SoundService().playSessionComplete();

      _resetTimer();
      widget.onBreakComplete?.call();
      widget.onSessionComplete?.call();
      _showSessionCompleteNotification();
    }
  }

  void _showBreakNotification() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.coffee, color: Colors.orange),
            SizedBox(width: 8),
            Text('Break Time!'),
          ],
        ),
        content: const Text(
            'Great job! Time for a well-deserved break. Take a few minutes to rest and recharge.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _startTimer(); // Start break timer
            },
            child: const Text('Start Break'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _resetTimer(); // Skip break
            },
            child: const Text('Skip Break'),
          ),
        ],
      ),
    );
  }

  void _showSessionCompleteNotification() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.celebration, color: Colors.green),
            SizedBox(width: 8),
            Text('Session Complete!'),
          ],
        ),
        content: const Text(
            'Excellent work! You\'ve completed your study session. Keep up the great progress!'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _resetTimer();
            },
            child: const Text('Start New Session'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  double get _progress {
    final totalDuration =
        _isStudyPhase ? widget.studyDuration : widget.breakDuration;
    return 1.0 - (_remainingTime.inSeconds / totalDuration.inSeconds);
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isStudyPhase
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.3)
              : Colors.orange.withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Phase indicator
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _isStudyPhase ? Icons.school : Icons.coffee,
                color: _isStudyPhase
                    ? Theme.of(context).colorScheme.primary
                    : Colors.orange,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                _isStudyPhase ? 'Study Time' : 'Break Time',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: _isStudyPhase
                          ? Theme.of(context).colorScheme.primary
                          : Colors.orange,
                    ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Timer display
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _isRunning ? _pulseAnimation.value : 1.0,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isStudyPhase
                        ? Theme.of(context)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.1)
                        : Colors.orange.withValues(alpha: 0.1),
                    border: Border.all(
                      color: _isStudyPhase
                          ? Theme.of(context).colorScheme.primary
                          : Colors.orange,
                      width: 4,
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Progress circle
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: _progressAnimation,
                          builder: (context, child) {
                            return CircularProgressIndicator(
                              value: _progress * _progressAnimation.value,
                              strokeWidth: 8,
                              backgroundColor: Colors.transparent,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                _isStudyPhase
                                    ? Theme.of(context).colorScheme.primary
                                    : Colors.orange,
                              ),
                            );
                          },
                        ),
                      ),
                      // Time display
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _formatDuration(_remainingTime),
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: _isStudyPhase
                                        ? Theme.of(context).colorScheme.primary
                                        : Colors.orange,
                                  ),
                            ),
                            Text(
                              _isStudyPhase ? 'Study' : 'Break',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: _isStudyPhase
                                        ? Theme.of(context).colorScheme.primary
                                        : Colors.orange,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 24),

          // Control buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Stop button
              _buildControlButton(
                icon: Icons.stop,
                color: Colors.red,
                onPressed: _stopTimer,
                tooltip: 'Stop Session',
              ),

              // Play/Pause button
              _buildControlButton(
                icon: _isRunning ? Icons.pause : Icons.play_arrow,
                color: _isRunning ? Colors.orange : Colors.green,
                onPressed: _isRunning ? _pauseTimer : _startTimer,
                tooltip: _isRunning ? 'Pause' : 'Start',
                isPrimary: true,
              ),

              // Reset button
              _buildControlButton(
                icon: Icons.refresh,
                color: Colors.blue,
                onPressed: _resetTimer,
                tooltip: 'Reset Timer',
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Session info
          Text(
            '${_formatDuration(widget.studyDuration)} study • ${_formatDuration(widget.breakDuration)} break',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required Color color,
    required VoidCallback onPressed,
    required String tooltip,
    bool isPrimary = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          width: isPrimary ? 60 : 50,
          height: isPrimary ? 60 : 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            icon,
            color: Colors.white,
            size: isPrimary ? 28 : 24,
          ),
        ),
      ),
    );
  }
}
