import 'dart:math';

/// Utility class for generating and validating group invite codes
class InviteCodeGenerator {
  static const String _chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  static const int _codeLength = 6;
  static final Random _random = Random();

  /// Generate a random 6-character alphanumeric invite code
  static String generate() {
    return String.fromCharCodes(
      Iterable.generate(
        _codeLength,
        (_) => _chars.codeUnitAt(_random.nextInt(_chars.length)),
      ),
    );
  }

  /// Validate invite code format (6 uppercase alphanumeric characters)
  static bool isValid(String code) {
    if (code.length != _codeLength) return false;
    return RegExp(r'^[A-Z0-9]{6}$').hasMatch(code);
  }

  /// Format invite code with hyphen in the middle (ABC-123)
  static String format(String code) {
    if (code.length == _codeLength) {
      return '${code.substring(0, 3)}-${code.substring(3)}';
    }
    return code;
  }

  /// Remove formatting from invite code (ABC-123 → ABC123)
  static String unformat(String formattedCode) {
    return formattedCode.replaceAll('-', '');
  }
}
