import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flaire/providers/theme_provider.dart';
import 'package:flaire/widgets/settings/theme_toggle_widget.dart';

void main() {
  group('Theme Toggle Widget Tests', () {
    late ThemeProvider themeProvider;

    setUp(() {
      // Mock SharedPreferences
      SharedPreferences.setMockInitialValues({});
      themeProvider = ThemeProvider();
    });

    // NOTE: We intentionally don't call themeProvider.dispose() here.
    // The provider is owned by ChangeNotifierProvider and will be disposed
    // automatically when the widget tree is torn down. Manually disposing can
    // lead to "ThemeProvider was used after being disposed" during teardown.

    testWidgets('should display theme toggle widget', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<ThemeProvider>(
            create: (_) => themeProvider,
            child: const Scaffold(
              body: ThemeToggleWidget(),
            ),
          ),
        ),
      );

      // Verify the widget is displayed
      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
      expect(find.text('Follow System'), findsOneWidget);
    });

    testWidgets('should toggle between light and dark mode', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<ThemeProvider>(
            create: (_) => themeProvider,
            child: const Scaffold(
              body: ThemeToggleWidget(),
            ),
          ),
        ),
      );

      // Find the switch and tap it
      final switchFinder = find.byType(Switch);
      expect(switchFinder, findsOneWidget);

      // Tap the switch to toggle theme
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      // Verify theme changed
      expect(themeProvider.isDarkMode, isTrue);
    });

    testWidgets('should show correct theme mode display name', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<ThemeProvider>(
            create: (_) => themeProvider,
            child: const Scaffold(
              body: ThemeToggleWidget(),
            ),
          ),
        ),
      );

      // Initially should show System
      expect(find.text('System'), findsOneWidget);

      // Change to light mode
      await themeProvider.setThemeMode(ThemeMode.light);
      await tester.pumpAndSettle();

      expect(find.text('Light'), findsAtLeastNWidgets(1));
    });

    testWidgets('should handle theme option taps', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<ThemeProvider>(
            create: (_) => themeProvider,
            child: const Scaffold(
              body: ThemeToggleWidget(),
            ),
          ),
        ),
      );

      // Find and tap the light mode option
      final lightOptionFinder = find.text('Light');
      expect(lightOptionFinder, findsOneWidget);

      await tester.tap(lightOptionFinder);
      await tester.pumpAndSettle();

      // Verify theme changed to light
      expect(themeProvider.isLightTheme, isTrue);
    });

    testWidgets('should show system theme option', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<ThemeProvider>(
            create: (_) => themeProvider,
            child: const Scaffold(
              body: ThemeToggleWidget(),
            ),
          ),
        ),
      );

      // Find and tap the system theme option
      final systemOptionFinder = find.text('Follow System');
      expect(systemOptionFinder, findsOneWidget);

      await tester.tap(systemOptionFinder);
      await tester.pumpAndSettle();

      // Verify theme changed to system
      expect(themeProvider.isSystemTheme, isTrue);
    });
  });

  group('Compact Theme Toggle Tests', () {
    late ThemeProvider themeProvider;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      themeProvider = ThemeProvider();
    });

    // See note above about double-dispose.

    testWidgets('should display compact theme toggle', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<ThemeProvider>(
            create: (_) => themeProvider,
            child: Scaffold(
              appBar: AppBar(
                actions: const [CompactThemeToggle()],
              ),
            ),
          ),
        ),
      );

      // Verify the icon button is displayed
      expect(find.byType(IconButton), findsOneWidget);
      // Default theme is light, so the toggle shows the "go dark" icon.
      expect(find.byIcon(Icons.dark_mode), findsOneWidget);
    });

    testWidgets('should toggle theme when tapped', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<ThemeProvider>(
            create: (_) => themeProvider,
            child: Scaffold(
              appBar: AppBar(
                actions: const [CompactThemeToggle()],
              ),
            ),
          ),
        ),
      );

      // Tap the icon button
      await tester.tap(find.byType(IconButton));
      // toggleTheme() is async and persists to SharedPreferences.
      await tester.pumpAndSettle();

      // Verify theme toggled
      // Default ThemeMode is system, so first toggle goes to light.
      expect(themeProvider.themeMode, ThemeMode.light);
    });
  });

  group('Labeled Theme Toggle Tests', () {
    late ThemeProvider themeProvider;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      themeProvider = ThemeProvider();
    });

    // See note above about double-dispose.

    testWidgets('should display labeled theme toggle', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<ThemeProvider>(
            create: (_) => themeProvider,
            child: const Scaffold(
              body: LabeledThemeToggle(),
            ),
          ),
        ),
      );

      // Verify the widget is displayed
      // Default ThemeMode is system, so the widget treats it as "not dark".
      expect(find.byIcon(Icons.dark_mode), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
    });

    testWidgets('should toggle theme when tapped', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<ThemeProvider>(
            create: (_) => themeProvider,
            child: const Scaffold(
              body: LabeledThemeToggle(),
            ),
          ),
        ),
      );

      // Tap the labeled toggle
      await tester.tap(find.byType(InkWell));
      await tester.pumpAndSettle();

      // Verify theme toggled
      // Default ThemeMode is system, so first toggle goes to light.
      expect(themeProvider.themeMode, ThemeMode.light);
    });
  });
}
