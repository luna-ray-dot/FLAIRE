/// Input validation and sanitization service
///
/// Provides security against XSS attacks, validates user input,
/// and enforces password strength requirements.
class InputValidator {
  /// Sanitize text to prevent XSS attacks
  ///
  /// Escapes HTML special characters that could be used for XSS injection.
  ///
  /// Usage:
  /// ```dart
  /// final safeText = InputValidator.sanitizeText(userInput);
  /// ```
  static String sanitizeText(String input) {
    return input
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#x27;')
        .replaceAll('&', '&amp;')
        .replaceAll('/', '&#x2F;')
        .trim();
  }

  /// Sanitize for HTML attribute context
  static String sanitizeAttribute(String input) {
    return input
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#x27;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .trim();
  }

  /// Sanitize for JavaScript context
  static String sanitizeJavaScript(String input) {
    return input
        .replaceAll('\\', '\\\\')
        .replaceAll("'", "\\'")
        .replaceAll('"', '\\"')
        .replaceAll('<', '\\x3C')
        .replaceAll('>', '\\x3E')
        .replaceAll('&', '\\x26')
        .trim();
  }

  /// Validate email address
  ///
  /// Returns true if the email is valid according to RFC 5322 simplified.
  ///
  /// Usage:
  /// ```dart
  /// if (!InputValidator.isValidEmail(email)) {
  ///   return 'Please enter a valid email';
  /// }
  /// ```
  static bool isValidEmail(String email) {
    if (email.isEmpty) return false;

    // RFC 5322 simplified regex
    final emailRegex = RegExp(
      r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)*$",
    );

