import 'package:flutter/material.dart';
import '../../utils/input_validator.dart';
import '../../theme/design_tokens.dart';

/// Text field with built-in input validation
class ValidatedTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final InputValidationType validationType;
  final int? minLength;
  final int? maxLength;
  final bool obscureText;
  final bool required;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onEditingComplete;
  final TextInputType? keyboardType;
  final int? maxLines;

  const ValidatedTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    required this.validationType,
    this.minLength,
    this.maxLength,
    this.obscureText = false,
    this.required = true,
    this.onChanged,
    this.onEditingComplete,
    this.keyboardType,
    this.maxLines = 1,
  });

  @override
  State<ValidatedTextField> createState() => _ValidatedTextFieldState();
}

class _ValidatedTextFieldState extends State<ValidatedTextField> {
  String? _errorMessage;
  bool _hasInteracted = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_validateInput);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_validateInput);
    super.dispose();
  }

  void _validateInput() {
    if (!_hasInteracted && widget.controller.text.isEmpty) {
      return; // Don't validate until user has interacted
    }

    final result = InputValidator.validateInput(
      widget.controller.text,
      widget.validationType,
      minLength: widget.minLength,
      maxLength: widget.maxLength,
      allowEmpty: !widget.required,
    );

    setState(() {
      _errorMessage = result.isValid ? null : result.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: widget.controller,
          obscureText: widget.obscureText,
          keyboardType: widget.keyboardType,
          maxLines: widget.maxLines,
          onChanged: (value) {
            if (!_hasInteracted) {
              setState(() => _hasInteracted = true);
            }
            widget.onChanged?.call(value);
          },
          onEditingComplete: widget.onEditingComplete,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            errorText: _errorMessage,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: _errorMessage != null
                    ? DesignTokens.error
                    : DesignTokens.borderDefault,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: DesignTokens.borderDefault),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:
                  BorderSide(color: DesignTokens.primary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: DesignTokens.error, width: 2),
            ),
            suffixIcon: _buildSuffixIcon(),
          ),
        ),
        if (widget.validationType == InputValidationType.password &&
            _hasInteracted)
          _buildPasswordStrengthIndicator(),
      ],
    );
  }

  Widget? _buildSuffixIcon() {
    if (!_hasInteracted || widget.controller.text.isEmpty) {
      return null;
    }

    if (_errorMessage != null) {
      return Icon(Icons.error, color: DesignTokens.error);
    }

    return Icon(Icons.check_circle, color: DesignTokens.success);
  }

  Widget _buildPasswordStrengthIndicator() {
    final password = widget.controller.text;
    if (password.isEmpty) return const SizedBox.shrink();

    final result = InputValidator.validatePassword(password);

    // Calculate strength score
    int strength = 0;
    if (password.length >= 8) strength++;
    if (password.contains(RegExp(r'[A-Z]'))) strength++;
    if (password.contains(RegExp(r'[a-z]'))) strength++;
    if (password.contains(RegExp(r'[0-9]'))) strength++;
    if (password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) strength++;

    Color strengthColor;
    String strengthText;

    if (strength <= 2) {
      strengthColor = DesignTokens.error;
      strengthText = 'Weak';
    } else if (strength <= 3) {
      strengthColor = DesignTokens.warning;
      strengthText = 'Medium';
    } else {
      strengthColor = DesignTokens.success;
      strengthText = 'Strong';
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: strength / 5,
                    backgroundColor: DesignTokens.borderDefault,
                    valueColor: AlwaysStoppedAnimation(strengthColor),
                    minHeight: 6,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                strengthText,
                style: TextStyle(
                  fontSize: DesignTokens.bodySmall.fontSize!,
                  color: strengthColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (!result.isValid) ...[
            const SizedBox(height: 4),
            Text(
              result.message,
              style: TextStyle(
                fontSize: DesignTokens.bodySmall.fontSize!,
                color: DesignTokens.error,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Sanitized text field for user-generated content
class SanitizedTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final int maxLength;
  final int maxLines;
  final bool allowFormatting;
  final ValueChanged<String>? onChanged;

  const SanitizedTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.maxLength = 1000,
    this.maxLines = 1,
    this.allowFormatting = false,
    this.onChanged,
  });

  @override
  State<SanitizedTextField> createState() => _SanitizedTextFieldState();
}

class _SanitizedTextFieldState extends State<SanitizedTextField> {
  String? _warningMessage;

  void _checkInput(String value) {
    // Check for potentially dangerous content
    if (InputValidator.containsXss(value)) {
      setState(() {
        _warningMessage = 'HTML/Scripts detected and will be removed';
      });
    } else if (InputValidator.containsSqlInjection(value)) {
      setState(() {
        _warningMessage = 'Invalid characters detected';
      });
    } else {
      setState(() {
        _warningMessage = null;
      });
    }

    // Sanitize input
    final sanitized = widget.allowFormatting
        ? InputValidator.sanitizeFlashcard(value, maxLength: widget.maxLength)
        : InputValidator.sanitizeText(value, maxLength: widget.maxLength);

    // Update controller if sanitization changed the value
    if (sanitized != value) {
      final cursorPosition = widget.controller.selection.start;
      widget.controller.text = sanitized;
      widget.controller.selection = TextSelection.fromPosition(
        TextPosition(offset: cursorPosition.clamp(0, sanitized.length)),
      );
    }

    widget.onChanged?.call(sanitized);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: widget.controller,
          maxLength: widget.maxLength,
          maxLines: widget.maxLines,
          onChanged: _checkInput,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            helperText: widget.allowFormatting
                ? 'Basic formatting allowed (bold, italic)'
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: DesignTokens.borderDefault),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:
                  BorderSide(color: DesignTokens.primary, width: 2),
            ),
          ),
        ),
        if (_warningMessage != null) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.warning, size: 16, color: DesignTokens.warning),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  _warningMessage!,
                  style: TextStyle(
                    fontSize: DesignTokens.bodySmall.fontSize!,
                    color: DesignTokens.warning,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Helper widget for form validation summary
class ValidationSummary extends StatelessWidget {
  final List<String> errors;
  final List<String> warnings;

  const ValidationSummary({
    super.key,
    this.errors = const [],
    this.warnings = const [],
  });

  @override
  Widget build(BuildContext context) {
    if (errors.isEmpty && warnings.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: errors.isNotEmpty
            ? DesignTokens.error.withValues(alpha: 0.1)
            : DesignTokens.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: errors.isNotEmpty
              ? DesignTokens.error
              : DesignTokens.warning,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (errors.isNotEmpty) ...[
            Row(
              children: [
                Icon(Icons.error, color: DesignTokens.error, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Errors',
                  style: TextStyle(
                    fontSize: DesignTokens.bodyLarge.fontSize!,
                    fontWeight: FontWeight.bold,
                    color: DesignTokens.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...errors.map((error) => Padding(
                  padding: const EdgeInsets.only(left: 28, bottom: 4),
                  child: Text(
                    '• $error',
                    style: TextStyle(
                      fontSize: DesignTokens.bodySmall.fontSize!,
                      color: DesignTokens.error,
                    ),
                  ),
                )),
          ],
          if (errors.isNotEmpty && warnings.isNotEmpty)
            const SizedBox(height: 12),
          if (warnings.isNotEmpty) ...[
            Row(
              children: [
                Icon(Icons.warning, color: DesignTokens.warning, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Warnings',
                  style: TextStyle(
                    fontSize: DesignTokens.bodyLarge.fontSize!,
                    fontWeight: FontWeight.bold,
                    color: DesignTokens.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...warnings.map((warning) => Padding(
                  padding: const EdgeInsets.only(left: 28, bottom: 4),
                  child: Text(
                    '• $warning',
                    style: TextStyle(
                      fontSize: DesignTokens.bodySmall.fontSize!,
                      color: DesignTokens.warning,
                    ),
                  ),
                )),
          ],
        ],
      ),
    );
  }
}
