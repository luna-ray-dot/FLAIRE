// ignore_for_file: duplicate_import
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../utils/logger.dart';
import '../../config/responsive_typography.dart';

class AppearanceSettingsScreen extends StatefulWidget {
  const AppearanceSettingsScreen({super.key});

  @override
  State<AppearanceSettingsScreen> createState() =>
      _AppearanceSettingsScreenState();
}

class _AppearanceSettingsScreenState extends State<AppearanceSettingsScreen> {
  bool _isLoading = false;

  // Theme settings
  String _selectedTheme = 'system';
  String _selectedColorScheme = 'blue';
  String _selectedFontSize = 'medium';
  bool _enableAnimations = true;
  bool _enableHapticFeedback = true;

  // Display settings
  bool _enableHighContrast = false;
  bool _enableReducedMotion = false;
  bool _enableBoldText = false;
  double _opacity = 1.0;

  // Customization
  String _selectedAccentColor = 'blue';
  String _selectedCardStyle = 'elevated';
  String _selectedButtonStyle = 'filled';

  final List<String> _themes = [
    'system',
    'light',
    'dark',
  ];

  final List<String> _colorSchemes = [
    'blue',
    'green',
    'purple',
    'orange',
    'red',
    'pink',
    'teal',
    'indigo',
  ];

  final List<String> _fontSizes = [
    'small',
    'medium',
    'large',
    'extra_large',
  ];

  final List<String> _accentColors = [
    'blue',
    'green',
    'purple',
    'orange',
    'red',
    'pink',
    'teal',
    'indigo',
  ];

  final List<String> _cardStyles = [
    'elevated',
    'outlined',
    'filled',
  ];

  final List<String> _buttonStyles = [
    'filled',
    'outlined',
    'text',
  ];

  @override
  void initState() {
    super.initState();
    _loadUserPreferences();
  }

  void _loadUserPreferences() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    final user = authProvider.user;

    // Load theme from ThemeProvider (source of truth)
    _selectedTheme = themeProvider.themeModeString;

