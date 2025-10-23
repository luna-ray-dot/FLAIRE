import 'package:flutter/material.dart';
import '../../services/sound_service.dart';

/// A button widget that automatically plays sound effects
class SoundButton extends StatelessWidget {

  const SoundButton({
    super.key,
    required this.child,
    this.onPressed,
    this.soundKey,
    this.hapticType,
    this.style,
    this.autofocus = false,
    this.clipBehavior = Clip.none,
  });
  final Widget child;
  final VoidCallback? onPressed;
  final String? soundKey;
  final HapticType? hapticType;
  final ButtonStyle? style;
  final bool autofocus;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed != null ? _handlePress : null,
      style: style,
      autofocus: autofocus,
      clipBehavior: clipBehavior,
      child: child,
    );
  }

  void _handlePress() async {
    if (soundKey != null) {
      await SoundService().playSound(soundKey!);
    } else {
      await SoundService().playButtonTap();
    }

    if (hapticType != null) {
      await SoundService().playHaptic(hapticType!);
    }

    onPressed?.call();
  }
}

/// A text button widget that automatically plays sound effects
class SoundTextButton extends StatelessWidget {

  const SoundTextButton({
    super.key,
    required this.child,
    this.onPressed,
    this.soundKey,
    this.hapticType,
    this.style,
    this.autofocus = false,
    this.clipBehavior = Clip.none,
  });
  final Widget child;
  final VoidCallback? onPressed;
  final String? soundKey;
  final HapticType? hapticType;
  final ButtonStyle? style;
  final bool autofocus;
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed != null ? _handlePress : null,
      style: style,
      autofocus: autofocus,
      clipBehavior: clipBehavior,
      child: child,
    );
  }

  void _handlePress() async {
    if (soundKey != null) {
      await SoundService().playSound(soundKey!);
    } else {
      await SoundService().playButtonTap();
    }

    if (hapticType != null) {
      await SoundService().playHaptic(hapticType!);
    }

    onPressed?.call();
  }
}

/// An icon button widget that automatically plays sound effects
class SoundIconButton extends StatelessWidget {

  const SoundIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.soundKey,
    this.hapticType,
    this.style,
    this.autofocus = false,
    this.tooltip,
  });
  final Widget icon;
  final VoidCallback? onPressed;
  final String? soundKey;
  final HapticType? hapticType;
  final ButtonStyle? style;
  final bool autofocus;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed != null ? _handlePress : null,
      style: style,
      autofocus: autofocus,
      tooltip: tooltip,
      icon: icon,
    );
  }

  void _handlePress() async {
    if (soundKey != null) {
      await SoundService().playSound(soundKey!);
    } else {
      await SoundService().playButtonTap();
    }

    if (hapticType != null) {
      await SoundService().playHaptic(hapticType!);
    }

    onPressed?.call();
  }
}

/// A floating action button widget that automatically plays sound effects
class SoundFloatingActionButton extends StatelessWidget {

  const SoundFloatingActionButton({
    super.key,
    required this.child,
    this.onPressed,
    this.soundKey,
    this.hapticType,
    this.tooltip,
    this.heroTag,
    this.autofocus = false,
    this.mini = false,
    this.elevation,
    this.backgroundColor,
    this.foregroundColor,
  });
  final Widget child;
  final VoidCallback? onPressed;
  final String? soundKey;
  final HapticType? hapticType;
  final String? tooltip;
  final String? heroTag;
  final bool autofocus;
  final bool mini;
  final double? elevation;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      onPressed: onPressed != null ? _handlePress : null,
      tooltip: tooltip,
      heroTag: heroTag,
      autofocus: autofocus,
      mini: mini,
      elevation: elevation,
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      child: child,
    );
  }

  void _handlePress() async {
    if (soundKey != null) {
      await SoundService().playSound(soundKey!);
    } else {
      await SoundService().playButtonTap();
    }

    if (hapticType != null) {
      await SoundService().playHaptic(hapticType!);
    }

    onPressed?.call();
  }
}
