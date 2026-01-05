import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/profile_theme.dart';
import '../../services/profile_theme_service.dart';
import '../../services/auth_service.dart';
import '../../widgets/profile/theme_preview_widget.dart';
import '../../utils/logger.dart';
import 'custom_theme_creator_screen.dart';

import '../../widgets/universal/gradient_scaffold.dart';
class ThemeSelectorScreen extends StatefulWidget {
  const ThemeSelectorScreen({super.key});

  @override
  State<ThemeSelectorScreen> createState() => _ThemeSelectorScreenState();
}

class _ThemeSelectorScreenState extends State<ThemeSelectorScreen> {
  final _themeService = ProfileThemeService();
  List<ProfileTheme> _availableThemes = [];
  ProfileTheme? _currentTheme;
  ProfileTheme? _selectedTheme;
  bool _isLoading = true;
  bool _isApplying = false;
  String _filter = 'all'; // all, light, dark, custom

  @override
  void initState() {
    super.initState();
    _loadThemes();
  }

  Future<void> _loadThemes() async {
    setState(() => _isLoading = true);

    try {
      final authService = context.read<AuthService>();
      final userId = authService.currentUser?.uid;

      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final themes = await _themeService.getAvailableThemes(userId: userId);
      final currentTheme = await _themeService.getUserTheme(userId);

      setState(() {
        _availableThemes = themes;
        _currentTheme = currentTheme;
        _selectedTheme = currentTheme;
        _isLoading = false;
      });
    } catch (e) {
      Logger.error('Error loading themes: $e');
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading themes: $e')),
        );
      }
    }
  }

  List<ProfileTheme> get _filteredThemes {
    switch (_filter) {
      case 'light':
        return _availableThemes.where((t) => !t.isDark).toList();
      case 'dark':
        return _availableThemes.where((t) => t.isDark).toList();
      case 'custom':
        return _availableThemes.where((t) => t.isCustom).toList();
      default:
        return _availableThemes;
    }
  }

  Future<void> _applyTheme() async {
    if (_selectedTheme == null || _isApplying) return;

    setState(() => _isApplying = true);

    try {
      final authService = context.read<AuthService>();
      final userId = authService.currentUser?.uid;

      if (userId == null) {
        throw Exception('User not authenticated');
      }

      await _themeService.applyTheme(userId, _selectedTheme!.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_selectedTheme!.name} theme applied!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, _selectedTheme);
      }
    } catch (e) {
      Logger.error('Error applying theme: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error applying theme: $e')),
        );
      }
    } finally {
      setState(() => _isApplying = false);
    }
  }

  Future<void> _deleteCustomTheme(ProfileTheme theme) async {
    final authService = context.read<AuthService>();
    final userId = authService.currentUser?.uid;

    if (userId == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Theme'),
        content: Text('Are you sure you want to delete "${theme.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _themeService.deleteCustomTheme(theme.id, userId);
      await _loadThemes();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Theme deleted'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      Logger.error('Error deleting theme: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting theme: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: const Text('Choose Theme'),
        actions: [
          if (_selectedTheme != _currentTheme)
            IconButton(
              icon: const Icon(Icons.check),
              onPressed: _isApplying ? null : _applyTheme,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Filter chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      _buildFilterChip('All', 'all'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Light', 'light'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Dark', 'dark'),
                      const SizedBox(width: 8),
                      _buildFilterChip('Custom', 'custom'),
                    ],
                  ),
                ),

                // Theme grid
                Expanded(
                  child: _filteredThemes.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.palette_outlined,
                                size: 64,
                                color: Colors.grey[400],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No themes found',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey[600],
                                ),
                              ),
                              if (_filter == 'custom') ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Create your first custom theme',
                                  style: TextStyle(color: Colors.grey[500]),
                                ),
                              ],
                            ],
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.all(16),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 0.85,
                          ),
                          itemCount: _filteredThemes.length,
                          itemBuilder: (context, index) {
                            final theme = _filteredThemes[index];
                            final isSelected = _selectedTheme?.id == theme.id;
                            final isCurrent = _currentTheme?.id == theme.id;

                            return GestureDetector(
                              onTap: () {
                                setState(() => _selectedTheme = theme);
                              },
                              onLongPress: theme.isCustom
                                  ? () => _deleteCustomTheme(theme)
                                  : null,
                              child: ThemePreviewWidget(
                                theme: theme,
                                isSelected: isSelected,
                                isCurrent: isCurrent,
                                showDetails: true,
                              ),
                            );
                          },
                        ),
                ),

                // Apply button
                if (_selectedTheme != _currentTheme)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 8,
                          offset: const Offset(0, -2),
                        ),
                      ],
                    ),
                    child: SafeArea(
                      child: SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isApplying ? null : _applyTheme,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _selectedTheme?.primaryColor,
                            foregroundColor: Colors.white,
                          ),
                          child: _isApplying
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  'Apply ${_selectedTheme?.name} Theme',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final newTheme = await Navigator.push<ProfileTheme>(
            context,
            MaterialPageRoute(
              builder: (context) => const CustomThemeCreatorScreen(),
            ),
          );

          if (newTheme != null) {
            await _loadThemes();
            setState(() {
              _selectedTheme = newTheme;
              _filter = 'custom'; // Switch to custom tab to show new theme
            });
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Create Custom'),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _filter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() => _filter = value);
      },
      selectedColor: Theme.of(context).colorScheme.primaryContainer,
      checkmarkColor: Theme.of(context).colorScheme.onPrimaryContainer,
    );
  }
}