    if (user != null) {
      // Load other preferences from user preferences
      final colorSchemePref = user.preferences['colorScheme'] as String?;
      if (colorSchemePref != null) _selectedColorScheme = colorSchemePref;

      final fontSizePref = user.preferences['fontSize'] as String?;
      if (fontSizePref != null) _selectedFontSize = fontSizePref;
    }

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Gradient background matching onboarding
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
                Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
              ],
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: AppTheme.gradientText(
              'Appearance Settings',
              style: ResponsiveTypography.headline1(context),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            actions: [
              GlassTextButton(
                onPressed: _isLoading ? null : _savePreferences,
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Text(
                        'Save',
                        style: glassTextStyle(
                          Theme.of(context).textTheme.bodyLarge,
                          color: Colors.white,
                        ),
                      ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Frosted banner to exercise dart:ui
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Text(
                        'Tweak themes, colors, and motion to match your style.',
                        style: glassTextStyle(
                          ResponsiveTypography.body1(context),
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                // Theme Settings
                AnimatedListCard(
                  index: 0,
                  child: _buildThemeSection(context),
                ),

                const SizedBox(height: 24),

                // Color Scheme
                AnimatedListCard(
                  index: 1,
                  child: _buildColorSchemeSection(context),
                ),

                const SizedBox(height: 24),

                // Font Settings
                AnimatedListCard(
                  index: 2,
                  child: _buildFontSection(context),
                ),

                const SizedBox(height: 24),

                // Display Settings
                AnimatedListCard(
                  index: 3,
                  child: _buildDisplaySection(context),
                ),

                const SizedBox(height: 24),

                // Animation Settings
                AnimatedListCard(
                  index: 4,
                  child: _buildAnimationSection(context),
                ),

                const SizedBox(height: 24),

                // Customization
                AnimatedListCard(
                  index: 5,
                  child: _buildCustomizationSection(context),
                ),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildThemeSection(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Theme',
            style: glassTextStyle(
              ResponsiveTypography.headline2(context),
              color: Colors.white,
            ).copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Text(
            'Choose your preferred theme',
            style: glassTextStyle(
              ResponsiveTypography.body2(context),
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _themes.map((theme) {
              final isSelected = themeProvider.themeModeString == theme;
              return FilterChip(
                label: Text(theme.toUpperCase(),
                    style: const TextStyle(color: Colors.white)),
                selected: isSelected,
                onSelected: (selected) {
                  // Apply theme immediately via ThemeProvider
                  ThemeMode mode;
                  switch (theme) {
                    case 'dark':
                      mode = ThemeMode.dark;
                      break;
                    case 'light':
                      mode = ThemeMode.light;
                      break;
                    default:
                      mode = ThemeMode.system;
                  }
                  themeProvider.setThemeMode(mode);
                  setState(() {
                    _selectedTheme = theme;
                  });
                },
                selectedColor: Colors.white.withValues(alpha: 0.3),
                backgroundColor: Colors.white.withValues(alpha: 0.1),
                checkmarkColor: Colors.white,
                side: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          // Current theme indicator
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  'Current: ${themeProvider.themeModeDisplayName}',
                  style: glassTextStyle(
                    ResponsiveTypography.body2(context),
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColorSchemeSection(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Color Scheme',
            style: glassTextStyle(
              ResponsiveTypography.headline2(context),
              color: Colors.white,
            ).copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Text(
            'Choose your preferred color scheme',
            style: glassTextStyle(
              ResponsiveTypography.body2(context),
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _colorSchemes.map((color) {
              final isSelected = _selectedColorScheme == color;
              return FilterChip(
                label: Text(color.toUpperCase(),
                    style: const TextStyle(color: Colors.white)),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    _selectedColorScheme = color;
                  });
                },
                selectedColor: Colors.white.withValues(alpha: 0.3),
                backgroundColor: Colors.white.withValues(alpha: 0.1),
                checkmarkColor: Colors.white,
                side: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFontSection(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Font Settings',
            style: glassTextStyle(
              ResponsiveTypography.headline2(context),
              color: Colors.white,
            ).copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          // Font Size
          Text(
            'Font Size',
            style: glassTextStyle(
              ResponsiveTypography.title2(context),
              color: Colors.white,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _selectedFontSize,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              ),
              enabledBorder: OutlineInputBorder(
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(
                    color: Colors.white.withValues(alpha: 0.6), width: 2),
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.1),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            dropdownColor: Colors.black.withValues(alpha: 0.9),
            style: const TextStyle(color: Colors.white),
            items: _fontSizes.map((size) {
              return DropdownMenuItem<String>(
                value: size,
                child: Text(size.replaceAll('_', ' ').toUpperCase()),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedFontSize = value!;
              });
            },
          ),

          const SizedBox(height: 16),

          // Bold Text
          SwitchListTile(
            title:
                Text('Bold Text', style: const TextStyle(color: Colors.white)),
            subtitle: Text('Use bold text throughout the app',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
            value: _enableBoldText,
            thumbColor: const WidgetStatePropertyAll(Colors.white),
            onChanged: (value) {
              setState(() {
                _enableBoldText = value;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDisplaySection(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Display Settings',
            style: glassTextStyle(
              ResponsiveTypography.headline2(context),
              color: Colors.white,
            ).copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          SwitchListTile(
            title: const Text('High Contrast',
                style: TextStyle(color: Colors.white)),
            subtitle: Text('Increase contrast for better visibility',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
            value: _enableHighContrast,
            thumbColor: const WidgetStatePropertyAll(Colors.white),
            onChanged: (value) {
              setState(() {
                _enableHighContrast = value;
              });
            },
          ),

          SwitchListTile(
            title: const Text('Reduced Motion',
                style: TextStyle(color: Colors.white)),
            subtitle: Text('Reduce animations and motion effects',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
            value: _enableReducedMotion,
            thumbColor: const WidgetStatePropertyAll(Colors.white),
            onChanged: (value) {
              setState(() {
                _enableReducedMotion = value;
              });
            },
          ),

          const SizedBox(height: 16),

          // Opacity Slider
          Text(
            'Opacity: ${(_opacity * 100).round()}%',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleMedium!,
              color: Colors.white,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: Colors.white.withValues(alpha: 0.6),
              inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
              thumbColor: Colors.white,
              overlayColor: Colors.white.withValues(alpha: 0.2),
            ),
            child: Slider(
              value: _opacity,
              min: 0.5,
              max: 1.0,
              divisions: 10,
              onChanged: (value) {
                setState(() {
                  _opacity = value;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimationSection(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Animation Settings',
            style: glassTextStyle(
              ResponsiveTypography.headline2(context),
              color: Colors.white,
            ).copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text('Enable Animations',
                style: TextStyle(color: Colors.white)),
            subtitle: Text('Show animations and transitions',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
            value: _enableAnimations,
            thumbColor: const WidgetStatePropertyAll(Colors.white),
            onChanged: (value) {
              setState(() {
                _enableAnimations = value;
              });
            },
          ),
          SwitchListTile(
            title: const Text('Haptic Feedback',
                style: TextStyle(color: Colors.white)),
            subtitle: Text('Vibrate on touch interactions',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
            value: _enableHapticFeedback,
            thumbColor: const WidgetStatePropertyAll(Colors.white),
            onChanged: (value) {
              setState(() {
                _enableHapticFeedback = value;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCustomizationSection(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Customization',
            style: glassTextStyle(
              ResponsiveTypography.headline2(context),
              color: Colors.white,
            ).copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          // Accent Color
          Text(
            'Accent Color',
            style: glassTextStyle(
              ResponsiveTypography.title2(context),
              color: Colors.white,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _accentColors.map((color) {
              final isSelected = _selectedAccentColor == color;
              return FilterChip(
                label: Text(color.toUpperCase(),
                    style: const TextStyle(color: Colors.white)),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    _selectedAccentColor = color;
                  });
                },
                selectedColor: Colors.white.withValues(alpha: 0.3),
                backgroundColor: Colors.white.withValues(alpha: 0.1),
                checkmarkColor: Colors.white,
                side: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              );
            }).toList(),
          ),

          const SizedBox(height: 16),

          // Card Style
          Text(
            'Card Style',
            style: glassTextStyle(
              ResponsiveTypography.title2(context),
              color: Colors.white,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _selectedCardStyle,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              ),
              enabledBorder: OutlineInputBorder(
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(
                    color: Colors.white.withValues(alpha: 0.6), width: 2),
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.1),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            dropdownColor: Colors.black.withValues(alpha: 0.9),
            style: const TextStyle(color: Colors.white),
            items: _cardStyles.map((style) {
              return DropdownMenuItem<String>(
                value: style,
                child: Text(style.toUpperCase()),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedCardStyle = value!;
              });
            },
          ),

          const SizedBox(height: 16),

          // Button Style
          Text(
            'Button Style',
            style: glassTextStyle(
              ResponsiveTypography.title2(context),
              color: Colors.white,
            ).copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _selectedButtonStyle,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              ),
              enabledBorder: OutlineInputBorder(
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.3)),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(
                    color: Colors.white.withValues(alpha: 0.6), width: 2),
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.1),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            dropdownColor: Colors.black.withValues(alpha: 0.9),
            style: const TextStyle(color: Colors.white),
            items: _buttonStyles.map((style) {
              return DropdownMenuItem<String>(
                value: style,
                child: Text(style.toUpperCase()),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedButtonStyle = value!;
              });
            },
          ),
        ],
      ),
    );
  }

  Future<void> _savePreferences() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // Update appearance preferences
      await authProvider.updateAppearancePreferences(
        theme: _selectedTheme,
        colorScheme: _selectedColorScheme,
        fontSize: _selectedFontSize,
        enableAnimations: _enableAnimations,
        enableHapticFeedback: _enableHapticFeedback,
        enableHighContrast: _enableHighContrast,
        enableReducedMotion: _enableReducedMotion,
        enableBoldText: _enableBoldText,
        opacity: _opacity,
        accentColor: _selectedAccentColor,
        cardStyle: _selectedCardStyle,
        buttonStyle: _selectedButtonStyle,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Appearance settings updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      Logger.error('Error updating appearance preferences: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Error updating appearance preferences: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
