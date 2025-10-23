/// Comprehensive input validation and sanitization utility
/// Prevents XSS, injection attacks, and ensures data integrity
class InputValidator {
  InputValidator._();

  // Regular expressions for validation
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  static final RegExp _usernameRegex = RegExp(
    r'^[a-zA-Z0-9_-]{3,20}$',
  );

  static final RegExp _htmlTagRegex = RegExp(
    r'<[^>]*>',
    caseSensitive: false,
  );

  static final RegExp _scriptTagRegex = RegExp(
    r'<script[^>]*>.*?</script>',
    caseSensitive: false,
    dotAll: true,
  );

  static final RegExp _sqlInjectionRegex = RegExp(
    r"('|(--)|;|\/\*|\*\/|xp_|sp_|exec|execute|select|insert|update|delete|drop|create|alter)",
    caseSensitive: false,
  );

  static final RegExp _urlRegex = RegExp(
    r'^https?:\/\/(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)$',
  );

  // Dangerous HTML entities and patterns
  static final List<String> _dangerousPatterns = [
    'javascript:',
    'onerror=',
    'onload=',
    'onclick=',
    'onmouseover=',
    'onfocus=',
    'onblur=',
    r'eval\(',
    r'expression\(',
    'vbscript:',
    'data:text/html',
  ];

  /// Sanitize general text input
  /// Removes HTML tags, scripts, and dangerous patterns
  static String sanitizeText(String input, {int maxLength = 1000}) {
    if (input.isEmpty) return input;

    String sanitized = input;

    // Trim whitespace
    sanitized = sanitized.trim();

    // Enforce max length
    if (sanitized.length > maxLength) {
      sanitized = sanitized.substring(0, maxLength);
    }

    // Remove script tags
    sanitized = sanitized.replaceAll(_scriptTagRegex, '');

    // Remove HTML tags
    sanitized = sanitized.replaceAll(_htmlTagRegex, '');

    // Remove dangerous patterns
    for (final pattern in _dangerousPatterns) {
      sanitized = sanitized.replaceAll(
        RegExp(pattern, caseSensitive: false),
        '',
      );
    }

    // Encode special characters
    sanitized = _encodeHtmlEntities(sanitized);

    return sanitized;
  }

  /// Sanitize flashcard content (allows limited formatting)
  /// Preserves some safe HTML for rich text while removing dangerous code
  static String sanitizeFlashcard(String content, {int maxLength = 5000}) {
    if (content.isEmpty) return content;

    String sanitized = content;

    // Trim and enforce max length
    sanitized = sanitized.trim();
    if (sanitized.length > maxLength) {
      sanitized = sanitized.substring(0, maxLength);
    }

    // Remove script tags
    sanitized = sanitized.replaceAll(_scriptTagRegex, '');

    // Remove dangerous event handlers
    for (final pattern in _dangerousPatterns) {
      sanitized = sanitized.replaceAll(
        RegExp(pattern, caseSensitive: false),
        '',
      );
    }

    // Allow safe formatting tags but sanitize attributes
    final allowedTags = [
      'b',
      'i',
      'u',
      'br',
      'p',
      'strong',
      'em',
      'ul',
      'ol',
      'li'
    ];

    // Remove all HTML except allowed tags
    sanitized = _sanitizeHtmlTags(sanitized, allowedTags);

    return sanitized;
  }

  /// Sanitize chat messages
  static String sanitizeMessage(String message, {int maxLength = 2000}) {
    if (message.isEmpty) return message;

    String sanitized = message;

    // Trim and enforce max length
    sanitized = sanitized.trim();
    if (sanitized.length > maxLength) {
      sanitized = sanitized.substring(0, maxLength);
    }

    // Remove all HTML and scripts
    sanitized = sanitized.replaceAll(_scriptTagRegex, '');
    sanitized = sanitized.replaceAll(_htmlTagRegex, '');

    // Remove dangerous patterns
    for (final pattern in _dangerousPatterns) {
      sanitized = sanitized.replaceAll(
        RegExp(pattern, caseSensitive: false),
        '',
      );
    }

    return sanitized;
  }

  /// Sanitize username
  static String sanitizeUsername(String username) {
    if (username.isEmpty) return username;

    // Remove non-alphanumeric characters except underscore and hyphen
    String sanitized = username.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');

    // Limit length
    if (sanitized.length > 20) {
      sanitized = sanitized.substring(0, 20);
    }

    return sanitized;
  }

  /// Sanitize email
  static String sanitizeEmail(String email) {
    if (email.isEmpty) return email;

    // Basic sanitization - remove spaces and convert to lowercase
    String sanitized = email.trim().toLowerCase();

    // Remove dangerous characters
    sanitized = sanitized.replaceAll(RegExp(r'[<>"();]'), '');

    return sanitized;
  }

