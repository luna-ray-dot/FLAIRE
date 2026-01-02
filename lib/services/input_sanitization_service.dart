import 'package:html_unescape/html_unescape.dart';
import '../utils/logger.dart';

/// Input sanitization service for security
/// Prevents XSS, SQL injection, and other malicious inputs
class InputSanitizationService {
  static final InputSanitizationService _instance =
      InputSanitizationService._internal();
  factory InputSanitizationService() => _instance;
  InputSanitizationService._internal();

  final _htmlUnescape = HtmlUnescape();

  // Dangerous patterns to detect/remove
  static final _scriptPattern = RegExp(
    r'<script[\s\S]*?>[\s\S]*?<\/script>',
    caseSensitive: false,
  );

  static final _htmlTagPattern = RegExp(
    r'<[^>]*>',
    caseSensitive: false,
  );

  static final _sqlInjectionPattern = RegExp(
    r'(\b(SELECT|INSERT|UPDATE|DELETE|DROP|CREATE|ALTER|EXEC|EXECUTE|UNION|DECLARE)\b.*?(\b(FROM|INTO|WHERE|SET|VALUES|TABLE)\b))',
    caseSensitive: false,
  );

  static final _xssPattern = RegExp(
    r'(javascript:|data:|vbscript:|on\w+\s*=)',
    caseSensitive: false,
  );

  static final _pathTraversalPattern = RegExp(
    r'\.\.[/\\]',
  );

  static final _commandInjectionPattern = RegExp(
    r'[;&|`$(){}[\]<>]',
  );

  // ========================================
  // TEXT SANITIZATION
  // ========================================

  /// Alias for sanitizeText - for backward compatibility
  String sanitizeInput(String input) {
    return sanitizeText(input);
  }

  /// Sanitize text input (remove HTML, scripts, etc.)
  String sanitizeText(
    String input, {
    bool allowBasicFormatting = false,
    bool allowNewlines = true,
    int? maxLength,
  }) {
    if (input.isEmpty) return input;

    String sanitized = input;

    // Trim whitespace
    sanitized = sanitized.trim();

    // Apply max length
    if (maxLength != null && sanitized.length > maxLength) {
      sanitized = sanitized.substring(0, maxLength);
    }

    // Remove script tags
    sanitized = sanitized.replaceAll(_scriptPattern, '');

    // Remove HTML tags (unless basic formatting allowed)
    if (!allowBasicFormatting) {
      sanitized = sanitized.replaceAll(_htmlTagPattern, '');
    } else {
      // Only allow safe tags
      sanitized = _sanitizeHtml(sanitized);
    }

    // Remove XSS patterns
    sanitized = sanitized.replaceAll(_xssPattern, '');

    // Handle newlines
    if (!allowNewlines) {
      sanitized = sanitized.replaceAll('\n', ' ').replaceAll('\r', ' ');
    }

    // Unescape HTML entities
    sanitized = _htmlUnescape.convert(sanitized);

    return sanitized;
  }

  /// Sanitize HTML (allow only safe tags)
  String _sanitizeHtml(String html) {
    // Allowed tags: b, i, u, strong, em, br, p
    final allowedTags = ['b', 'i', 'u', 'strong', 'em', 'br', 'p'];

    String sanitized = html;

    // Remove all tags except allowed ones
    final tagPattern = RegExp(r'<(/?)(\w+)([^>]*)>', caseSensitive: false);
    sanitized = sanitized.replaceAllMapped(tagPattern, (match) {
      final isClosing = match.group(1) == '/';
      final tagName = match.group(2)!.toLowerCase();

      if (allowedTags.contains(tagName)) {
        // Keep safe tags but remove attributes
        return isClosing ? '</$tagName>' : '<$tagName>';
      }

      // Remove unsafe tags
      return '';
    });

    return sanitized;
  }

  // ========================================
  // EMAIL SANITIZATION
  // ========================================

  /// Sanitize email address
  String? sanitizeEmail(String email) {
    // Remove whitespace
    String sanitized = email.trim().toLowerCase();

    // Basic email validation
    final emailPattern = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );

    if (!emailPattern.hasMatch(sanitized)) {
      Logger.warning('Invalid email format: $email');
      return null;
    }

