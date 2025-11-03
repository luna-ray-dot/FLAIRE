import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/study_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/analytics_provider.dart';
import '../../services/chatgpt_service.dart';
import '../../config/environment_config.dart';
import '../../theme/app_theme.dart';
import '../../utils/theme_helper.dart';
import '../../config/responsive_typography.dart';

class TimetableGenerator extends StatefulWidget {
  const TimetableGenerator({super.key});

  @override
  State<TimetableGenerator> createState() => _TimetableGeneratorState();
}

class _TimetableGeneratorState extends State<TimetableGenerator> {
  final _formKey = GlobalKey<FormState>();

  String _learningStyle = 'visual';
  String _sessionLength = 'medium';
  String _breakFrequency = 'moderate';
  String _studyEnvironment = 'alone';
  List<String> _selectedSubjects = [];
  final Map<String, int> _availableHours = {
    'Monday': 2,
    'Tuesday': 2,
    'Wednesday': 2,
    'Thursday': 2,
    'Friday': 2,
    'Saturday': 4,
    'Sunday': 4,
  };

  bool _isGenerating = false;
  late ChatGPTService _chatGPTService;

  final List<String> _learningStyles = [
    'visual',
    'auditory',
    'kinesthetic',
    'reading',
  ];

  final List<String> _sessionLengths = [
    'short',
    'medium',
    'long',
  ];

  final List<String> _breakFrequencies = [
    'frequent',
    'moderate',
    'rare',
  ];

  final List<String> _studyEnvironments = [
    'alone',
    'group',
    'mixed',
  ];

  @override
  void initState() {
    super.initState();
    _chatGPTService = ChatGPTService(apiKey: EnvironmentConfig.openAIApiKey);
    _loadSubjects();
    _loadOnboardingPreferences();
  }

