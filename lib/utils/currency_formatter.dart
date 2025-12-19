// Currency Formatting Utilities for FLAIRE App
//
// This utility provides consistent formatting for the app's internal
// currency system (LP - Learning Points).
//
// NOTE: Subscription prices remain in USD and should NOT use these formatters.

class CurrencyFormatter {
  /// Formats LP (Learning Points) with appropriate abbreviations
  ///
  /// Examples:
  /// - 500 → "500 LP"
  /// - 1500 → "1.5K LP"
  /// - 2500000 → "2.5M LP"
  static String formatLP(double amount) {
    if (amount >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)}M LP';
    } else if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(1)}K LP';
    } else {
      return '${amount.toStringAsFixed(0)} LP';
    }
  }

  /// Formats LP with full number (no abbreviations)
  ///
  /// Examples:
  /// - 500 → "500 LP"
  /// - 1500 → "1,500 LP"
  /// - 2500000 → "2,500,000 LP"
  static String formatLPFull(double amount) {
    final formatted = amount.toStringAsFixed(0);
    final parts = <String>[];
    final chars = formatted.split('').reversed.toList();

    for (var i = 0; i < chars.length; i++) {
      if (i > 0 && i % 3 == 0) {
        parts.add(',');
      }
      parts.add(chars[i]);
    }

    return '${parts.reversed.join('')} LP';
  }

  /// Formats LP for compact display (without "LP" suffix)
  /// Useful for charts and tight spaces
  ///
  /// Examples:
  /// - 500 → "500"
  /// - 1500 → "1.5K"
  /// - 2500000 → "2.5M"
  static String formatLPCompact(double amount) {
    if (amount >= 1000000) {
      return '${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(1)}K';
    } else {
      return amount.toStringAsFixed(0);
    }
  }

  /// Formats LP for goal descriptions
  ///
  /// Examples:
  /// - 1000 → "1,000 LP"
  /// - 5000 → "5,000 LP"
  static String formatLPGoal(int amount) {
    return formatLPFull(amount.toDouble());
  }

  /// Formats LP earned message
  ///
  /// Examples:
  /// - 1000 → "Earned 1,000 LP!"
  static String formatLPEarned(int amount) {
    return 'Earned ${formatLPFull(amount.toDouble())}!';
  }

  /// Formats LP milestone message
  ///
  /// Examples:
  /// - 5000 → "Reached 5,000 LP!"
  static String formatLPMilestone(int amount) {
    return 'Reached ${formatLPFull(amount.toDouble())}!';
  }

  /// Parses LP string back to double
  ///
  /// Examples:
  /// - "1.5K LP" → 1500.0
  /// - "2.5M LP" → 2500000.0
  /// - "500 LP" → 500.0
  static double parseLP(String lpString) {
    final cleaned = lpString.replaceAll(RegExp(r'[^\d.KM]'), '');

    if (cleaned.contains('M')) {
      final number = double.parse(cleaned.replaceAll('M', ''));
      return number * 1000000;
    } else if (cleaned.contains('K')) {
      final number = double.parse(cleaned.replaceAll('K', ''));
      return number * 1000;
    } else {
      return double.parse(cleaned);
    }
  }
}
