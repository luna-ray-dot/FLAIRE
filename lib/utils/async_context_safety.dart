// lib/utils/async_context_safety.dart
//
// Utilities for safely using BuildContext after async operations.
// This addresses the `use_build_context_synchronously` lint rule.
//
// PATTERN: Always capture context-dependent objects BEFORE await,
// then check `mounted` AFTER await before using them.

import 'package:flutter/material.dart';

/// Extension on [State] to provide safe async operations.
///
/// Usage:
/// ```dart
/// Future<void> _handleSubmit() async {
///   final contextInfo = captureContext(context); // Capture BEFORE await
///   await someAsyncOperation();
///   if (!mounted) return; // Guard AFTER await
///   contextInfo.showSnackBar(SnackBar(content: Text('Done!')));
/// }
/// ```
extension SafeAsyncState<T extends StatefulWidget> on State<T> {
  /// Safely executes a callback after an async operation, only if still mounted.
  ///
  /// Usage:
  /// ```dart
  /// await someAsyncOperation();
  /// safeSetState(() => _loading = false);
  /// ```
  void safeSetState(VoidCallback fn) {
    if (mounted) {
      // ignore: invalid_use_of_protected_member
      setState(fn);
    }
  }

  /// Safely executes any action that uses context after an async operation.
  ///
  /// Returns true if the action was executed, false if widget was unmounted.
  ///
  /// Usage:
  /// ```dart
  /// await someAsyncOperation();
  /// safeContext((ctx) => Navigator.pop(ctx, result));
  /// ```
  bool safeContext(void Function(BuildContext context) action) {
    if (mounted) {
      action(context);
      return true;
    }
    return false;
  }

  /// Executes an async action and then safely updates state.
  ///
  /// Usage:
  /// ```dart
  /// await safeAsyncThen(
  ///   asyncAction: () => api.submit(),
  ///   onSuccess: () => setState(() => _submitted = true),
  ///   onError: (e) => setState(() => _error = e.toString()),
  /// );
  /// ```
  Future<R?> safeAsyncThen<R>({
    required Future<R> Function() asyncAction,
    void Function(R result)? onSuccess,
    void Function(Object error)? onError,
  }) async {
    try {
      final result = await asyncAction();
      if (mounted && onSuccess != null) {
        onSuccess(result);
      }
      return result;
    } catch (e) {
      if (mounted && onError != null) {
        onError(e);
      }
      return null;
    }
  }
}

/// Pre-captured context information for use after async operations.
///
/// Capture this BEFORE any await statement, then use it safely after.
///
/// Usage:
/// ```dart
/// Future<void> _submit() async {
///   final ctx = CapturedContext.from(context);
///   await api.submit();
///   if (!mounted) return;
///   ctx.showSnackBar(SnackBar(content: Text('Done!')));
/// }
/// ```
class CapturedContext {
  final ScaffoldMessengerState? _messenger;
  final NavigatorState? _navigator;
  final ThemeData _theme;
  final MediaQueryData _mediaQuery;
  final TextTheme _textTheme;
  final ColorScheme _colorScheme;

  CapturedContext._({
    ScaffoldMessengerState? messenger,
    NavigatorState? navigator,
    required ThemeData theme,
    required MediaQueryData mediaQuery,
  })  : _messenger = messenger,
        _navigator = navigator,
        _theme = theme,
        _mediaQuery = mediaQuery,
        _textTheme = theme.textTheme,
        _colorScheme = theme.colorScheme;

  /// Creates a CapturedContext from a BuildContext.
  /// Call this BEFORE any await statement.
  factory CapturedContext.from(BuildContext context) {
    return CapturedContext._(
      messenger: ScaffoldMessenger.maybeOf(context),
      navigator: Navigator.maybeOf(context),
      theme: Theme.of(context),
      mediaQuery: MediaQuery.of(context),
    );
  }

  /// Shows a SnackBar using the captured ScaffoldMessenger.
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? showSnackBar(
    SnackBar snackBar,
  ) {
    return _messenger?.showSnackBar(snackBar);
  }

  /// Hides the current SnackBar.
  void hideCurrentSnackBar() {
    _messenger?.hideCurrentSnackBar();
  }

  /// Pops the current route.
  void pop<T extends Object?>([T? result]) {
    _navigator?.pop(result);
  }

  /// Pushes a new route.
  Future<T?>? push<T extends Object?>(Route<T> route) {
    return _navigator?.push(route);
  }

  /// Pushes a named route.
  Future<T?>? pushNamed<T extends Object?>(
    String routeName, {
    Object? arguments,
  }) {
    return _navigator?.pushNamed(routeName, arguments: arguments);
  }

  /// Pushes a replacement route.
  Future<T?>? pushReplacement<T extends Object?, TO extends Object?>(
    Route<T> newRoute, {
    TO? result,
  }) {
    return _navigator?.pushReplacement(newRoute, result: result);
  }

  /// Pushes a named replacement route.
  Future<T?>? pushReplacementNamed<T extends Object?, TO extends Object?>(
    String routeName, {
    TO? result,
    Object? arguments,
  }) {
    return _navigator?.pushReplacementNamed(
      routeName,
      result: result,
      arguments: arguments,
    );
  }

  /// Gets the captured theme.
  ThemeData get theme => _theme;

  /// Gets the captured text theme.
  TextTheme get textTheme => _textTheme;

  /// Gets the captured color scheme.
  ColorScheme get colorScheme => _colorScheme;

  /// Gets the captured media query.
  MediaQueryData get mediaQuery => _mediaQuery;

  /// Gets the screen size.
  Size get screenSize => _mediaQuery.size;

  /// Gets the screen width.
  double get screenWidth => _mediaQuery.size.width;

  /// Gets the screen height.
  double get screenHeight => _mediaQuery.size.height;
}

/// Helper function to capture context before async operations.
///
/// Usage:
/// ```dart
/// Future<void> _submit() async {
///   final ctx = captureContext(context);
///   await api.submit();
///   if (!mounted) return;
///   ctx.showSnackBar(SnackBar(content: Text('Done!')));
/// }
/// ```
CapturedContext captureContext(BuildContext context) {
  return CapturedContext.from(context);
}

/// Mixin for ChangeNotifier that provides safe notify.
///
/// Usage:
/// ```dart
/// class MyNotifier extends ChangeNotifier with SafeNotifier {
///   Future<void> loadData() async {
///     _loading = true;
///     safeNotify();
///     await api.load();
///     _loading = false;
///     safeNotify();
///   }
/// }
/// ```
mixin SafeNotifier on ChangeNotifier {
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Safely calls notifyListeners only if not disposed.
  void safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }
}