    return emailRegex.hasMatch(email.trim());
  }

  /// Validate phone number (international format)
  static bool isValidPhoneNumber(String phone) {
    if (phone.isEmpty) return false;

    // International phone number format (E.164)
    final phoneRegex = RegExp(r'^\+?[1-9]\d{1,14}$');
    final digitsOnly = phone.replaceAll(RegExp(r'[^\d+]'), '');

    return phoneRegex.hasMatch(digitsOnly);
  }

  /// Check password strength
  ///
  /// Returns true if password meets all requirements:
  /// - At least 8 characters
  /// - Contains at least one uppercase letter
  /// - Contains at least one lowercase letter
  /// - Contains at least one number
  /// - Contains at least one special character
  ///
  /// Usage:
  /// ```dart
  /// if (!InputValidator.isStrongPassword(password)) {
  ///   return 'Password does not meet strength requirements';
  /// }
  /// ```
  static bool isStrongPassword(String password) {
    if (password.length < 8) return false;

    // Check for uppercase letter
    if (!RegExp(r'[A-Z]').hasMatch(password)) return false;

    // Check for lowercase letter
    if (!RegExp(r'[a-z]').hasMatch(password)) return false;

    // Check for number
    if (!RegExp(r'[0-9]').hasMatch(password)) return false;

    // Check for special character
    if (!RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password)) return false;

    return true;
  }

  /// Get password strength score (0-100)
  ///
  /// Returns a score indicating password strength:
  /// - 0-25: Very weak
  /// - 26-50: Weak
  /// - 51-75: Medium
  /// - 76-100: Strong
  static int getPasswordStrength(String password) {
    int score = 0;

    if (password.isEmpty) return 0;

    // Length score (max 40 points)
    if (password.length >= 8) score += 10;
    if (password.length >= 12) score += 10;
    if (password.length >= 16) score += 10;
    if (password.length >= 20) score += 10;

    // Character variety (max 40 points)
    if (RegExp(r'[a-z]').hasMatch(password)) score += 10; // Lowercase
    if (RegExp(r'[A-Z]').hasMatch(password)) score += 10; // Uppercase
    if (RegExp(r'[0-9]').hasMatch(password)) score += 10; // Numbers
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password)) {
      score += 10; // Special chars
    }

    // Complexity bonus (max 20 points)
    if (RegExp(r'[a-z].*[A-Z]|[A-Z].*[a-z]').hasMatch(password)) {
      score += 5; // Mixed case
    }
    if (RegExp(r'[a-zA-Z].*[0-9]|[0-9].*[a-zA-Z]').hasMatch(password)) {
      score += 5; // Letters and numbers
    }
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>].*[0-9]|[0-9].*[!@#$%^&*(),.?":{}|<>]')
        .hasMatch(password)) {
      score += 5; // Special chars and numbers
    }
    if (password.length >= 16 && isStrongPassword(password)) {
      score += 5; // Long and strong
    }

    return score.clamp(0, 100);
  }

  /// Get password strength description
  static PasswordStrength getPasswordStrengthLevel(String password) {
    final score = getPasswordStrength(password);

    if (score <= 25) return PasswordStrength.veryWeak;
    if (score <= 50) return PasswordStrength.weak;
    if (score <= 75) return PasswordStrength.medium;
    return PasswordStrength.strong;
  }

  /// Validate username
  ///
  /// Valid usernames:
  /// - 3-20 characters
  /// - Letters, numbers, underscores, hyphens only
  /// - Must start with a letter
  static bool isValidUsername(String username) {
    if (username.length < 3 || username.length > 20) return false;

    final usernameRegex = RegExp(r'^[a-zA-Z][a-zA-Z0-9_-]*$');
    return usernameRegex.hasMatch(username);
  }

  /// Validate URL
  static bool isValidUrl(String url) {
    if (url.isEmpty) return false;

    try {
      final uri = Uri.parse(url);
      return uri.hasScheme &&
          (uri.scheme == 'http' || uri.scheme == 'https') &&
          uri.hasAuthority;
    } catch (e) {
      return false;
    }
  }

  /// Validate age (must be between min and max)
  static bool isValidAge(int age, {int min = 13, int max = 120}) {
    return age >= min && age <= max;
  }

  /// Validate credit card number (Luhn algorithm)
  static bool isValidCreditCard(String cardNumber) {
    final digitsOnly = cardNumber.replaceAll(RegExp(r'[^\d]'), '');

    if (digitsOnly.length < 13 || digitsOnly.length > 19) {
      return false;
    }

    int sum = 0;
    bool isEven = false;

    for (int i = digitsOnly.length - 1; i >= 0; i--) {
      int digit = int.parse(digitsOnly[i]);

      if (isEven) {
        digit *= 2;
        if (digit > 9) {
          digit -= 9;
        }
      }

      sum += digit;
      isEven = !isEven;
    }

    return sum % 10 == 0;
  }

  /// Remove potentially dangerous SQL characters
  static String sanitizeForSQL(String input) {
    return input
        .replaceAll("'", "''") // Escape single quotes
        .replaceAll(';', '') // Remove semicolons
        .replaceAll('--', '') // Remove SQL comments
        .replaceAll('/*', '')
        .replaceAll('*/', '')
        .trim();
  }

  /// Validate file name (no path traversal)
  static bool isValidFileName(String fileName) {
    if (fileName.isEmpty) return false;

    // Check for path traversal attempts
    if (fileName.contains('..') ||
        fileName.contains('/') ||
        fileName.contains('\\')) {
      return false;
    }

    // Check for valid characters
    final fileNameRegex = RegExp(r'^[a-zA-Z0-9._-]+$');
    return fileNameRegex.hasMatch(fileName);
  }

  /// Validate that input doesn't contain script tags
  static bool containsScriptTags(String input) {
    final scriptRegex = RegExp(
      r'<script[^>]*>.*?</script>',
      caseSensitive: false,
      multiLine: true,
    );

    return scriptRegex.hasMatch(input);
  }

  /// Validate hex color code
  static bool isValidHexColor(String color) {
    final hexColorRegex = RegExp(r'^#([A-Fa-f0-9]{6}|[A-Fa-f0-9]{3})$');
    return hexColorRegex.hasMatch(color);
  }

  /// Validate date string (YYYY-MM-DD)
  static bool isValidDate(String date) {
    try {
      final parts = date.split('-');
      if (parts.length != 3) return false;

      final year = int.parse(parts[0]);
      final month = int.parse(parts[1]);
      final day = int.parse(parts[2]);

      if (year < 1900 || year > 2100) return false;
      if (month < 1 || month > 12) return false;
      if (day < 1 || day > 31) return false;

      // Validate actual date
      final dateTime = DateTime(year, month, day);
      return dateTime.year == year &&
          dateTime.month == month &&
          dateTime.day == day;
    } catch (e) {
      return false;
    }
  }

  /// Strip HTML tags from text
  static String stripHtmlTags(String input) {
    return input.replaceAll(RegExp(r'<[^>]*>'), '');
  }

  /// Validate that string doesn't exceed max length
  static bool isWithinMaxLength(String input, int maxLength) {
    return input.length <= maxLength;
  }

  /// Validate that string meets min length
  static bool meetsMinLength(String input, int minLength) {
    return input.length >= minLength;
  }

  /// Check if string contains only alphanumeric characters
  static bool isAlphanumeric(String input) {
    final alphanumericRegex = RegExp(r'^[a-zA-Z0-9]+$');
    return alphanumericRegex.hasMatch(input);
  }

  /// Check if string contains only letters
  static bool isAlpha(String input) {
    final alphaRegex = RegExp(r'^[a-zA-Z]+$');
    return alphaRegex.hasMatch(input);
  }

  /// Check if string contains only numbers
  static bool isNumeric(String input) {
    final numericRegex = RegExp(r'^[0-9]+$');
    return numericRegex.hasMatch(input);
  }
}

/// Password strength levels
enum PasswordStrength {
  veryWeak,
  weak,
  medium,
  strong;

  String get description {
    switch (this) {
      case PasswordStrength.veryWeak:
        return 'Very Weak';
      case PasswordStrength.weak:
        return 'Weak';
      case PasswordStrength.medium:
        return 'Medium';
      case PasswordStrength.strong:
        return 'Strong';
    }
  }

  String get hint {
    switch (this) {
      case PasswordStrength.veryWeak:
        return 'Add more characters, uppercase letters, numbers, and symbols';
      case PasswordStrength.weak:
        return 'Add uppercase letters, numbers, and symbols';
      case PasswordStrength.medium:
        return 'Add more characters and complexity for better security';
      case PasswordStrength.strong:
        return 'Great! Your password is strong';
    }
  }

  /// Get color for UI display
  String get colorHex {
    switch (this) {
      case PasswordStrength.veryWeak:
        return '#D32F2F'; // Red
      case PasswordStrength.weak:
        return '#F57C00'; // Orange
      case PasswordStrength.medium:
        return '#FBC02D'; // Yellow
      case PasswordStrength.strong:
        return '#388E3C'; // Green
    }
  }
}
