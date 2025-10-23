import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Theme provider for managing app theme state with persistence
class ThemeProvider extends ChangeNotifier {
  static const String _themeKey = 'theme_mode';
  
  ThemeMode _themeMode = ThemeMode.system;
  bool _isDarkMode = false;
  bool _isInitialized = false;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _isDarkMode;
  bool get isInitialized => _isInitialized;

  /// Initialize theme from shared preferences
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final themeIndex = prefs.getInt(_themeKey) ?? 0;
      
      switch (themeIndex) {
        case 0:
          _themeMode = ThemeMode.system;
          break;
        case 1:
          _themeMode = ThemeMode.light;
          break;
        case 2:
          _themeMode = ThemeMode.dark;
          break;
        default:
          _themeMode = ThemeMode.system;
      }
      
      _updateDarkMode();
      _isInitialized = true;
      notifyListeners();
    } catch (e) {
      // Fallback to system theme if there's an error
      _themeMode = ThemeMode.system;
      _updateDarkMode();
      _isInitialized = true;
      notifyListeners();
    }
  }

  /// Set theme mode with persistence
  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    _updateDarkMode();
    
    try {
      final prefs = await SharedPreferences.getInstance();
      int themeIndex;
      switch (mode) {
        case ThemeMode.system:
          themeIndex = 0;
          break;
        case ThemeMode.light:
          themeIndex = 1;
          break;
        case ThemeMode.dark:
          themeIndex = 2;
          break;
      }
      await prefs.setInt(_themeKey, themeIndex);
    } catch (e) {
      // Handle error silently, theme will still work but won't persist
      debugPrint('Failed to save theme preference: $e');
    }
    
    notifyListeners();
  }

  /// Toggle between light and dark mode (ignores system)
  Future<void> toggleTheme() async {
    if (_themeMode == ThemeMode.light) {
      await setThemeMode(ThemeMode.dark);
    } else {
      await setThemeMode(ThemeMode.light);
    }
  }

  /// Set dark mode with persistence
  Future<void> setDarkMode(bool isDark) async {
    _isDarkMode = isDark;
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_themeKey, isDark ? 2 : 1);
    } catch (e) {
      debugPrint('Failed to save theme preference: $e');
    }
    
    notifyListeners();
  }

  /// Set system theme mode
  Future<void> setSystemTheme() async {
    await setThemeMode(ThemeMode.system);
  }

  /// Get current theme mode as string
  String get themeModeString {
    switch (_themeMode) {
      case ThemeMode.system:
        return 'system';
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
    }
  }

  /// Get theme mode display name
  String get themeModeDisplayName {
    switch (_themeMode) {
      case ThemeMode.system:
        return 'System';
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
    }
  }

  /// Update dark mode based on current theme mode
  void _updateDarkMode() {
    switch (_themeMode) {
      case ThemeMode.system:
        // Use system brightness
        _isDarkMode = WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
        break;
      case ThemeMode.light:
        _isDarkMode = false;
        break;
      case ThemeMode.dark:
        _isDarkMode = true;
        break;
    }
  }

  /// Check if current theme is system
  bool get isSystemTheme => _themeMode == ThemeMode.system;

  /// Check if current theme is light
  bool get isLightTheme => _themeMode == ThemeMode.light;

  /// Check if current theme is dark
  bool get isDarkTheme => _themeMode == ThemeMode.dark;
}
