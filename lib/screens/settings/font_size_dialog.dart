import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/logger.dart';
import '../../config/responsive_typography.dart';

class FontSizeDialog extends StatefulWidget {
  const FontSizeDialog({super.key});

  @override
  State<FontSizeDialog> createState() => _FontSizeDialogState();
}

class _FontSizeDialogState extends State<FontSizeDialog> {
  bool _isLoading = false;
  double _selectedFontSize = 1.0;
  double _currentFontSize = 1.0;

  final List<FontSizeOption> _fontSizes = [
    FontSizeOption(
      name: 'Small',
      scale: 0.8,
      description: 'Compact text for more content',
    ),
    FontSizeOption(
      name: 'Medium',
      scale: 1.0,
      description: 'Standard text size',
    ),
    FontSizeOption(
      name: 'Large',
      scale: 1.2,
      description: 'Easier to read',
    ),
    FontSizeOption(
      name: 'Extra Large',
      scale: 1.4,
      description: 'Maximum readability',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadCurrentFontSize();
  }

  Future<void> _loadCurrentFontSize() async {
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final currentSize = prefs.getDouble('font_scale') ?? 1.0;

      setState(() {
        _currentFontSize = currentSize;
        _selectedFontSize = currentSize;
        _isLoading = false;
      });
    } catch (e) {
      Logger.error('Error loading current font size: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveFontSize(double fontSize) async {
    // Capture dependencies that rely on context before any await
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isLoading = true);

    try {
      // Save to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('font_scale', fontSize);

      // Save to Firestore
      if (authProvider.user != null) {
        await FirebaseFirestore.instance
            .collection('user_preferences')
            .doc(authProvider.user!.id)
            .set({
          'fontScale': fontSize,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      setState(() {
        _currentFontSize = fontSize;
        _isLoading = false;
      });

      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Font size changed to ${_getFontSizeName(fontSize)}'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      Logger.error('Error saving font size: $e');
      setState(() => _isLoading = false);

      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Error saving font size: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  String _getFontSizeName(double scale) {
    final fontSize = _fontSizes.firstWhere(
      (size) => size.scale == scale,
      orElse: () => _fontSizes[1], // Default to medium
    );
    return fontSize.name;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Font Size', style: ResponsiveTypography.headline2(context)),
      content: SizedBox(
        width: double.maxFinite,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Preview text
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'This is how your text will look with the selected font size.',
                      style: TextStyle(
                        fontSize: 16 * _selectedFontSize,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Font size options
                  ..._fontSizes.map((fontSize) {
                    final isSelected = _selectedFontSize == fontSize.scale;
                    final isCurrent = _currentFontSize == fontSize.scale;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(
                          fontSize.name,
                          style: ResponsiveTypography.body1(context).copyWith(
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isCurrent
                                ? Theme.of(context).colorScheme.primary
                                : null,
                          ),
                        ),
                        subtitle: Text(
                          fontSize.description,
                          style: ResponsiveTypography.body2(context).copyWith(
                            color: isCurrent
                                ? Theme.of(context).colorScheme.primary
                                : null,
                          ),
                        ),
                        trailing: isCurrent
                            ? Icon(
                                Icons.check_circle,
                                color: Theme.of(context).colorScheme.primary,
                              )
                            : isSelected
                                ? const Icon(Icons.radio_button_checked)
                                : const Icon(Icons.radio_button_unchecked),
                        onTap: () {
                          setState(() {
                            _selectedFontSize = fontSize.scale;
                          });
                        },
                      ),
                    );
                  }),

                  const SizedBox(height: 16),

                  // Custom slider
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Custom Size',
                            style: ResponsiveTypography.body1(context).copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Slider(
                            value: _selectedFontSize,
                            min: 0.7,
                            max: 1.6,
                            divisions: 18,
                            label: '${(_selectedFontSize * 100).round()}%',
                            onChanged: (value) {
                              setState(() {
                                _selectedFontSize = value;
                              });
                            },
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '70%',
                                style: ResponsiveTypography.body2(context),
                              ),
                              Text(
                                '${(_selectedFontSize * 100).round()}%',
                                style: ResponsiveTypography.body1(context)
                                    .copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '160%',
                                style: ResponsiveTypography.body2(context),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _selectedFontSize != _currentFontSize && !_isLoading
              ? () async {
                  // Capture navigator before async
                  final navigator = Navigator.of(context);
                  await _saveFontSize(_selectedFontSize);
                  if (mounted) {
                    navigator.pop();
                  }
                }
              : null,
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}

class FontSizeOption {
  FontSizeOption({
    required this.name,
    required this.scale,
    required this.description,
  });
  final String name;
  final double scale;
  final String description;
}
