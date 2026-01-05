// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:provider/provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../theme/app_theme.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../utils/theme_helper.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../utils/logger.dart';
import '../../widgets/universal/gradient_scaffold.dart';

class StudyPreferencesScreen extends StatefulWidget {
  const StudyPreferencesScreen({super.key});

  @override
  State<StudyPreferencesScreen> createState() => _StudyPreferencesScreenState();
}

class _StudyPreferencesScreenState extends State<StudyPreferencesScreen> {
  bool _isLoading = false;
  bool _isSaving = false;

  // Study Preferences
  String _learningStyle = 'visual';
  String _difficultyLevel = 'medium';
  int _sessionDuration = 25;
  int _breakDuration = 5;
  bool _enableSpacedRepetition = true;
  bool _enableAdaptiveLearning = true;
  bool _enableSoundEffects = true;
  bool _enableHapticFeedback = true;
  bool _enableDarkMode = false;
  String _language = 'en';
  String _timezone = 'UTC';
  List<String> _preferredSubjects = [];
  List<String> _studyGoals = [];
  int _dailyGoal = 30; // minutes
  bool _enableNotifications = true;
  bool _enableStudyReminders = true;
  String _reminderTime = '19:00';
  bool _enableProgressTracking = true;
  bool _enableAnalytics = true;

