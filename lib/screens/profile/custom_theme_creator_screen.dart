import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/profile_theme_service.dart';
import '../../services/auth_service.dart';
import '../../utils/logger.dart';

import '../../widgets/universal/gradient_scaffold.dart';
/// Screen for creating custom profile themes
class CustomThemeCreatorScreen extends StatefulWidget {
  const CustomThemeCreatorScreen({super.key});

  @override
  State<CustomThemeCreatorScreen> createState() =>
      _CustomThemeCreatorScreenState();
}

class _CustomThemeCreatorScreenState extends State<CustomThemeCreatorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  Color _primaryColor = const Color(0xFF6366F1);
  Color _secondaryColor = const Color(0xFF8B5CF6);
  Color _backgroundColor = const Color(0xFF000000);
  Color _accentColor = const Color(0xFF10B981);
  bool _isDark = true;
  bool _useGradient = false;

  bool _isCreating = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _createTheme() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isCreating = true);

    try {
      final authService = context.read<AuthService>();
      final userId = authService.currentUser?.uid;

      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final themeService = ProfileThemeService();

      Gradient? gradient;
      if (_useGradient) {
        gradient = LinearGradient(
          colors: [_backgroundColor, _backgroundColor.withValues(alpha: 0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      }

      final newTheme = await themeService.createCustomTheme(
        userId: userId,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        primaryColor: _primaryColor,
        secondaryColor: _secondaryColor,
        backgroundColor: _backgroundColor,
        accentColor: _accentColor,
        backgroundGradient: gradient,
        isDark: _isDark,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✨ "${newTheme.name}" theme created!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, newTheme);
      }
    } catch (e) {
      Logger.error('Error creating theme: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating theme: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isCreating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: const Text('Create Custom Theme'),
        actions: [
          if (!_isCreating)
            IconButton(
              icon: const Icon(Icons.check),
              onPressed: _createTheme,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Preview Card
            _buildPreviewCard(),
            const SizedBox(height: 24),

            // Theme Name
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Theme Name',
                hintText: 'e.g., My Royal Theme',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.title),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a theme name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Description
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                hintText: 'e.g., Elegant royal purple theme',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 24),

            // Colors Section
            Text(
              'Colors',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),

            _buildColorPicker(
              'Primary Color',
              _primaryColor,
              (color) => setState(() => _primaryColor = color),
              'Used for headers, buttons, and main accents',
            ),
            const SizedBox(height: 12),

            _buildColorPicker(
              'Secondary Color',
              _secondaryColor,
              (color) => setState(() => _secondaryColor = color),
              'Used for secondary elements and gradients',
            ),
            const SizedBox(height: 12),

            _buildColorPicker(
              'Background Color',
              _backgroundColor,
              (color) => setState(() => _backgroundColor = color),
              'Main background color of the profile',
            ),
            const SizedBox(height: 12),

            _buildColorPicker(
              'Accent Color',
              _accentColor,
              (color) => setState(() => _accentColor = color),
              'Used for highlights and special elements',
            ),
            const SizedBox(height: 24),

            // Options Section
            Text(
              'Options',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),

            SwitchListTile(
              title: const Text('Dark Theme'),
              subtitle: const Text('Optimized for dark mode'),
              value: _isDark,
              onChanged: (value) => setState(() => _isDark = value),
            ),

            SwitchListTile(
              title: const Text('Use Gradient'),
              subtitle: const Text('Apply gradient to background'),
              value: _useGradient,
              onChanged: (value) => setState(() => _useGradient = value),
            ),
            const SizedBox(height: 24),

            // Create Button
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _isCreating ? null : _createTheme,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryColor,
                  foregroundColor: Colors.white,
                ),
                child: _isCreating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Create Theme',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewCard() {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: _backgroundColor,
        gradient: _useGradient
            ? LinearGradient(
                colors: [
                  _backgroundColor,
                  _backgroundColor.withValues(alpha: 0.7),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _primaryColor, width: 2),
      ),
      child: Stack(
        children: [
          // Header gradient
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 80,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [_primaryColor, _secondaryColor],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(14),
                ),
              ),
              padding: const EdgeInsets.all(16),
              child: const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Preview',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),

          // Color samples
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildColorSample('Primary', _primaryColor),
                _buildColorSample('Secondary', _secondaryColor),
                _buildColorSample('Accent', _accentColor),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColorSample(String label, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: _isDark ? Colors.white : Colors.black,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildColorPicker(
    String label,
    Color currentColor,
    Function(Color) onColorChanged,
    String hint,
  ) {
    return Card(
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: currentColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey, width: 1),
          ),
        ),
        title: Text(label),
        subtitle: Text(hint),
        trailing: const Icon(Icons.edit),
        onTap: () => _showColorPickerDialog(currentColor, onColorChanged),
      ),
    );
  }

  void _showColorPickerDialog(Color currentColor, Function(Color) onChanged) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pick Color'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Common colors grid
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  // Reds
                  Colors.red.shade900,
                  Colors.red.shade700,
                  Colors.red,
                  Colors.pink.shade700,
                  Colors.pink,
                  // Purples
                  Colors.deepPurple.shade900,
                  Colors.deepPurple,
                  Colors.purple,
                  Colors.purple.shade300,
                  // Blues
                  Colors.indigo.shade900,
                  Colors.indigo,
                  Colors.blue.shade900,
                  Colors.blue,
                  Colors.lightBlue,
                  Colors.cyan,
                  // Greens
                  Colors.teal.shade900,
                  Colors.teal,
                  Colors.green.shade900,
                  Colors.green,
                  Colors.lightGreen,
                  Colors.lime,
                  // Yellows/Oranges
                  Colors.amber.shade900,
                  Colors.amber,
                  Colors.orange.shade900,
                  Colors.orange,
                  Colors.deepOrange,
                  // Browns/Greys
                  Colors.brown.shade900,
                  Colors.brown,
                  Colors.grey.shade900,
                  Colors.grey,
                  Colors.blueGrey.shade900,
                  Colors.blueGrey,
                  // Black/White
                  Colors.black,
                  Colors.white,
                ].map((color) {
                  return InkWell(
                    onTap: () {
                      onChanged(color);
                      Navigator.pop(context);
                    },
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: color == currentColor
                              ? Theme.of(context).primaryColor
                              : Colors.grey.shade300,
                          width: color == currentColor ? 3 : 1,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
