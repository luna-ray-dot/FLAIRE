import 'package:flutter/material.dart';
import '../../utils/input_validator.dart';

/// Password strength indicator widget
/// Shows real-time feedback on password strength with visual indicators
class PasswordStrengthIndicator extends StatelessWidget {
  /// The password to evaluate
  final String password;

  /// Whether to show the strength text label
  final bool showLabel;

  /// Whether to show hints for improvement
  final bool showHint;

  const PasswordStrengthIndicator({
    super.key,
    required this.password,
    this.showLabel = true,
    this.showHint = true,
  });

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) {
      return const SizedBox.shrink();
    }

    final strength =
        InputValidatorPasswordStrength.getPasswordStrength(password);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _getStrengthValue(strength),
                  backgroundColor: Colors.grey.shade300,
                  valueColor:
                      AlwaysStoppedAnimation(_getStrengthColor(strength)),
                  minHeight: 8,
                ),
              ),
            ),
            if (showLabel) ...[
              const SizedBox(width: 8),
              Text(
                _getStrengthText(strength),
                style: TextStyle(
                  color: _getStrengthColor(strength),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
        if (showHint) ...[
          const SizedBox(height: 8),
          Text(
            _getStrengthHint(strength, password),
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ],
    );
  }

  /// Get progress bar value (0.0 to 1.0)
  double _getStrengthValue(PasswordStrength strength) {
    switch (strength) {
      case PasswordStrength.weak:
        return 0.33;
      case PasswordStrength.medium:
        return 0.66;
      case PasswordStrength.strong:
        return 1.0;
    }
  }

  /// Get color based on strength
  Color _getStrengthColor(PasswordStrength strength) {
    switch (strength) {
      case PasswordStrength.weak:
        return Colors.red;
      case PasswordStrength.medium:
        return Colors.orange;
      case PasswordStrength.strong:
        return Colors.green;
    }
  }

  /// Get strength text label
  String _getStrengthText(PasswordStrength strength) {
    switch (strength) {
      case PasswordStrength.weak:
        return 'Weak';
      case PasswordStrength.medium:
        return 'Medium';
      case PasswordStrength.strong:
        return 'Strong';
    }
  }

  /// Get contextual hint based on password weakness
  String _getStrengthHint(PasswordStrength strength, String password) {
    final hasUppercase = RegExp(r'[A-Z]').hasMatch(password);
    final hasLowercase = RegExp(r'[a-z]').hasMatch(password);
    final hasDigit = RegExp(r'[0-9]').hasMatch(password);
    final hasSpecialChar = RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password);

    switch (strength) {
      case PasswordStrength.weak:
        final List<String> missing = [];
        if (!hasUppercase) missing.add('uppercase letters');
        if (!hasLowercase) missing.add('lowercase letters');
        if (!hasDigit) missing.add('numbers');
        if (!hasSpecialChar) missing.add('special characters');
        if (password.length < 12) missing.add('more length');

        if (missing.isEmpty) {
          return 'Try avoiding common passwords and sequential characters';
        }
        return 'Add: ${missing.take(2).join(', ')}';

      case PasswordStrength.medium:
        if (password.length < 12) {
          return 'Good! Consider making it longer for extra security';
        }
        return 'Good! Add more variety for a stronger password';

      case PasswordStrength.strong:
        return '✓ Excellent! Your password is strong';
    }
  }
}

/// Compact version of password strength indicator
/// Shows only the colored bar without text
class PasswordStrengthIndicatorCompact extends StatelessWidget {
  final String password;

  const PasswordStrengthIndicatorCompact({
    super.key,
    required this.password,
  });

  @override
  Widget build(BuildContext context) {
    return PasswordStrengthIndicator(
      password: password,
      showLabel: false,
      showHint: false,
    );
  }
}
