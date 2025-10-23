import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/design_tokens.dart';

/// FLAIRE Input Component System
/// Beautiful text inputs with validation, animations, and accessibility
class FlaireInput extends StatefulWidget {
  const FlaireInput({
    super.key,
    this.controller,
    this.label,
    this.placeholder,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.onChanged,
    this.onSubmitted,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.obscureText = false,
    this.enabled = true,
    this.maxLines = 1,
    this.maxLength,
    this.autofocus = false,
    this.inputFormatters,
    this.size = FlaireInputSize.medium,
  });

  final TextEditingController? controller;
  final String? label;
  final String? placeholder;
  final String? helperText;
  final String? errorText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscureText;
  final bool enabled;
  final int maxLines;
  final int? maxLength;
  final bool autofocus;
  final List<TextInputFormatter>? inputFormatters;
  final FlaireInputSize size;

  @override
  State<FlaireInput> createState() => _FlaireInputState();
}

class _FlaireInputState extends State<FlaireInput>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _labelAnimation;
  late FocusNode _focusNode;
  late TextEditingController _controller;

  bool _isFocused = false;
  bool _hasError = false;
  String? _currentError;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _controller = widget.controller ?? TextEditingController();
    _hasError = widget.errorText != null;
    _currentError = widget.errorText;

    _animationController = AnimationController(
      duration: DesignTokens.durationNormal,
      vsync: this,
    );
    _labelAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: DesignTokens.curveEaseOut,
      ),
    );

    _focusNode.addListener(_handleFocusChange);
    _controller.addListener(_handleTextChange);

    if (_controller.text.isNotEmpty) {
      _animationController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(FlaireInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.errorText != oldWidget.errorText) {
      setState(() {
        _hasError = widget.errorText != null;
        _currentError = widget.errorText;
      });
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _controller.removeListener(_handleTextChange);
    _focusNode.dispose();
    if (widget.controller == null) {
      _controller.dispose();
    }
    _animationController.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    setState(() {
      _isFocused = _focusNode.hasFocus;
    });

    if (_isFocused || _controller.text.isNotEmpty) {
      _animationController.forward();
    } else {
      _animationController.reverse();
    }

    // Validate on focus loss
    if (!_isFocused && widget.validator != null) {
      final error = widget.validator!(_controller.text);
      setState(() {
        _hasError = error != null;
        _currentError = error;
      });
    }
  }

  void _handleTextChange() {
    if (_controller.text.isNotEmpty && !_animationController.isCompleted) {
      _animationController.forward();
    } else if (_controller.text.isEmpty &&
        !_isFocused &&
        _animationController.isCompleted) {
      _animationController.reverse();
    }

    // Clear error on text change
    if (_hasError) {
      setState(() {
        _hasError = false;
        _currentError = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Floating label
        if (widget.label != null)
          AnimatedBuilder(
            animation: _labelAnimation,
            builder: (context, child) {
              final isFloating = _labelAnimation.value > 0.5;
              return Padding(
                padding: EdgeInsets.only(
                  left: isFloating ? 0 : _getPaddingHorizontal(),
                  bottom: isFloating ? DesignTokens.spaceSm : 0,
                ),
                child: Text(
                  widget.label!,
                  style: TextStyle(
                    fontSize:
                        isFloating ? DesignTokens.fontSizeSm : _getFontSize(),
                    fontWeight: isFloating
                        ? DesignTokens.fontWeightMedium
                        : DesignTokens.fontWeightRegular,
                    color: _getLabelColor(),
                  ),
                ),
              );
            },
          ),
        // Input field
        AnimatedContainer(
          duration: DesignTokens.durationNormal,
          decoration: _getDecoration(),
          child: Row(
            children: [
              if (widget.prefixIcon != null) ...[
                Padding(
                  padding: EdgeInsets.only(left: _getPaddingHorizontal()),
                  child: Icon(
                    widget.prefixIcon,
                    size: _getIconSize(),
                    color: _getIconColor(),
                  ),
                ),
                const SizedBox(width: DesignTokens.spaceSm),
              ],
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  keyboardType: widget.keyboardType,
                  textInputAction: widget.textInputAction,
                  obscureText: widget.obscureText,
                  enabled: widget.enabled,
                  maxLines: widget.maxLines,
                  maxLength: widget.maxLength,
                  autofocus: widget.autofocus,
                  inputFormatters: widget.inputFormatters,
                  style: TextStyle(
                    fontSize: _getFontSize(),
                    fontWeight: DesignTokens.fontWeightRegular,
                    color: widget.enabled
                        ? DesignTokens.neutral900
                        : DesignTokens.neutral400,
                  ),
                  decoration: InputDecoration(
                    hintText: widget.placeholder,
                    hintStyle: TextStyle(
                      fontSize: _getFontSize(),
                      color: DesignTokens.neutral400,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: widget.prefixIcon != null
                          ? 0
                          : _getPaddingHorizontal(),
                      vertical: _getPaddingVertical(),
                    ),
                    counterText: '',
                  ),
                ),
              ),
              if (widget.suffixIcon != null) ...[
                const SizedBox(width: DesignTokens.spaceSm),
                Padding(
                  padding: EdgeInsets.only(right: _getPaddingHorizontal()),
                  child: widget.suffixIcon,
                ),
              ],
              // Character count
              if (widget.maxLength != null) ...[
                const SizedBox(width: DesignTokens.spaceSm),
                Padding(
                  padding: EdgeInsets.only(right: _getPaddingHorizontal()),
                  child: Text(
                    '${_controller.text.length}/${widget.maxLength}',
                    style: TextStyle(
                      fontSize: DesignTokens.fontSizeXs,
                      color: _controller.text.length >= widget.maxLength!
                          ? DesignTokens.errorBase
                          : DesignTokens.neutral500,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        // Helper or error text
        if (widget.helperText != null || _currentError != null)
          Padding(
            padding: const EdgeInsets.only(
              top: DesignTokens.spaceSm,
              left: DesignTokens.spaceSm,
            ),
            child: Row(
              children: [
                if (_hasError)
                  Icon(
                    Icons.error_outline,
                    size: DesignTokens.iconXs,
                    color: DesignTokens.errorBase,
                  ),
                if (_hasError) const SizedBox(width: DesignTokens.spaceXs),
                Expanded(
                  child: Text(
                    _currentError ?? widget.helperText!,
                    style: TextStyle(
                      fontSize: DesignTokens.fontSizeXs,
                      color: _hasError
                          ? DesignTokens.errorBase
                          : DesignTokens.neutral600,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  double _getPaddingHorizontal() {
    switch (widget.size) {
      case FlaireInputSize.small:
        return DesignTokens.spaceMd;
      case FlaireInputSize.medium:
        return DesignTokens.spaceBase;
      case FlaireInputSize.large:
        return DesignTokens.spaceLg;
    }
  }

  double _getPaddingVertical() {
    switch (widget.size) {
      case FlaireInputSize.small:
        return DesignTokens.spaceSm;
      case FlaireInputSize.medium:
        return DesignTokens.spaceMd;
      case FlaireInputSize.large:
        return DesignTokens.spaceBase;
    }
  }

  double _getFontSize() {
    switch (widget.size) {
      case FlaireInputSize.small:
        return DesignTokens.fontSizeSm;
      case FlaireInputSize.medium:
        return DesignTokens.fontSizeBase;
      case FlaireInputSize.large:
        return DesignTokens.fontSizeLg;
    }
  }

  double _getIconSize() {
    switch (widget.size) {
      case FlaireInputSize.small:
        return DesignTokens.iconSm;
      case FlaireInputSize.medium:
        return DesignTokens.iconBase;
      case FlaireInputSize.large:
        return DesignTokens.iconMd;
    }
  }

  BoxDecoration _getDecoration() {
    Color borderColor;
    List<BoxShadow>? shadows;

    if (_hasError) {
      borderColor = DesignTokens.errorBase;
      shadows =
          DesignTokens.shadowColored(DesignTokens.errorBase, opacity: 0.2);
    } else if (_isFocused) {
      borderColor = DesignTokens.primaryBase;
      shadows =
          DesignTokens.shadowColored(DesignTokens.primaryBase, opacity: 0.15);
    } else {
      borderColor = DesignTokens.neutral200;
      shadows = null;
    }

    return BoxDecoration(
      color: widget.enabled ? Colors.white : DesignTokens.neutral50,
      border: Border.all(
        color: borderColor,
        width: _isFocused || _hasError ? 2 : 1,
      ),
      borderRadius: BorderRadius.circular(DesignTokens.radiusLg),
      boxShadow: shadows,
    );
  }

  Color _getLabelColor() {
    if (_hasError) return DesignTokens.errorBase;
    if (_isFocused) return DesignTokens.primaryBase;
    return DesignTokens.neutral600;
  }

  Color _getIconColor() {
    if (_hasError) return DesignTokens.errorBase;
    if (_isFocused) return DesignTokens.primaryBase;
    return DesignTokens.neutral500;
  }
}

enum FlaireInputSize {
  small,
  medium,
  large,
}

/// Password Input with Toggle Visibility
class FlairePasswordInput extends StatefulWidget {
  const FlairePasswordInput({
    super.key,
    this.controller,
    this.label,
    this.placeholder,
    this.helperText,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.validator,
    this.showStrengthIndicator = false,
    this.size = FlaireInputSize.medium,
  });

  final TextEditingController? controller;
  final String? label;
  final String? placeholder;
  final String? helperText;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FormFieldValidator<String>? validator;
  final bool showStrengthIndicator;
  final FlaireInputSize size;

  @override
  State<FlairePasswordInput> createState() => _FlairePasswordInputState();
}

class _FlairePasswordInputState extends State<FlairePasswordInput> {
  bool _obscureText = true;
  double _strength = 0.0;

  void _toggleVisibility() {
    setState(() {
      _obscureText = !_obscureText;
    });
  }

  void _calculateStrength(String password) {
    if (!widget.showStrengthIndicator) return;

    double strength = 0.0;
    if (password.length >= 8) strength += 0.25;
    if (password.contains(RegExp(r'[A-Z]'))) strength += 0.25;
    if (password.contains(RegExp(r'[0-9]'))) strength += 0.25;
    if (password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) strength += 0.25;

    setState(() {
      _strength = strength;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FlaireInput(
          controller: widget.controller,
          label: widget.label,
          placeholder: widget.placeholder,
          helperText: widget.helperText,
          errorText: widget.errorText,
          prefixIcon: Icons.lock_outline,
          suffixIcon: IconButton(
            icon: Icon(
              _obscureText
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              size: DesignTokens.iconBase,
            ),
            onPressed: _toggleVisibility,
          ),
          obscureText: _obscureText,
          onChanged: (value) {
            _calculateStrength(value);
            widget.onChanged?.call(value);
          },
          onSubmitted: widget.onSubmitted,
          validator: widget.validator,
          size: widget.size,
        ),
        // Password strength indicator
        if (widget.showStrengthIndicator && _strength > 0)
          Padding(
            padding: const EdgeInsets.only(top: DesignTokens.spaceSm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: List.generate(4, (index) {
                    return Expanded(
                      child: Container(
                        height: 4,
                        margin: EdgeInsets.only(
                          right: index < 3 ? DesignTokens.spaceXs : 0,
                        ),
                        decoration: BoxDecoration(
                          color: index < (_strength * 4).round()
                              ? _getStrengthColor()
                              : DesignTokens.neutral200,
                          borderRadius:
                              BorderRadius.circular(DesignTokens.radiusFull),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: DesignTokens.spaceXs),
                Text(
                  _getStrengthText(),
                  style: TextStyle(
                    fontSize: DesignTokens.fontSizeXs,
                    fontWeight: DesignTokens.fontWeightMedium,
                    color: _getStrengthColor(),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Color _getStrengthColor() {
    if (_strength >= 0.75) return DesignTokens.successBase;
    if (_strength >= 0.5) return DesignTokens.warningBase;
    return DesignTokens.errorBase;
  }

  String _getStrengthText() {
    if (_strength >= 0.75) return 'Strong password';
    if (_strength >= 0.5) return 'Medium strength';
    return 'Weak password';
  }
}

/// Search Input with Clear Button
class FlaireSearchInput extends StatefulWidget {
  const FlaireSearchInput({
    super.key,
    this.controller,
    this.placeholder = 'Search...',
    this.onChanged,
    this.onSubmitted,
    this.size = FlaireInputSize.medium,
  });

  final TextEditingController? controller;
  final String placeholder;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FlaireInputSize size;

  @override
  State<FlaireSearchInput> createState() => _FlaireSearchInputState();
}

class _FlaireSearchInputState extends State<FlaireSearchInput> {
  late TextEditingController _controller;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _controller.addListener(_handleTextChange);
    _hasText = _controller.text.isNotEmpty;
  }

  @override
  void dispose() {
    _controller.removeListener(_handleTextChange);
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _handleTextChange() {
    setState(() {
      _hasText = _controller.text.isNotEmpty;
    });
  }

  void _clearText() {
    _controller.clear();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    return FlaireInput(
      controller: _controller,
      placeholder: widget.placeholder,
      prefixIcon: Icons.search,
      suffixIcon: _hasText
          ? IconButton(
              icon: const Icon(
                Icons.clear,
                size: DesignTokens.iconBase,
              ),
              onPressed: _clearText,
            )
          : null,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      keyboardType: TextInputType.text,
      textInputAction: TextInputAction.search,
      size: widget.size,
    );
  }
}

/// Textarea for multi-line input
class FlaireTextArea extends StatelessWidget {
  const FlaireTextArea({
    super.key,
    this.controller,
    this.label,
    this.placeholder,
    this.helperText,
    this.errorText,
    this.onChanged,
    this.validator,
    this.maxLength,
    this.minLines = 3,
    this.maxLines = 6,
  });

  final TextEditingController? controller;
  final String? label;
  final String? placeholder;
  final String? helperText;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final FormFieldValidator<String>? validator;
  final int? maxLength;
  final int minLines;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return FlaireInput(
      controller: controller,
      label: label,
      placeholder: placeholder,
      helperText: helperText,
      errorText: errorText,
      onChanged: onChanged,
      validator: validator,
      maxLength: maxLength,
      maxLines: maxLines,
      keyboardType: TextInputType.multiline,
      textInputAction: TextInputAction.newline,
    );
  }
}