  /// Sanitize URL
  static String sanitizeUrl(String url) {
    if (url.isEmpty) return url;

    String sanitized = url.trim();

    // Remove javascript: and data: URLs
    if (sanitized.toLowerCase().startsWith('javascript:') ||
        sanitized.toLowerCase().startsWith('data:')) {
      return '';
    }

    // Ensure https:// or http://
    if (!sanitized.startsWith('http://') && !sanitized.startsWith('https://')) {
      sanitized = 'https://$sanitized';
    }

    return sanitized;
  }

  /// Validate email format
  static bool validateEmail(String email) {
    if (email.isEmpty) return false;
    return _emailRegex.hasMatch(email);
  }

  /// Validate username format
  static bool validateUsername(String username) {
    if (username.isEmpty) return false;
    return _usernameRegex.hasMatch(username);
  }

  /// Validate password strength
  static ValidationResult validatePassword(String password) {
    if (password.isEmpty) {
      return ValidationResult(
        isValid: false,
        message: 'Password cannot be empty',
      );
    }

    if (password.length < 8) {
      return ValidationResult(
        isValid: false,
        message: 'Password must be at least 8 characters',
      );
    }

    if (password.length > 128) {
      return ValidationResult(
        isValid: false,
        message: 'Password is too long (max 128 characters)',
      );
    }

    bool hasUppercase = password.contains(RegExp(r'[A-Z]'));
    bool hasLowercase = password.contains(RegExp(r'[a-z]'));
    bool hasDigit = password.contains(RegExp(r'[0-9]'));
    bool hasSpecialChar = password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));

    if (!hasUppercase) {
      return ValidationResult(
        isValid: false,
        message: 'Password must contain at least one uppercase letter',
      );
    }

    if (!hasLowercase) {
      return ValidationResult(
        isValid: false,
        message: 'Password must contain at least one lowercase letter',
      );
    }

    if (!hasDigit) {
      return ValidationResult(
        isValid: false,
        message: 'Password must contain at least one number',
      );
    }

    if (!hasSpecialChar) {
      return ValidationResult(
        isValid: false,
        message: 'Password must contain at least one special character',
      );
    }

    return ValidationResult(
      isValid: true,
      message: 'Password is strong',
    );
  }

  /// Validate URL format
  static bool validateUrl(String url) {
    if (url.isEmpty) return false;
    return _urlRegex.hasMatch(url);
  }

  /// Check for SQL injection patterns
  static bool containsSqlInjection(String input) {
    return _sqlInjectionRegex.hasMatch(input);
  }

  /// Check for XSS patterns
  static bool containsXss(String input) {
    // Check for script tags
    if (_scriptTagRegex.hasMatch(input)) return true;

    // Check for dangerous patterns
    for (final pattern in _dangerousPatterns) {
      if (input.toLowerCase().contains(pattern.toLowerCase())) {
        return true;
      }
    }

    return false;
  }

  /// Validate input length
  static bool validateLength(String input, {int min = 0, int max = 1000}) {
    return input.length >= min && input.length <= max;
  }

  /// Validate numeric input
  static bool validateNumeric(String input) {
    if (input.isEmpty) return false;
    return double.tryParse(input) != null;
  }

  /// Validate integer input
  static bool validateInteger(String input) {
    if (input.isEmpty) return false;
    return int.tryParse(input) != null;
  }

  /// Validate alphanumeric input
  static bool validateAlphanumeric(String input) {
    if (input.isEmpty) return false;
    return RegExp(r'^[a-zA-Z0-9]+$').hasMatch(input);
  }

  /// Comprehensive input validation
  static ValidationResult validateInput(
    String input,
    InputValidationType type, {
    int? minLength,
    int? maxLength,
    bool allowEmpty = false,
  }) {
    if (input.isEmpty && !allowEmpty) {
      return ValidationResult(isValid: false, message: 'Input cannot be empty');
    }

    if (minLength != null && input.length < minLength) {
      return ValidationResult(
        isValid: false,
        message: 'Input must be at least $minLength characters',
      );
    }

    if (maxLength != null && input.length > maxLength) {
      return ValidationResult(
        isValid: false,
        message: 'Input must be at most $maxLength characters',
      );
    }

    switch (type) {
      case InputValidationType.email:
        return ValidationResult(
          isValid: validateEmail(input),
          message:
              validateEmail(input) ? 'Valid email' : 'Invalid email format',
        );

      case InputValidationType.username:
        return ValidationResult(
          isValid: validateUsername(input),
          message: validateUsername(input)
              ? 'Valid username'
              : 'Username must be 3-20 characters (letters, numbers, _, -)',
        );

      case InputValidationType.password:
        return validatePassword(input);

      case InputValidationType.url:
        return ValidationResult(
          isValid: validateUrl(input),
          message: validateUrl(input) ? 'Valid URL' : 'Invalid URL format',
        );

      case InputValidationType.numeric:
        return ValidationResult(
          isValid: validateNumeric(input),
          message: validateNumeric(input) ? 'Valid number' : 'Must be a number',
        );

      case InputValidationType.text:
        final hasXss = containsXss(input);
        final hasSql = containsSqlInjection(input);

        if (hasXss) {
          return ValidationResult(
            isValid: false,
            message: 'Input contains potentially dangerous code',
          );
        }

        if (hasSql) {
          return ValidationResult(
            isValid: false,
            message: 'Input contains invalid characters',
          );
        }

        return ValidationResult(isValid: true, message: 'Valid input');
    }
  }

  // Helper methods

  /// Encode HTML entities
  static String _encodeHtmlEntities(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#x27;')
        .replaceAll('/', '&#x2F;');
  }

  /// Sanitize HTML tags (keep only allowed tags)
  static String _sanitizeHtmlTags(String input, List<String> allowedTags) {
    String result = input;

    // Find all HTML tags
    final tagMatches = _htmlTagRegex.allMatches(input);

    for (final match in tagMatches) {
      final tag = match.group(0) ?? '';
      final tagName = _extractTagName(tag);

      if (!allowedTags.contains(tagName)) {
        result = result.replaceAll(tag, '');
      } else {
        // Remove attributes from allowed tags
        final cleanTag = _removeTagAttributes(tag);
        result = result.replaceAll(tag, cleanTag);
      }
    }

    return result;
  }

  /// Extract tag name from HTML tag
  static String _extractTagName(String tag) {
    final match = RegExp(r'</?(\w+)').firstMatch(tag);
    return match?.group(1)?.toLowerCase() ?? '';
  }

  /// Remove attributes from HTML tag
  static String _removeTagAttributes(String tag) {
    final tagName = _extractTagName(tag);
    final isClosingTag = tag.startsWith('</');

    if (isClosingTag) {
      return '</$tagName>';
    } else {
      final isSelfClosing = tag.endsWith('/>');
      return isSelfClosing ? '<$tagName />' : '<$tagName>';
    }
  }
}

