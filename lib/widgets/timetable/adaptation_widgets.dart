import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Subtle indicator showing a timetable slot was adapted
/// Shows a small icon with tooltip explaining why
class AdaptationIndicator extends StatelessWidget {
  const AdaptationIndicator({
    super.key,
    this.reason,
    this.adaptedAt,
  });

  final String? reason;
  final DateTime? adaptedAt;

  @override
  Widget build(BuildContext context) {
    if (reason == null) return const SizedBox.shrink();

    return Tooltip(
      message: reason!,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppTheme.accentColor.withOpacity(0.2),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.auto_fix_high,
          size: 14,
          color: AppTheme.accentColor,
        ),
      ),
    );
  }
}

/// Minimal badge showing adaptation status
class AdaptationBadge extends StatelessWidget {
  const AdaptationBadge({
    super.key,
    required this.isAdapted,
    this.reason,
  });

  final bool isAdapted;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    if (!isAdapted) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.accentColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppTheme.accentColor.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.auto_fix_high,
            size: 10,
            color: AppTheme.accentColor,
          ),
          const SizedBox(width: 4),
          Text(
            'Adapted',
            style: TextStyle(
              fontSize: 9,
              color: AppTheme.accentColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
