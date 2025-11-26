import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui';

/// WhatsApp/Telegram-style disappearing messages timer picker
/// Allows setting message expiration time for privacy
class DisappearingMessagesPicker extends StatefulWidget {
  final Duration? currentDuration;
  final Function(Duration?) onDurationSelected;
  final bool isGroupChat;

  const DisappearingMessagesPicker({
    super.key,
    this.currentDuration,
    required this.onDurationSelected,
    this.isGroupChat = false,
  });

  @override
  State<DisappearingMessagesPicker> createState() =>
      _DisappearingMessagesPickerState();

  /// Show as bottom sheet
  static Future<Duration?> show({
    required BuildContext context,
    Duration? currentDuration,
    bool isGroupChat = false,
  }) async {
    return showModalBottomSheet<Duration?>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => DisappearingMessagesPicker(
        currentDuration: currentDuration,
        isGroupChat: isGroupChat,
        onDurationSelected: (duration) {
          Navigator.pop(context, duration);
        },
      ),
    );
  }
}

class _DisappearingMessagesPickerState extends State<DisappearingMessagesPicker>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _slideAnimation;
  late Animation<double> _fadeAnimation;
  Duration? _selectedDuration;

  // Predefined durations like WhatsApp
  static const List<_TimerOption> _timerOptions = [
    _TimerOption(
      duration: null,
      label: 'Off',
      subtitle: 'Messages won\'t disappear',
      icon: Icons.visibility,
    ),
    _TimerOption(
      duration: Duration(hours: 24),
      label: '24 hours',
      subtitle: 'For daily conversations',
      icon: Icons.schedule,
    ),
    _TimerOption(
      duration: Duration(days: 7),
      label: '7 days',
      subtitle: 'For weekly updates',
      icon: Icons.calendar_today,
    ),
    _TimerOption(
      duration: Duration(days: 90),
      label: '90 days',
      subtitle: 'For long-term chats',
      icon: Icons.calendar_month,
    ),
  ];

  // Additional quick options
  static const List<_TimerOption> _quickOptions = [
    _TimerOption(
      duration: Duration(seconds: 30),
      label: '30 seconds',
      subtitle: 'Super private',
      icon: Icons.timer,
    ),
    _TimerOption(
      duration: Duration(minutes: 5),
      label: '5 minutes',
      subtitle: 'Quick messages',
      icon: Icons.timer,
    ),
    _TimerOption(
      duration: Duration(hours: 1),
      label: '1 hour',
      subtitle: 'Short conversations',
      icon: Icons.hourglass_bottom,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedDuration = widget.currentDuration;

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _slideAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _selectDuration(Duration? duration) {
    HapticFeedback.selectionClick();
    setState(() => _selectedDuration = duration);
  }

  void _confirm() {
    HapticFeedback.mediumImpact();
    widget.onDurationSelected(_selectedDuration);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: Transform.translate(
            offset: Offset(0, 300 * _slideAnimation.value),
            child: _buildContent(),
          ),
        );
      },
    );
  }

  Widget _buildContent() {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              _buildHandle(),
              // Header
              _buildHeader(),
              // Info banner
              _buildInfoBanner(),
              // Timer options
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Main options
                      _buildSectionTitle('Timer Options'),
                      const SizedBox(height: 8),
                      ..._timerOptions.map(_buildTimerOption),
                      const SizedBox(height: 20),
                      // Quick options (expandable)
                      _buildQuickOptionsSection(),
                      const SizedBox(height: 20),
                      // Custom duration
                      _buildCustomDurationOption(),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
              // Confirm button
              _buildConfirmButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHandle() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: Colors.grey.shade600,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.timer_outlined,
              color: Colors.blue.shade300,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Disappearing Messages',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  widget.isGroupChat
                      ? 'Messages will disappear for everyone'
                      : 'Messages will disappear after the timer',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(
              Icons.close,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.amber.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            color: Colors.amber.shade300,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'When turned on, new messages will disappear after the selected time. This doesn\'t affect existing messages.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.amber.shade200,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Colors.white.withValues(alpha: 0.5),
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildTimerOption(_TimerOption option) {
    final isSelected = _selectedDuration == option.duration;

    return GestureDetector(
      onTap: () => _selectDuration(option.duration),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.blue.withValues(alpha: 0.2)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? Colors.blue.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.1),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.blue.withValues(alpha: 0.3)
                    : Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                option.icon,
                size: 20,
                color: isSelected ? Colors.blue.shade300 : Colors.white70,
              ),
            ),
            const SizedBox(width: 12),
            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.blue.shade200 : Colors.white,
                    ),
                  ),
                  Text(
                    option.subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
            // Checkmark
            AnimatedOpacity(
              opacity: isSelected ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickOptionsSection() {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(
        'Quick Options',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.white.withValues(alpha: 0.5),
        ),
      ),
      iconColor: Colors.white.withValues(alpha: 0.5),
      collapsedIconColor: Colors.white.withValues(alpha: 0.5),
      children: _quickOptions.map(_buildTimerOption).toList(),
    );
  }

  Widget _buildCustomDurationOption() {
    return GestureDetector(
      onTap: _showCustomDurationPicker,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.purple.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.edit_outlined,
                size: 20,
                color: Colors.purple.shade300,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Custom Duration',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Set a specific time',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ],
        ),
      ),
    );
  }

  void _showCustomDurationPicker() {
    HapticFeedback.selectionClick();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _CustomDurationPicker(
        initialDuration: _selectedDuration,
        onDurationSelected: (duration) {
          setState(() => _selectedDuration = duration);
          Navigator.pop(context);
        },
      ),
    );
  }

  Widget _buildConfirmButton() {
    final String buttonText;
    if (_selectedDuration == null) {
      buttonText = 'Turn Off Disappearing Messages';
    } else {
      buttonText = 'Set to ${_formatDuration(_selectedDuration!)}';
    }

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _confirm,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade600,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              buttonText,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    if (duration.inDays >= 1) {
      final days = duration.inDays;
      return '$days ${days == 1 ? 'day' : 'days'}';
    } else if (duration.inHours >= 1) {
      final hours = duration.inHours;
      return '$hours ${hours == 1 ? 'hour' : 'hours'}';
    } else if (duration.inMinutes >= 1) {
      final minutes = duration.inMinutes;
      return '$minutes ${minutes == 1 ? 'minute' : 'minutes'}';
    } else {
      final seconds = duration.inSeconds;
      return '$seconds ${seconds == 1 ? 'second' : 'seconds'}';
    }
  }
}