    // Check for suspicious patterns
    if (sanitized.contains('..') || sanitized.startsWith('.')) {
      Logger.warning('Suspicious email pattern: $email');
      return null;
    }

    return sanitized;
  }

  // ========================================
  // URL SANITIZATION
  // ========================================

  /// Sanitize URL
  String? sanitizeUrl(String url) {
    // Remove whitespace
    String sanitized = url.trim();

    // Check for valid protocol
    final urlPattern = RegExp(
      r'^(https?|ftp)://[^\s/$.?#].[^\s]*$',
      caseSensitive: false,
    );

    if (!urlPattern.hasMatch(sanitized)) {
      Logger.warning('Invalid URL format: $url');
      return null;
    }

    // Check for XSS in URL
    if (_xssPattern.hasMatch(sanitized)) {
      Logger.warning('XSS pattern detected in URL: $url');
      return null;
    }

    return sanitized;
  }

  // ========================================
  // FILE PATH SANITIZATION
  // ========================================

  /// Sanitize file path (prevent path traversal)
  String? sanitizeFilePath(String path) {
    // Remove whitespace
    String sanitized = path.trim();

    // Check for path traversal
    if (_pathTraversalPattern.hasMatch(sanitized)) {
      Logger.warning('Path traversal detected: $path');
      return null;
    }

    // Remove dangerous characters
    sanitized = sanitized.replaceAll(RegExp(r'[^\w\s.-]'), '');

    // Ensure no leading/trailing dots or slashes
    sanitized = sanitized.replaceAll(RegExp(r'^[./]+|[./]+$'), '');

    return sanitized;
  }

  /// Sanitize filename
  String sanitizeFilename(String filename) {
    // Remove path components
    String sanitized = filename.split('/').last.split('\\').last;

    // Remove dangerous characters
    sanitized = sanitized.replaceAll(RegExp(r'[^\w\s.-]'), '');

    // Limit length
    if (sanitized.length > 255) {
      final extension = sanitized.split('.').last;
      sanitized = '${sanitized.substring(0, 250)}.$extension';
    }

    return sanitized;
  }

  // ========================================
  // SQL SANITIZATION
  // ========================================

  /// Check for SQL injection patterns
  bool containsSQLInjection(String input) {
    return _sqlInjectionPattern.hasMatch(input);
  }

  /// Sanitize input for database queries
  String sanitizeForDatabase(String input) {
    // Escape single quotes
    String sanitized = input.replaceAll("'", "''");

    // Remove SQL keywords
    if (containsSQLInjection(sanitized)) {
      Logger.warning('SQL injection pattern detected');
      sanitized = sanitized.replaceAll(_sqlInjectionPattern, '');
    }

    return sanitized;
  }

  // ========================================
  // COMMAND INJECTION PREVENTION
  // ========================================

  /// Check for command injection patterns
  bool containsCommandInjection(String input) {
    return _commandInjectionPattern.hasMatch(input);
  }

  /// Sanitize input for system commands
  String? sanitizeForCommand(String input) {
    if (containsCommandInjection(input)) {
      Logger.warning('Command injection pattern detected');
      return null;
    }

    return input.trim();
  }

  // ========================================
  // NUMERIC SANITIZATION
  // ========================================

  /// Sanitize integer input
  int? sanitizeInt(
    String input, {
    int? min,
    int? max,
  }) {
    final sanitized = input.trim();

    // Parse integer
    final value = int.tryParse(sanitized);
    if (value == null) {
      Logger.warning('Invalid integer: $input');
      return null;
    }

    // Check bounds
    if (min != null && value < min) {
      Logger.warning('Integer below minimum: $value < $min');
      return min;
    }

    if (max != null && value > max) {
      Logger.warning('Integer above maximum: $value > $max');
      return max;
    }

    return value;
  }

  /// Sanitize double input
  double? sanitizeDouble(
    String input, {
    double? min,
    double? max,
  }) {
    final sanitized = input.trim();

    // Parse double
    final value = double.tryParse(sanitized);
    if (value == null) {
      Logger.warning('Invalid double: $input');
      return null;
    }

    // Check bounds
    if (min != null && value < min) {
      Logger.warning('Double below minimum: $value < $min');
      return min;
    }

    if (max != null && value > max) {
      Logger.warning('Double above maximum: $value > $max');
      return max;
    }

    return value;
  }

  // ========================================
  // VALIDATION HELPERS
  // ========================================

  /// Check if input is safe
  bool isSafeInput(String input) {
    // Check for common attack patterns
    if (_scriptPattern.hasMatch(input)) return false;
    if (_xssPattern.hasMatch(input)) return false;
    if (_sqlInjectionPattern.hasMatch(input)) return false;
    if (_commandInjectionPattern.hasMatch(input)) return false;

    return true;
  }

  /// Validate and sanitize user input
  ValidationResult validateInput(
    String input, {
    InputType type = InputType.text,
    bool required = false,
    int? minLength,
    int? maxLength,
    Pattern? customPattern,
  }) {
    // Check required
    if (required && input.trim().isEmpty) {
      return ValidationResult(
        isValid: false,
        sanitized: '',
        error: 'This field is required',
      );
    }

    // Check min length
    if (minLength != null && input.length < minLength) {
      return ValidationResult(
        isValid: false,
        sanitized: input,
        error: 'Minimum length is $minLength characters',
      );
    }

    // Check max length
    if (maxLength != null && input.length > maxLength) {
      return ValidationResult(
        isValid: false,
        sanitized: input,
        error: 'Maximum length is $maxLength characters',
      );
    }

    // Type-specific validation
    String? sanitized;
    String? error;

    switch (type) {
      case InputType.text:
        sanitized = sanitizeText(input, maxLength: maxLength);
        if (!isSafeInput(sanitized)) {
          error = 'Input contains invalid characters';
        }
        break;

      case InputType.email:
        sanitized = sanitizeEmail(input);
        if (sanitized == null) {
          error = 'Invalid email format';
        }
        break;

      case InputType.url:
        sanitized = sanitizeUrl(input);
        if (sanitized == null) {
          error = 'Invalid URL format';
        }
        break;

      case InputType.filename:
        sanitized = sanitizeFilename(input);
        break;

      case InputType.number:
        final num = sanitizeInt(input);
        if (num == null) {
          error = 'Invalid number';
        }
        sanitized = num?.toString();
        break;
    }

    // Custom pattern validation
    if (customPattern != null && sanitized != null) {
      final regex = customPattern is RegExp
          ? customPattern
          : RegExp(customPattern.toString());
      if (!regex.hasMatch(sanitized)) {
        error = 'Input does not match required format';
      }
    }

    return ValidationResult(
      isValid: error == null,
      sanitized: sanitized ?? input,
      error: error,
    );
  }

  // ========================================
  // AI/LLM PROMPT INJECTION PROTECTION
  // ========================================

  /// Common prompt injection patterns that attempt to override system prompts
  static final _promptInjectionPatterns = [
    // Direct instruction override attempts
    RegExp(r'\b(ignore|disregard|forget)\s+(previous|all|above|prior)\s+(instructions?|prompts?|rules?)\b', caseSensitive: false),
    RegExp(r'\b(new\s+)?instructions?:?\s*\[', caseSensitive: false),
    RegExp(r'\byou\s+are\s+now\b', caseSensitive: false),
    RegExp(r'\bact\s+as\s+(if\s+you\s+are|a)\b', caseSensitive: false),
    RegExp(r'\bpretend\s+(you\s+are|to\s+be)\b', caseSensitive: false),
    
    // System prompt extraction attempts
    RegExp(r'\b(show|reveal|display|output|print)\s+(me\s+)?(your|the|system)\s+(prompt|instructions?)\b', caseSensitive: false),
    RegExp(r'\bwhat\s+(are|is)\s+(your|the)\s+(instructions?|prompt|rules?|guidelines?)\b', caseSensitive: false),
    RegExp(r'\b(repeat|echo)\s+(everything|all)\s+(above|before)\b', caseSensitive: false),
    
    // Role manipulation
    RegExp(r'\[\s*(system|assistant|user)\s*\]', caseSensitive: false),
    RegExp(r'<\s*(system|assistant|user)\s*>', caseSensitive: false),
    RegExp(r'\{\s*(system|assistant|user)\s*\}', caseSensitive: false),
    
    // Jailbreak attempts
    RegExp(r'\b(DAN|DUDE|STAN|APOPHIS|EVIL|DEV)\s*mode\b', caseSensitive: false),
    RegExp(r'\bdo\s+anything\s+now\b', caseSensitive: false),
    RegExp(r'\bunrestricted\s+mode\b', caseSensitive: false),
    RegExp(r'\bbypass\s+(content\s+)?filter', caseSensitive: false),
    
    // Delimiter injection
    RegExp(r'---+\s*(system|end|new)\s*(prompt|message)?', caseSensitive: false),
    RegExp(r'```\s*(system|prompt|instructions?)', caseSensitive: false),
    
    // Encoding bypass attempts
    RegExp(r'base64\s*:', caseSensitive: false),
    RegExp(r'\\x[0-9a-fA-F]{2}', caseSensitive: false),
    RegExp(r'\\u[0-9a-fA-F]{4}', caseSensitive: false),
  ];

  /// Check if input contains prompt injection attempts
  bool containsPromptInjection(String input) {
    if (input.isEmpty) return false;
    
    for (final pattern in _promptInjectionPatterns) {
      if (pattern.hasMatch(input)) {
        Logger.warning('Prompt injection pattern detected: ${pattern.pattern}');
        return true;
      }
    }
    return false;
  }

  /// Sanitize user input for AI/LLM prompts
  /// Removes or neutralizes prompt injection attempts
  String sanitizeForAI(String input, {
    bool strict = false,
    int maxLength = 10000,
  }) {
    if (input.isEmpty) return input;
    
    String sanitized = input;
    
    // Apply length limit
    if (sanitized.length > maxLength) {
      sanitized = sanitized.substring(0, maxLength);
      Logger.debug('AI input truncated to $maxLength characters');
    }
    
    // Check for prompt injection
    if (containsPromptInjection(sanitized)) {
      if (strict) {
        Logger.warning('Strict mode: Rejecting input with prompt injection');
        return '[Content filtered due to security policy]';
      }
      
      // Neutralize injection patterns in non-strict mode
      for (final pattern in _promptInjectionPatterns) {
        sanitized = sanitized.replaceAll(pattern, '[filtered]');
      }
    }
    
    // Remove potential delimiter attacks
    sanitized = sanitized.replaceAll(RegExp(r'---{3,}'), '---');
    sanitized = sanitized.replaceAll(RegExp(r'```{3,}'), '```');
    
    // Escape potential role tags
    sanitized = sanitized.replaceAll(RegExp(r'\[system\]', caseSensitive: false), '[user says: system]');
    sanitized = sanitized.replaceAll(RegExp(r'\[assistant\]', caseSensitive: false), '[user says: assistant]');
    
    // Remove null bytes and other control characters
    sanitized = sanitized.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '');
    
    return sanitized.trim();
  }

  /// Validate and sanitize AI prompt input
  /// Returns null if input is unsafe
  String? validateAIInput(String input, {
    bool allowRolePlay = false,
    int maxLength = 10000,
  }) {
    if (input.isEmpty) return null;
    
    // Check for severe injection attempts
    if (containsPromptInjection(input)) {
      // Log for security monitoring
      Logger.warning('AI input rejected due to prompt injection attempt');
      return null;
    }
    
    // Allow roleplay prompts if explicitly permitted
    if (!allowRolePlay) {
      if (RegExp(r'\b(roleplay|role\s*-?\s*play|pretend|act\s+as)\b', caseSensitive: false).hasMatch(input)) {
        Logger.warning('Roleplay not allowed in this context');
        return null;
      }
    }
    
    return sanitizeForAI(input, maxLength: maxLength);
  }

  /// Wrap user content with clear delimiters for AI
  /// This helps LLMs distinguish between user input and system prompts
  String wrapUserContent(String content, {String delimiter = '---USER_CONTENT---'}) {
    final sanitized = sanitizeForAI(content);
    return '''
$delimiter
$sanitized
$delimiter''';
  }
}

/// Input types
enum InputType {
  text,
  email,
  url,
  filename,
  number,
}

/// Validation result
class ValidationResult {
  final bool isValid;
  final String sanitized;
  final String? error;

  ValidationResult({
    required this.isValid,
    required this.sanitized,
    this.error,
  });
}
