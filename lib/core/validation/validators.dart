/// Centralized validation utilities for the Flaire app
class Validators {
  Validators._();

  // Pre-compiled RegExp patterns (avoid deprecated inline RegExp warnings)
  static final _emailPattern = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
  static final _passwordPattern = RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)');
  static final _displayNamePattern = RegExp(r'^[a-zA-Z0-9\s\-_]+$');
  static final _nonDigitPattern = RegExp(r'\D');
  static final _invalidFileCharsPattern = RegExp(r'[<>:"/\\|?*]');
  static final _scriptTagPattern = RegExp(r'<script[^>]*>.*?</script>', caseSensitive: false);
  static final _htmlTagPattern = RegExp(r'<[^>]*>');
  static final _javascriptPattern = RegExp(r'javascript:', caseSensitive: false);
  static final _eventHandlerPattern = RegExp(r'on\w+\s*=', caseSensitive: false);

  /// Email validation
  static String? email(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    
    // Simple email validation regex
    if (!_emailPattern.hasMatch(value)) {
      return 'Please enter a valid email address';
    }
    
    return null;
  }

  /// Password validation
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    
    if (value.length < 8) {
      return 'Password must be at least 8 characters long';
    }
    
    if (!_passwordPattern.hasMatch(value)) {
      return 'Password must contain at least one uppercase letter, one lowercase letter, and one number';
    }
    
    return null;
  }

  /// Confirm password validation
  static String? confirmPassword(String? value, String? password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    
    if (value != password) {
      return 'Passwords do not match';
    }
    
    return null;
  }

  /// Display name validation
  static String? displayName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Display name is required';
    }
    
    if (value.length < 2) {
      return 'Display name must be at least 2 characters long';
    }
    
    if (value.length > 50) {
      return 'Display name must be less than 50 characters';
    }
    
    if (!_displayNamePattern.hasMatch(value)) {
      return 'Display name can only contain letters, numbers, spaces, hyphens, and underscores';
    }
    
    return null;
  }

  /// Required field validation
  static String? required(String? value, [String? fieldName]) {
    if (value == null || value.trim().isEmpty) {
      return '${fieldName ?? 'This field'} is required';
    }
    return null;
  }

  /// Minimum length validation
  static String? minLength(String? value, int minLength, [String? fieldName]) {
    if (value == null || value.length < minLength) {
      return '${fieldName ?? 'This field'} must be at least $minLength characters long';
    }
    return null;
  }

  /// Maximum length validation
  static String? maxLength(String? value, int maxLength, [String? fieldName]) {
    if (value != null && value.length > maxLength) {
      return '${fieldName ?? 'This field'} must be less than $maxLength characters';
    }
    return null;
  }

  /// Numeric validation
  static String? numeric(String? value, [String? fieldName]) {
    if (value == null || value.isEmpty) {
      return '${fieldName ?? 'This field'} is required';
    }
    
    if (double.tryParse(value) == null) {
      return '${fieldName ?? 'This field'} must be a valid number';
    }
    
    return null;
  }

  /// Positive number validation
  static String? positiveNumber(String? value, [String? fieldName]) {
    final numericError = numeric(value, fieldName);
    if (numericError != null) return numericError;
    
    final num = double.parse(value!);
    if (num <= 0) {
      return '${fieldName ?? 'This field'} must be greater than 0';
    }
    
    return null;
  }

  /// Integer validation
  static String? integer(String? value, [String? fieldName]) {
    if (value == null || value.isEmpty) {
      return '${fieldName ?? 'This field'} is required';
    }
    
    if (int.tryParse(value) == null) {
      return '${fieldName ?? 'This field'} must be a valid integer';
    }
    
    return null;
  }

  /// URL validation
  static String? url(String? value, [String? fieldName]) {
    if (value == null || value.isEmpty) {
      return '${fieldName ?? 'This field'} is required';
    }
    
    final uri = Uri.tryParse(value);
    if (uri == null || (!uri.hasScheme || (!uri.scheme.startsWith('http')))) {
      return '${fieldName ?? 'This field'} must be a valid URL';
    }
    
    return null;
  }

  /// Phone number validation (basic)
  static String? phoneNumber(String? value) {
    if (value == null || value.isEmpty) {
      return 'Phone number is required';
    }
    
    // Remove all non-digit characters
    final digitsOnly = value.replaceAll(_nonDigitPattern, '');
    
    if (digitsOnly.length < 10 || digitsOnly.length > 15) {
      return 'Please enter a valid phone number';
    }
    
    return null;
  }

  /// File name validation
  static String? fileName(String? value) {
    if (value == null || value.isEmpty) {
      return 'File name is required';
    }
    
    // Check for invalid characters
    if (_invalidFileCharsPattern.hasMatch(value)) {
      return 'File name contains invalid characters';
    }
    
    // Check for reserved names (Windows)
    final reservedNames = [
      'CON', 'PRN', 'AUX', 'NUL',
      'COM1', 'COM2', 'COM3', 'COM4', 'COM5', 'COM6', 'COM7', 'COM8', 'COM9',
      'LPT1', 'LPT2', 'LPT3', 'LPT4', 'LPT5', 'LPT6', 'LPT7', 'LPT8', 'LPT9'
    ];
    
    final nameWithoutExtension = value.split('.').first.toUpperCase();
    if (reservedNames.contains(nameWithoutExtension)) {
      return 'File name is reserved and cannot be used';
    }
    
    return null;
  }

  /// File size validation (in bytes)
  static String? fileSize(int? sizeInBytes, int maxSizeInMB) {
    if (sizeInBytes == null) {
      return 'File size is required';
    }
    
    final maxSizeInBytes = maxSizeInMB * 1024 * 1024;
    if (sizeInBytes > maxSizeInBytes) {
      return 'File size must be less than ${maxSizeInMB}MB';
    }
    
    return null;
  }

  /// File type validation
  static String? fileType(String? fileName, List<String> allowedExtensions) {
    if (fileName == null || fileName.isEmpty) {
      return 'File name is required';
    }
    
    final extension = fileName.split('.').last.toLowerCase();
    if (!allowedExtensions.contains(extension)) {
      return 'File type not allowed. Allowed types: ${allowedExtensions.join(', ')}';
    }
    
    return null;
  }

  /// Date validation
  static String? date(DateTime? value, [String? fieldName]) {
    if (value == null) {
      return '${fieldName ?? 'Date'} is required';
    }
    
    final now = DateTime.now();
    if (value.isAfter(now)) {
      return '${fieldName ?? 'Date'} cannot be in the future';
    }
    
    return null;
  }

  /// Future date validation
  static String? futureDate(DateTime? value, [String? fieldName]) {
    if (value == null) {
      return '${fieldName ?? 'Date'} is required';
    }
    
    final now = DateTime.now();
    if (value.isBefore(now)) {
      return '${fieldName ?? 'Date'} must be in the future';
    }
    
    return null;
  }

  /// Age validation (minimum age)
  static String? age(DateTime? birthDate, int minimumAge) {
    if (birthDate == null) {
      return 'Birth date is required';
    }
    
    final now = DateTime.now();
    final age = now.year - birthDate.year;
    
    if (age < minimumAge) {
      return 'You must be at least $minimumAge years old';
    }
    
    return null;
  }

  /// Custom validation with a function
  static String? custom<T>(
    T? value,
    String? Function(T) validator,
    [String? fieldName]
  ) {
    if (value == null) {
      return '${fieldName ?? 'This field'} is required';
    }
    
    return validator(value);
  }

  /// Combine multiple validators
  static String? combine(List<String? Function()> validators) {
    for (final validator in validators) {
      final result = validator();
      if (result != null) {
        return result;
      }
    }
    return null;
  }

  /// Validate a list of items
  static String? list<T>(
    List<T>? value,
    String? Function(T) itemValidator,
    [String? fieldName]
  ) {
    if (value == null || value.isEmpty) {
      return '${fieldName ?? 'List'} is required';
    }
    
    for (int i = 0; i < value.length; i++) {
      final itemError = itemValidator(value[i]);
      if (itemError != null) {
        return '${fieldName ?? 'List'} item ${i + 1}: $itemError';
      }
    }
    
    return null;
  }

  /// Sanitize input by removing potentially dangerous characters
  static String sanitize(String input) {
    return input
        .replaceAll(_scriptTagPattern, '')
        .replaceAll(_htmlTagPattern, '')
        .replaceAll(_javascriptPattern, '')
        .replaceAll(_eventHandlerPattern, '')
        .trim();
  }

  /// Validate and sanitize input
  static String? validateAndSanitize(
    String? value,
    String? Function(String) validator,
  ) {
    if (value == null) return null;
    
    final sanitized = sanitize(value);
    return validator(sanitized);
  }
}