/// Password strength levels
enum PasswordStrength {
  weak,
  medium,
  strong,
}

/// Input validation types
enum InputValidationType {
  email,
  username,
  password,
  url,
  numeric,
  text,
}

/// Validation result
class ValidationResult {
  final bool isValid;
  final String message;

  ValidationResult({
    required this.isValid,
    required this.message,
  });

  @override
  String toString() => 'ValidationResult(isValid: $isValid, message: $message)';
}

/// Extension for password strength calculation
extension InputValidatorPasswordStrength on InputValidator {
  /// Calculate password strength level
  static PasswordStrength getPasswordStrength(String password) {
    if (password.isEmpty) return PasswordStrength.weak;

    int score = 0;

    // Length scoring
    if (password.length >= 8) score++;
    if (password.length >= 12) score++;
    if (password.length >= 16) score++;

    // Character variety scoring
    if (RegExp(r'[A-Z]').hasMatch(password)) score++;
    if (RegExp(r'[a-z]').hasMatch(password)) score++;
    if (RegExp(r'[0-9]').hasMatch(password)) score++;
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password)) score++;

    // Additional complexity bonuses
    if (RegExp(r'[A-Z].*[A-Z]').hasMatch(password)) {
      score++; // Multiple uppercase
    }
    if (RegExp(r'[0-9].*[0-9]').hasMatch(password)) {
      score++; // Multiple numbers
    }
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>].*[!@#$%^&*(),.?":{}|<>]')
        .hasMatch(password)) {
      score++; // Multiple special chars
    }

    // Penalty for common patterns
    final commonPasswords = ['password', '123456', 'qwerty', 'abc123'];
    if (commonPasswords
        .any((common) => password.toLowerCase().contains(common))) {
      score -= 3;
    }

    // Penalty for sequential characters
    if (_hasSequentialChars(password)) score -= 2;

    // Determine strength based on score
    if (score <= 3) return PasswordStrength.weak;
    if (score <= 6) return PasswordStrength.medium;
    return PasswordStrength.strong;
  }

  /// Check for sequential characters
  static bool _hasSequentialChars(String password) {
    final sequences = [
      '123',
      '234',
      '345',
      '456',
      '567',
      '678',
      '789',
      'abc',
      'bcd',
      'cde',
      'def',
      'efg',
      'fgh'
    ];
    final lower = password.toLowerCase();
    return sequences.any((seq) =>
        lower.contains(seq) || lower.contains(seq.split('').reversed.join()));
  }
}
