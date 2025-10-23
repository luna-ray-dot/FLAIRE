// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../providers/auth_provider.dart';
import '../../utils/logger.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class AdaptiveSettingsScreen extends StatefulWidget {
  const AdaptiveSettingsScreen({super.key});

  @override
  State<AdaptiveSettingsScreen> createState() => _AdaptiveSettingsScreenState();
}

class _AdaptiveSettingsScreenState extends State<AdaptiveSettingsScreen> {
  bool _isLoading = false;
  bool _isSaving = false;

  // Adaptive Learning Settings
  String _learningStyle = 'adaptive';
  String _difficultyLevel = 'medium';
  int _sessionDuration = 25;
  int _breakDuration = 5;
  bool _enableSpacedRepetition = true;
  bool _enableAdaptiveDifficulty = true;
  bool _enableProgressTracking = true;
  bool _enableAnalytics = true;
  bool _enableNotifications = true;
  String _preferredTime = 'morning';
  int _dailyGoal = 30; // minutes
  bool _enableReminders = true;
  String _reminderTime = '19:00';

  final List<String> _learningStyles = [
    'adaptive',
    'visual',
    'auditory',
    'kinesthetic',
    'reading',
    'mixed',
  ];

  final List<String> _difficultyLevels = [
    'beginner',
    'intermediate',
    'advanced',
    'expert',
  ];