  final List<String> _learningStyles = [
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

  // Languages list omitted to reduce unused fields in this screen.

  final List<String> _subjects = [
    'Mathematics',
    'Physics',
    'Chemistry',
    'Biology',
    'History',
    'Geography',
    'Literature',
    'Computer Science',
    'Economics',
    'Psychology',
    'Art',
    'Music',
    'Philosophy',
    'Languages',
    'Medicine',
    'Engineering',
    'Business',
    'Law',
  ];

  final List<String> _goals = [
    'exam_preparation',
    'skill_building',
    'career_development',
    'personal_interest',
    'certification',
    'research',
    'teaching',
    'competition',
  ];

  @override
  void initState() {
    super.initState();
    _loadStudyPreferences();
  }

  Future<void> _loadStudyPreferences() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      final doc = await FirebaseFirestore.instance
          .collection('user_preferences')
          .doc(authProvider.user!.id)
          .get();

      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _learningStyle = data['learningStyle'] ?? 'visual';
          _difficultyLevel = data['difficultyLevel'] ?? 'medium';
          _sessionDuration = data['sessionDuration'] ?? 25;
          _breakDuration = data['breakDuration'] ?? 5;
          _enableSpacedRepetition = data['enableSpacedRepetition'] ?? true;
          _enableAdaptiveLearning = data['enableAdaptiveLearning'] ?? true;
          _enableSoundEffects = data['enableSoundEffects'] ?? true;
          _enableHapticFeedback = data['enableHapticFeedback'] ?? true;
          _enableDarkMode = data['enableDarkMode'] ?? false;
          _language = data['language'] ?? 'en';
          _timezone = data['timezone'] ?? 'UTC';
          _preferredSubjects =
              List<String>.from(data['preferredSubjects'] ?? []);
          _studyGoals = List<String>.from(data['studyGoals'] ?? []);
          _dailyGoal = data['dailyGoal'] ?? 30;
          _enableNotifications = data['enableNotifications'] ?? true;
          _enableStudyReminders = data['enableStudyReminders'] ?? true;
          _reminderTime = data['reminderTime'] ?? '19:00';
          _enableProgressTracking = data['enableProgressTracking'] ?? true;
          _enableAnalytics = data['enableAnalytics'] ?? true;
        });
      }
    } catch (e) {
      Logger.error('Error loading study preferences: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading preferences: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveStudyPreferences() async {
    setState(() => _isSaving = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) return;

      await FirebaseFirestore.instance
          .collection('user_preferences')
          .doc(authProvider.user!.id)
          .set({
        'learningStyle': _learningStyle,
        'difficultyLevel': _difficultyLevel,
        'sessionDuration': _sessionDuration,
        'breakDuration': _breakDuration,
        'enableSpacedRepetition': _enableSpacedRepetition,
        'enableAdaptiveLearning': _enableAdaptiveLearning,
        'enableSoundEffects': _enableSoundEffects,
        'enableHapticFeedback': _enableHapticFeedback,
        'enableDarkMode': _enableDarkMode,
        'language': _language,
        'timezone': _timezone,
        'preferredSubjects': _preferredSubjects,
        'studyGoals': _studyGoals,
        'dailyGoal': _dailyGoal,
        'enableNotifications': _enableNotifications,
        'enableStudyReminders': _enableStudyReminders,
        'reminderTime': _reminderTime,
        'enableProgressTracking': _enableProgressTracking,
        'enableAnalytics': _enableAnalytics,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Study preferences saved successfully!')),
        );
      }
    } catch (e) {
      Logger.error('Error saving study preferences: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving preferences: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return GradientScaffold(
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Study Preferences',
          style: ResponsiveTypography.headline1(context),
        ),
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              onPressed: _saveStudyPreferences,
              child: const Text('Save'),
            ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Learning Style
                    _buildSectionCard(
                      title: 'Learning Style',
                      children: [
                        _buildDropdownField(
                          label: 'Preferred Learning Style',
                          value: _learningStyle,
                          items: _learningStyles,
                          onChanged: (value) =>
                              setState(() => _learningStyle = value!),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Difficulty & Goals
                    _buildSectionCard(
                      title: 'Difficulty & Goals',
                      children: [
                        _buildDropdownField(
                          label: 'Difficulty Level',
                          value: _difficultyLevel,
                          items: _difficultyLevels,
                          onChanged: (value) =>
                              setState(() => _difficultyLevel = value!),
                        ),
                        const SizedBox(height: 16),
                        _buildSliderField(
                          label: 'Daily Study Goal',
                          value: _dailyGoal.toDouble(),
                          min: 15,
                          max: 180,
                          divisions: 11,
                          suffix: 'minutes',
                          onChanged: (value) =>
                              setState(() => _dailyGoal = value.round()),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Session Settings
                    _buildSectionCard(
                      title: 'Session Settings',
                      children: [
                        _buildSliderField(
                          label: 'Session Duration',
                          value: _sessionDuration.toDouble(),
                          min: 15,
                          max: 60,
                          divisions: 9,
                          suffix: 'minutes',
                          onChanged: (value) =>
                              setState(() => _sessionDuration = value.round()),
                        ),
                        const SizedBox(height: 16),
                        _buildSliderField(
                          label: 'Break Duration',
                          value: _breakDuration.toDouble(),
                          min: 2,
                          max: 15,
                          divisions: 13,
                          suffix: 'minutes',
                          onChanged: (value) =>
                              setState(() => _breakDuration = value.round()),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Learning Features
                    _buildSectionCard(
                      title: 'Learning Features',
                      children: [
                        _buildSwitchField(
                          label: 'Spaced Repetition',
                          subtitle: 'Automatically schedule review sessions',
                          value: _enableSpacedRepetition,
                          onChanged: (value) =>
                              setState(() => _enableSpacedRepetition = value),
                        ),
                        _buildSwitchField(
                          label: 'Adaptive Learning',
                          subtitle:
                              'AI adjusts difficulty based on performance',
                          value: _enableAdaptiveLearning,
                          onChanged: (value) =>
                              setState(() => _enableAdaptiveLearning = value),
                        ),
                        _buildSwitchField(
                          label: 'Progress Tracking',
                          subtitle:
                              'Track your learning progress and statistics',
                          value: _enableProgressTracking,
                          onChanged: (value) =>
                              setState(() => _enableProgressTracking = value),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Interface Settings
                    _buildSectionCard(
                      title: 'Interface Settings',
                      children: [
                        _buildSwitchField(
                          label: 'Sound Effects',
                          subtitle: 'Play sounds for interactions',
                          value: _enableSoundEffects,
                          onChanged: (value) =>
                              setState(() => _enableSoundEffects = value),
                        ),
                        _buildSwitchField(
                          label: 'Haptic Feedback',
                          subtitle: 'Vibrate on interactions',
                          value: _enableHapticFeedback,
                          onChanged: (value) =>
                              setState(() => _enableHapticFeedback = value),
                        ),
                        _buildSwitchField(
                          label: 'Dark Mode',
                          subtitle: 'Use dark theme for better night study',
                          value: _enableDarkMode,
                          onChanged: (value) =>
                              setState(() => _enableDarkMode = value),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Notifications
                    _buildSectionCard(
                      title: 'Notifications',
                      children: [
                        _buildSwitchField(
                          label: 'Enable Notifications',
                          subtitle: 'Receive study reminders and updates',
                          value: _enableNotifications,
                          onChanged: (value) =>
                              setState(() => _enableNotifications = value),
                        ),
                        _buildSwitchField(
                          label: 'Study Reminders',
                          subtitle:
                              'Get reminded to study at your preferred time',
                          value: _enableStudyReminders,
                          onChanged: (value) =>
                              setState(() => _enableStudyReminders = value),
                        ),
                        if (_enableStudyReminders) ...[
                          const SizedBox(height: 16),
                          _buildTimeField(
                            label: 'Reminder Time',
                            value: _reminderTime,
                            onChanged: (value) =>
                                setState(() => _reminderTime = value),
                          ),
                        ],
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Subjects & Goals
                    _buildSectionCard(
                      title: 'Subjects & Goals',
                      children: [
                        _buildMultiSelectField(
                          label: 'Preferred Subjects',
                          items: _subjects,
                          selectedItems: _preferredSubjects,
                          onChanged: (items) =>
                              setState(() => _preferredSubjects = items),
                        ),
                        const SizedBox(height: 16),
                        _buildMultiSelectField(
                          label: 'Study Goals',
                          items: _goals,
                          selectedItems: _studyGoals,
                          onChanged: (items) =>
                              setState(() => _studyGoals = items),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Privacy & Analytics
                    _buildSectionCard(
                      title: 'Privacy & Analytics',
                      children: [
                        _buildSwitchField(
                          label: 'Analytics',
                          subtitle:
                              'Help improve the app by sharing usage data',
                          value: _enableAnalytics,
                          onChanged: (value) =>
                              setState(() => _enableAnalytics = value),
                        ),
                      ],
                    ),

                    const SizedBox(height: 32),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          items: items.map((item) {
            return DropdownMenuItem(
              value: item,
              child: Text(item.toUpperCase()),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildSliderField({
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String suffix,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
            Text(
              '${value.round()} $suffix',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
            ),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildSwitchField({
    required String label,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      title: Text(label),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
      contentPadding: EdgeInsets.zero,
    );
  }

  Widget _buildTimeField({
    required String label,
    required String value,
    required ValueChanged<String> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: TimeOfDay(
                hour: int.parse(value.split(':')[0]),
                minute: int.parse(value.split(':')[1]),
              ),
            );
            if (picked != null) {
              onChanged(
                  '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            decoration: BoxDecoration(
              border: Border.all(color: context.dividerColor),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(value),
                const Icon(Icons.access_time),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMultiSelectField({
    required String label,
    required List<String> items,
    required List<String> selectedItems,
    required ValueChanged<List<String>> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((item) {
            final isSelected = selectedItems.contains(item);
            return FilterChip(
              label: Text(item),
              selected: isSelected,
              onSelected: (selected) {
                final newItems = List<String>.from(selectedItems);
                if (selected) {
                  newItems.add(item);
                } else {
                  newItems.remove(item);
                }
                onChanged(newItems);
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}