class _TimerOption {
  final Duration? duration;
  final String label;
  final String subtitle;
  final IconData icon;

  const _TimerOption({
    required this.duration,
    required this.label,
    required this.subtitle,
    required this.icon,
  });
}

/// Custom duration picker for specific time
class _CustomDurationPicker extends StatefulWidget {
  final Duration? initialDuration;
  final Function(Duration) onDurationSelected;

  const _CustomDurationPicker({
    this.initialDuration,
    required this.onDurationSelected,
  });

  @override
  State<_CustomDurationPicker> createState() => _CustomDurationPickerState();
}

class _CustomDurationPickerState extends State<_CustomDurationPicker> {
  int _days = 0;
  int _hours = 0;
  int _minutes = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialDuration != null) {
      _days = widget.initialDuration!.inDays;
      _hours = widget.initialDuration!.inHours % 24;
      _minutes = widget.initialDuration!.inMinutes % 60;
    }
  }

  Duration get _currentDuration => Duration(
        days: _days,
        hours: _hours,
        minutes: _minutes,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade600,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          // Title
          const Text(
            'Custom Duration',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 24),
          // Pickers
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildNumberPicker(
                label: 'Days',
                value: _days,
                maxValue: 365,
                onChanged: (v) => setState(() => _days = v),
              ),
              _buildNumberPicker(
                label: 'Hours',
                value: _hours,
                maxValue: 23,
                onChanged: (v) => setState(() => _hours = v),
              ),
              _buildNumberPicker(
                label: 'Minutes',
                value: _minutes,
                maxValue: 59,
                onChanged: (v) => setState(() => _minutes = v),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Preview
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 18,
                  color: Colors.blue.shade300,
                ),
                const SizedBox(width: 8),
                Text(
                  _formatDurationPreview(),
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.blue.shade200,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Confirm
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _currentDuration.inMinutes > 0
                  ? () => widget.onDurationSelected(_currentDuration)
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                disabledBackgroundColor: Colors.grey.shade800,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Set Custom Duration',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 10),
        ],
      ),
    );
  }

  Widget _buildNumberPicker({
    required String label,
    required int value,
    required int maxValue,
    required ValueChanged<int> onChanged,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withValues(alpha: 0.5),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: 80,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              // Increment
              IconButton(
                onPressed: value < maxValue
                    ? () {
                        HapticFeedback.selectionClick();
                        onChanged(value + 1);
                      }
                    : null,
                icon: Icon(
                  Icons.keyboard_arrow_up,
                  color: value < maxValue
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.2),
                ),
              ),
              // Value
              Text(
                value.toString().padLeft(2, '0'),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              // Decrement
              IconButton(
                onPressed: value > 0
                    ? () {
                        HapticFeedback.selectionClick();
                        onChanged(value - 1);
                      }
                    : null,
                icon: Icon(
                  Icons.keyboard_arrow_down,
                  color: value > 0
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.2),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDurationPreview() {
    final parts = <String>[];
    if (_days > 0) parts.add('$_days ${_days == 1 ? 'day' : 'days'}');
    if (_hours > 0) parts.add('$_hours ${_hours == 1 ? 'hour' : 'hours'}');
    if (_minutes > 0) {
      parts.add('$_minutes ${_minutes == 1 ? 'minute' : 'minutes'}');
    }
    if (parts.isEmpty) return 'Select a duration';
    return parts.join(', ');
  }
}

/// Indicator shown on messages that will disappear
class DisappearingMessageIndicator extends StatefulWidget {
  final Duration expiresIn;
  final bool isCompact;

  const DisappearingMessageIndicator({
    super.key,
    required this.expiresIn,
    this.isCompact = false,
  });

  @override
  State<DisappearingMessageIndicator> createState() =>
      _DisappearingMessageIndicatorState();
}

class _DisappearingMessageIndicatorState
    extends State<DisappearingMessageIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isCompact) {
      return AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Opacity(
            opacity: _pulseAnimation.value,
            child: Icon(
              Icons.timer_outlined,
              size: 12,
              color: Colors.orange.shade300,
            ),
          );
        },
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.orange.withValues(alpha: 0.2 * _pulseAnimation.value),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.timer_outlined,
                size: 14,
                color: Colors.orange.shade300,
              ),
              const SizedBox(width: 4),
              Text(
                _formatTimeRemaining(),
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.orange.shade200,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatTimeRemaining() {
    final duration = widget.expiresIn;
    if (duration.inDays > 0) {
      return '${duration.inDays}d';
    } else if (duration.inHours > 0) {
      return '${duration.inHours}h';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m';
    } else {
      return '${duration.inSeconds}s';
    }
  }
}

/// Chat header badge showing disappearing messages status
class DisappearingMessagesBadge extends StatelessWidget {
  final Duration? duration;
  final VoidCallback? onTap;

  const DisappearingMessagesBadge({
    super.key,
    this.duration,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: duration != null
              ? Colors.blue.withValues(alpha: 0.2)
              : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              duration != null ? Icons.timer : Icons.timer_off_outlined,
              size: 14,
              color: duration != null
                  ? Colors.blue.shade300
                  : Colors.white.withValues(alpha: 0.5),
            ),
            if (duration != null) ...[
              const SizedBox(width: 4),
              Text(
                _formatDuration(duration!),
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.blue.shade200,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    if (duration.inDays >= 1) {
      return '${duration.inDays}d';
    } else if (duration.inHours >= 1) {
      return '${duration.inHours}h';
    } else if (duration.inMinutes >= 1) {
      return '${duration.inMinutes}m';
    } else {
      return '${duration.inSeconds}s';
    }
  }
}