  final List<String> _preferredTimes = [
    'morning',
    'afternoon',
    'evening',
    'night',
  ];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      final doc = await FirebaseFirestore.instance
          .collection('adaptive_learning_settings')
          .doc(authProvider.user!.id)
          .get();

      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _learningStyle = data['learningStyle'] ?? 'adaptive';
          _difficultyLevel = data['difficultyLevel'] ?? 'medium';
          _sessionDuration = data['sessionDuration'] ?? 25;
          _breakDuration = data['breakDuration'] ?? 5;
          _enableSpacedRepetition = data['enableSpacedRepetition'] ?? true;
          _enableAdaptiveDifficulty = data['enableAdaptiveDifficulty'] ?? true;
          _enableProgressTracking = data['enableProgressTracking'] ?? true;
          _enableAnalytics = data['enableAnalytics'] ?? true;
          _enableNotifications = data['enableNotifications'] ?? true;
          _preferredTime = data['preferredTime'] ?? 'morning';
          _dailyGoal = data['dailyGoal'] ?? 30;
          _enableReminders = data['enableReminders'] ?? true;
          _reminderTime = data['reminderTime'] ?? '19:00';
        });
      }
    } catch (e) {
      Logger.error('Error loading adaptive learning settings: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _isSaving = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      await FirebaseFirestore.instance
          .collection('adaptive_learning_settings')
          .doc(authProvider.user!.id)
          .set({
        'learningStyle': _learningStyle,
        'difficultyLevel': _difficultyLevel,
        'sessionDuration': _sessionDuration,
        'breakDuration': _breakDuration,
        'enableSpacedRepetition': _enableSpacedRepetition,
        'enableAdaptiveDifficulty': _enableAdaptiveDifficulty,
        'enableProgressTracking': _enableProgressTracking,
        'enableAnalytics': _enableAnalytics,
        'enableNotifications': _enableNotifications,
        'preferredTime': _preferredTime,
        'dailyGoal': _dailyGoal,
        'enableReminders': _enableReminders,
        'reminderTime': _reminderTime,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Also save to SharedPreferences for quick access
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('adaptive_learning_style', _learningStyle);
      await prefs.setString('adaptive_difficulty_level', _difficultyLevel);
      await prefs.setInt('adaptive_session_duration', _sessionDuration);
      await prefs.setInt('adaptive_break_duration', _breakDuration);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Settings saved successfully')),
        );
      }
    } catch (e) {
      Logger.error('Error saving adaptive learning settings: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving settings: ${e.toString()}')),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Adaptive Learning Settings',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              onPressed: _saveSettings,
              child: const Text('Save'),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Learning Style
                  AnimatedCard(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Learning Style',
                              style: ResponsiveTypography.headline2(context)
                                  .copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              initialValue: _learningStyle,
                              decoration: const InputDecoration(
                                labelText: 'Preferred Learning Style',
                                border: OutlineInputBorder(),
                              ),
                              items: _learningStyles.map((style) {
                                return DropdownMenuItem(
                                  value: style,
                                  child: Text(style.toUpperCase()),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  _learningStyle = value!;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Difficulty & Session Settings
                  AnimatedCard(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Difficulty & Sessions',
                              style: ResponsiveTypography.headline2(context)
                                  .copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              initialValue: _difficultyLevel,
                              decoration: const InputDecoration(
                                labelText: 'Difficulty Level',
                                border: OutlineInputBorder(),
                              ),
                              items: _difficultyLevels.map((level) {
                                return DropdownMenuItem(
                                  value: level,
                                  child: Text(level.toUpperCase()),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  _difficultyLevel = value!;
                                });
                              },
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    initialValue: _sessionDuration.toString(),
                                    decoration: const InputDecoration(
                                      labelText: 'Session Duration (minutes)',
                                      border: OutlineInputBorder(),
                                    ),
                                    keyboardType: TextInputType.number,
                                    onChanged: (value) {
                                      setState(() {
                                        _sessionDuration =
                                            int.tryParse(value) ?? 25;
                                      });
                                    },
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: TextFormField(
                                    initialValue: _breakDuration.toString(),
                                    decoration: const InputDecoration(
                                      labelText: 'Break Duration (minutes)',
                                      border: OutlineInputBorder(),
                                    ),
                                    keyboardType: TextInputType.number,
                                    onChanged: (value) {
                                      setState(() {
                                        _breakDuration =
                                            int.tryParse(value) ?? 5;
                                      });
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Features
                  AnimatedCard(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Features',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 16),
                            SwitchListTile(
                              title: const Text('Spaced Repetition'),
                              subtitle: const Text(
                                  'Optimize learning with spaced repetition'),
                              value: _enableSpacedRepetition,
                              onChanged: (value) {
                                setState(() {
                                  _enableSpacedRepetition = value;
                                });
                              },
                            ),
                            SwitchListTile(
                              title: const Text('Adaptive Difficulty'),
                              subtitle: const Text(
                                  'Automatically adjust difficulty based on performance'),
                              value: _enableAdaptiveDifficulty,
                              onChanged: (value) {
                                setState(() {
                                  _enableAdaptiveDifficulty = value;
                                });
                              },
                            ),
                            SwitchListTile(
                              title: const Text('Progress Tracking'),
                              subtitle:
                                  const Text('Track your learning progress'),
                              value: _enableProgressTracking,
                              onChanged: (value) {
                                setState(() {
                                  _enableProgressTracking = value;
                                });
                              },
                            ),
                            SwitchListTile(
                              title: const Text('Analytics'),
                              subtitle: const Text('Enable learning analytics'),
                              value: _enableAnalytics,
                              onChanged: (value) {
                                setState(() {
                                  _enableAnalytics = value;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Notifications & Goals
                  AnimatedCard(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Notifications & Goals',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 16),
                            SwitchListTile(
                              title: const Text('Enable Notifications'),
                              subtitle: const Text(
                                  'Receive study reminders and updates'),
                              value: _enableNotifications,
                              onChanged: (value) {
                                setState(() {
                                  _enableNotifications = value;
                                });
                              },
                            ),
                            if (_enableNotifications) ...[
                              SwitchListTile(
                                title: const Text('Study Reminders'),
                                subtitle: const Text('Get reminded to study'),
                                value: _enableReminders,
                                onChanged: (value) {
                                  setState(() {
                                    _enableReminders = value;
                                  });
                                },
                              ),
                              if (_enableReminders)
                                ListTile(
                                  title: const Text('Reminder Time'),
                                  subtitle: Text(_reminderTime),
                                  trailing: const Icon(Icons.access_time),
                                  onTap: _selectReminderTime,
                                ),
                            ],
                            const SizedBox(height: 16),
                            TextFormField(
                              initialValue: _dailyGoal.toString(),
                              decoration: const InputDecoration(
                                labelText: 'Daily Study Goal (minutes)',
                                border: OutlineInputBorder(),
                              ),
                              keyboardType: TextInputType.number,
                              onChanged: (value) {
                                setState(() {
                                  _dailyGoal = int.tryParse(value) ?? 30;
                                });
                              },
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              initialValue: _preferredTime,
                              decoration: const InputDecoration(
                                labelText: 'Preferred Study Time',
                                border: OutlineInputBorder(),
                              ),
                              items: _preferredTimes.map((time) {
                                return DropdownMenuItem(
                                  value: time,
                                  child: Text(time.toUpperCase()),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  _preferredTime = value!;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveSettings,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Save Settings'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Future<void> _selectReminderTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.parse(_reminderTime.split(':')[0]),
        minute: int.parse(_reminderTime.split(':')[1]),
      ),
    );

    if (picked != null) {
      setState(() {
        _reminderTime =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }
}
