import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/gradient_theme_provider.dart';

/// GradientScaffold
/// A reusable Scaffold wrapper that applies the app's animated gradient
/// background consistently and supports optional SafeArea,
/// content padding, and max content width for large screens.
class GradientScaffold extends StatelessWidget {
  const GradientScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.drawer,
    this.endDrawer,
    this.useSafeArea = true,
    this.contentPadding,
    this.maxContentWidth,
    this.extendBodyBehindAppBar = false,
  });

  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final Widget? drawer;
  final Widget? endDrawer;
  final bool useSafeArea;
  final EdgeInsetsGeometry? contentPadding;
  final double? maxContentWidth;
  final bool extendBodyBehindAppBar;

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Sync gradient provider with theme brightness
    if (gradientProvider.isDarkMode != isDark) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          gradientProvider.setDarkMode(isDark);
        } catch (e) {
          // Ignore errors during hot reload
        }
      });
    }

    Widget content = body;

    // Constrain content width on large screens if requested
    if (maxContentWidth != null) {
      content = Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxContentWidth!),
          child: content,
        ),
      );
    }

    // Apply optional padding
    if (contentPadding != null) {
      content = Padding(padding: contentPadding!, child: content);
    }

    // Apply SafeArea if requested
    if (useSafeArea) {
      content = SafeArea(child: content);
    }

    return Scaffold(
      extendBodyBehindAppBar: extendBodyBehindAppBar,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: appBar,
      drawer: drawer,
      endDrawer: endDrawer,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: content,
      ),
    );
  }
}