  /// Load onboarding preferences and pre-fill form
  Future<void> _loadOnboardingPreferences() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user != null) {
      try {
        // Fetch user preferences from Firestore
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(authProvider.user!.id)
            .get();

        if (userDoc.exists) {
          final data = userDoc.data();
          final onboardingAnswers =
              data?['onboardingAnswers'] as Map<String, dynamic>?;

          if (onboardingAnswers != null && mounted) {
            setState(() {
              // Map onboarding answers to timetable preferences

              // Learning style
              final learningStyleAnswer =
                  onboardingAnswers['learning_style'] as String?;
              if (learningStyleAnswer != null) {
                if (learningStyleAnswer.contains('reading')) {
                  _learningStyle = 'reading';
                } else if (learningStyleAnswer.contains('watching') ||
                    learningStyleAnswer.contains('visual')) {
                  _learningStyle = 'visual';
                } else if (learningStyleAnswer.contains('listening')) {
                  _learningStyle = 'auditory';
                } else if (learningStyleAnswer.contains('hands-on')) {
                  _learningStyle = 'kinesthetic';
                }
              }

              // Study duration (session length)
              final durationAnswer =
                  onboardingAnswers['study_duration'] as String?;
              if (durationAnswer != null) {
                if (durationAnswer.contains('15-30') ||
                    durationAnswer.contains('30-45')) {
                  _sessionLength = 'short';
                } else if (durationAnswer.contains('45-60') ||
                    durationAnswer.contains('1-2')) {
                  _sessionLength = 'medium';
                } else {
                  _sessionLength = 'long';
                }
              }

              // Study environment
              final environmentAnswer =
                  onboardingAnswers['study_environment'] as String?;
              if (environmentAnswer != null) {
                if (environmentAnswer.contains('library') ||
                    environmentAnswer.contains('quiet')) {
                  _studyEnvironment = 'alone';
                } else if (environmentAnswer.contains('coffee') ||
                    environmentAnswer.contains('public')) {
                  _studyEnvironment = 'group';
                } else {
                  _studyEnvironment = 'mixed';
                }
              }

              // Study time (available hours)
              final studyTimeAnswer =
                  onboardingAnswers['study_time'] as String?;
              if (studyTimeAnswer != null) {
                // Adjust available hours based on preferred time
                if (studyTimeAnswer.contains('Early morning')) {
                  // More hours in morning
                  _availableHours['Monday'] = 3;
                  _availableHours['Tuesday'] = 3;
                  _availableHours['Wednesday'] = 3;
                  _availableHours['Thursday'] = 3;
                  _availableHours['Friday'] = 3;
                } else if (studyTimeAnswer.contains('Evening') ||
                    studyTimeAnswer.contains('Night')) {
                  // More hours in evening/night
                  _availableHours['Monday'] = 3;
                  _availableHours['Tuesday'] = 3;
                  _availableHours['Wednesday'] = 3;
                  _availableHours['Thursday'] = 3;
                  _availableHours['Friday'] = 3;
                }
              }

              // Break frequency
              final difficultyAnswer =
                  onboardingAnswers['difficulty_preference'] as String?;
              if (difficultyAnswer != null) {
                if (difficultyAnswer.contains('easy concepts')) {
                  _breakFrequency = 'frequent';
                } else if (difficultyAnswer.contains('challenging')) {
                  _breakFrequency = 'rare';
                } else {
                  _breakFrequency = 'moderate';
                }
              }
            });
          }
        }
      } catch (e) {
        // Silently fail - user can still manually set preferences
        debugPrint('Error loading onboarding preferences: $e');
      }
    }
  }

  Future<void> _loadSubjects() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user != null) {
      final studyProvider = Provider.of<StudyProvider>(context, listen: false);
      await studyProvider.fetchSubjects(userId: authProvider.user!.id);
      // subjects is List<Subject>; preselect all names
      if (studyProvider.subjects.isNotEmpty) {
        setState(() {
          _selectedSubjects =
              studyProvider.subjects.map((s) => s.name).toList(growable: false);
        });
      }
    }
  }

  Future<void> _generateTimetable() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSubjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select at least one subject'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() => _isGenerating = true);

    try {
      final studyProvider = Provider.of<StudyProvider>(context, listen: false);
      final analyticsProvider =
          Provider.of<AnalyticsProvider>(context, listen: false);

      // Subjects are strings; filter by selected
      final subjects = studyProvider.subjects
          .where((s) => _selectedSubjects.contains(s.name))
          .map((s) => {'name': s.name})
          .toList();

      // Get peak study hours for performance-based optimization
      final peakHours = analyticsProvider.getPeakStudyHours();
      final topPeakHours = analyticsProvider.getTopPeakHours(count: 3);

      // Prepare studentProfile/preferences for ChatGPTService.generateTimetable
      final studentProfile = {
        'learningStyle': _learningStyle,
        'peakStudyHours': topPeakHours, // NEW: Performance-based optimization
        'performanceByHour': peakHours, // NEW: Detailed hourly performance
      };
      final preferences = {
        'sessionLength': _sessionLength,
        'breakFrequency': _breakFrequency,
        'studyEnvironment': _studyEnvironment,
        'availableHours': _availableHours,
        'optimizeForPerformance':
            true, // NEW: Enable performance-based scheduling
      };

      final timetable = await _chatGPTService.generateTimetable(
        studentProfile: studentProfile,
        subjects: subjects,
        preferences: preferences,
      );

      if (mounted) {
        Navigator.of(context).pop(timetable);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Timetable generated successfully!'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating timetable: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isGenerating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Timetable Generator',
          style: ResponsiveTypography.headline2(context),
        ),
        leading: IconButton(
          icon: Icon(Icons.close, color: context.overlayIconColor),
          onPressed: () => Navigator.of(context).pop(),
        ),
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        backgroundColor: AppTheme.primaryColor,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              AppTheme.gradientText(
                'Customize Your Timetable',
                style: ResponsiveTypography.headline3(context).copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tell us about your learning preferences to create the perfect study schedule',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                    ),
              ),

              const SizedBox(height: 32),

              // Learning Style
              DropdownButtonFormField<String>(
                initialValue: _learningStyle,
                decoration: const InputDecoration(
                  labelText: 'Learning Style',
                  prefixIcon: Icon(Icons.psychology),
                ),
                items: _learningStyles.map((style) {
                  return DropdownMenuItem(
                    value: style,
                    child: Text(style.toUpperCase()),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _learningStyle = value ?? 'visual';
                  });
                },
              ),

              const SizedBox(height: 16),

              // Session Length
              DropdownButtonFormField<String>(
                initialValue: _sessionLength,
                decoration: const InputDecoration(
                  labelText: 'Preferred Session Length',
                  prefixIcon: Icon(Icons.timer),
                ),
                items: _sessionLengths.map((length) {
                  return DropdownMenuItem(
                    value: length,
                    child: Text(_getSessionLengthText(length)),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _sessionLength = value ?? 'medium';
                  });
                },
              ),

              const SizedBox(height: 16),

              // Break Frequency
              DropdownButtonFormField<String>(
                initialValue: _breakFrequency,
                decoration: const InputDecoration(
                  labelText: 'Break Frequency',
                  prefixIcon: Icon(Icons.pause),
                ),
                items: _breakFrequencies.map((frequency) {
                  return DropdownMenuItem(
                    value: frequency,
                    child: Text(_getBreakFrequencyText(frequency)),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _breakFrequency = value ?? 'moderate';
                  });
                },
              ),

              const SizedBox(height: 16),

              // Study Environment
              DropdownButtonFormField<String>(
                initialValue: _studyEnvironment,
                decoration: const InputDecoration(
                  labelText: 'Study Environment',
                  prefixIcon: Icon(Icons.location_on),
                ),
                items: _studyEnvironments.map((environment) {
                  return DropdownMenuItem(
                    value: environment,
                    child: Text(_getStudyEnvironmentText(environment)),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _studyEnvironment = value ?? 'alone';
                  });
                },
              ),

              const SizedBox(height: 24),

              // Subject Selection
              AppTheme.gradientText(
                'Select Subjects',
                style: Theme.of(context).textTheme.titleLarge!.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 12),
              Consumer<StudyProvider>(
                builder: (context, studyProvider, child) {
                  if (studyProvider.subjects.isEmpty) {
                    return const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text(
                            'No subjects available. Create a subject first.'),
                      ),
                    );
                  }

                  return Column(
                    children: studyProvider.subjects.map((subject) {
                      final isSelected =
                          _selectedSubjects.contains(subject.name);

                      return CheckboxListTile(
                        title: Text(subject.name),
                        value: isSelected,
                        onChanged: (value) {
                          setState(() {
                            if (value ?? false) {
                              _selectedSubjects.add(subject.name);
                            } else {
                              _selectedSubjects.remove(subject.name);
                            }
                          });
                        },
                      );
                    }).toList(),
                  );
                },
              ),

              const SizedBox(height: 24),

              // Available Hours
              AppTheme.gradientText(
                'Available Study Hours',
                style: Theme.of(context).textTheme.titleLarge!.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 12),
              ..._availableHours.entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 80,
                        child: Text(
                          entry.key,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w500,
                                  ),
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          value: entry.value.toDouble(),
                          min: 0,
                          max: 8,
                          divisions: 8,
                          label: '${entry.value} hours',
                          onChanged: (value) {
                            setState(() {
                              _availableHours[entry.key] = value.round();
                            });
                          },
                        ),
                      ),
                      SizedBox(
                        width: 40,
                        child: Text(
                          '${entry.value}h',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        ),
                      ),
                    ],
                  ),
                );
              }),

              const SizedBox(height: 32),

              // Generate Button
              ElevatedButton(
                onPressed: _isGenerating ? null : _generateTimetable,
                child: _isGenerating
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                              context.onPrimaryColor),
                        ),
                      )
                    : const Text('Generate Timetable'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getSessionLengthText(String length) {
    switch (length) {
      case 'short':
        return 'Short (15-30 minutes)';
      case 'medium':
        return 'Medium (30-60 minutes)';
      case 'long':
        return 'Long (60+ minutes)';
      default:
        return length;
    }
  }

  String _getBreakFrequencyText(String frequency) {
    switch (frequency) {
      case 'frequent':
        return 'Frequent (every 15-20 minutes)';
      case 'moderate':
        return 'Moderate (every 30-45 minutes)';
      case 'rare':
        return 'Rare (every 60+ minutes)';
      default:
        return frequency;
    }
  }

  String _getStudyEnvironmentText(String environment) {
    switch (environment) {
      case 'alone':
        return 'Alone (quiet, focused)';
      case 'group':
        return 'Group (collaborative)';
      case 'mixed':
        return 'Mixed (both alone and group)';
      default:
        return environment;
    }
  }

  // Subject color was removed since subjects are just strings now.
}
