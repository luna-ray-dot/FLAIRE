import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../providers/study_provider.dart';
import '../../models/subject.dart';
import '../../models/study_plan.dart';
import '../../models/study_plan_schedule_entry.dart';
import '../../widgets/animations/animated_card.dart';
// duplicate import removed
import '../../utils/logger.dart';
import '../../widgets/ui/glass_card.dart';

class StudyPlanBuilderScreen extends StatefulWidget {
  const StudyPlanBuilderScreen({super.key});

  @override
  State<StudyPlanBuilderScreen> createState() => _StudyPlanBuilderScreenState();
}

class _StudyPlanBuilderScreenState extends State<StudyPlanBuilderScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  // Use app-level StudyProvider via context

  // Form controllers
  final _planNameController = TextEditingController();
  final _descriptionController = TextEditingController();

  // Plan settings
  int _studyDuration = 60; // minutes per day
  int _sessionLength = 25; // minutes per session
  int _breakLength = 5; // minutes between sessions
  String _difficulty = 'medium';
  final List<String> _selectedSubjects = [];
  final List<String> _studyGoals = [];
  String _learningStyle = 'mixed';
  bool _includeWeekends = true;
  bool _adaptiveDifficulty = true;
  bool _spacedRepetition = true;

  // Subjects come from StudyProvider.subjects (List<Subject>)

  final List<String> _difficulties = ['easy', 'medium', 'hard'];
  final List<String> _learningStyles = [
    'visual',
    'auditory',
    'kinesthetic',
    'mixed'
  ];
  final List<String> _goalOptions = [
    'Improve grades',
    'Prepare for exams',
    'Learn new concepts',
    'Review material',
    'Build confidence',
    'Increase speed',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadSubjects();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _planNameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadSubjects() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user != null) {
      await Provider.of<StudyProvider>(context, listen: false)
          .fetchSubjects(userId: authProvider.user!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Study Plan Builder',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.info), text: 'Basic Info'),
            Tab(icon: Icon(Icons.settings), text: 'Settings'),
            Tab(icon: Icon(Icons.school), text: 'Subjects'),
            Tab(icon: Icon(Icons.preview), text: 'Preview'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _createStudyPlan,
            child: const Text('Create Plan'),
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildBasicInfoTab(),
            _buildSettingsTab(),
            _buildSubjectsTab(),
            _buildPreviewTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildBasicInfoTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          AnimatedListCard(
            index: 0,
            child: _buildBasicInfoCard(),
          ),
          const SizedBox(height: 16),
          AnimatedListCard(
            index: 1,
            child: _buildGoalsCard(),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          AnimatedListCard(
            index: 0,
            child: _buildTimeSettingsCard(),
          ),
          const SizedBox(height: 16),
          AnimatedListCard(
            index: 1,
            child: _buildLearningSettingsCard(),
          ),
          const SizedBox(height: 16),
          AnimatedListCard(
            index: 2,
            child: _buildAdvancedSettingsCard(),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectsTab() {
    return Consumer<StudyProvider>(
      builder: (context, studyProvider, child) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              AnimatedListCard(
                index: 0,
                child: _buildSubjectSelectionCard(
                  studyProvider.subjects,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPreviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          AnimatedListCard(
            index: 0,
            child: _buildPlanSummaryCard(),
          ),
          const SizedBox(height: 16),
          AnimatedListCard(
            index: 1,
            child: _buildSchedulePreviewCard(),
          ),
        ],
      ),
    );
  }

  Widget _buildBasicInfoCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Basic Information',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _planNameController,
              decoration: const InputDecoration(
                labelText: 'Plan Name',
                hintText: 'Enter your study plan name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.title),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description (Optional)',
                hintText: 'Describe your study plan',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description),
              ),
              maxLines: 3,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Study Goals',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              'Select your study goals:',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _goalOptions.map((goal) {
                final isSelected = _studyGoals.contains(goal);
                return FilterChip(
                  label: Text(goal),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _studyGoals.add(goal);
                      } else {
                        _studyGoals.remove(goal);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeSettingsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Time Settings',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),

            // Daily Study Duration
            Text('Daily Study Duration: $_studyDuration minutes'),
            Slider(
              value: _studyDuration.toDouble(),
              min: 30,
              max: 300,
              divisions: 27,
              onChanged: (value) {
                setState(() {
                  _studyDuration = value.round();
                });
              },
            ),

            const SizedBox(height: 16),

            // Session Length
            Text('Session Length: $_sessionLength minutes'),
            Slider(
              value: _sessionLength.toDouble(),
              min: 15,
              max: 90,
              divisions: 15,
              onChanged: (value) {
                setState(() {
                  _sessionLength = value.round();
                });
              },
            ),

            const SizedBox(height: 16),

            // Break Length
            Text('Break Length: $_breakLength minutes'),
            Slider(
              value: _breakLength.toDouble(),
              min: 2,
              max: 30,
              divisions: 14,
              onChanged: (value) {
                setState(() {
                  _breakLength = value.round();
                });
              },
            ),

            const SizedBox(height: 16),

            // Weekend Study
            SwitchListTile(
              title: const Text('Include Weekends'),
              subtitle: const Text('Study on weekends'),
              value: _includeWeekends,
              onChanged: (value) {
                setState(() {
                  _includeWeekends = value;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLearningSettingsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Learning Settings',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),

            // Difficulty Level
            Text(
              'Difficulty Level',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _difficulties.map((difficulty) {
                final isSelected = _difficulty == difficulty;
                return FilterChip(
                  label: Text(difficulty.toUpperCase()),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      _difficulty = difficulty;
                    });
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 16),

            // Learning Style
            Text(
              'Learning Style',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _learningStyles.map((style) {
                final isSelected = _learningStyle == style;
                return FilterChip(
                  label: Text(style.toUpperCase()),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      _learningStyle = style;
                    });
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdvancedSettingsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Advanced Settings',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Adaptive Difficulty'),
              subtitle: const Text(
                  'Automatically adjust difficulty based on performance'),
              value: _adaptiveDifficulty,
              onChanged: (value) {
                setState(() {
                  _adaptiveDifficulty = value;
                });
              },
            ),
            SwitchListTile(
              title: const Text('Spaced Repetition'),
              subtitle:
                  const Text('Use spaced repetition for better retention'),
              value: _spacedRepetition,
              onChanged: (value) {
                setState(() {
                  _spacedRepetition = value;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectSelectionCard(List<Subject> subjects) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Subjects',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              'Choose the subjects you want to include in your study plan:',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: subjects.map((subject) {
                final isSelected = _selectedSubjects.contains(subject.name);
                return FilterChip(
                  label: Text(subject.name),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedSubjects.add(subject.name);
                      } else {
                        _selectedSubjects.remove(subject.name);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanSummaryCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Plan Summary',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildSummaryItem(
                'Plan Name',
                _planNameController.text.isEmpty
                    ? 'Untitled Plan'
                    : _planNameController.text),
            _buildSummaryItem('Daily Duration', '$_studyDuration minutes'),
            _buildSummaryItem('Session Length', '$_sessionLength minutes'),
            _buildSummaryItem('Break Length', '$_breakLength minutes'),
            _buildSummaryItem('Difficulty', _difficulty.toUpperCase()),
            _buildSummaryItem('Learning Style', _learningStyle.toUpperCase()),
            _buildSummaryItem(
                'Subjects', '${_selectedSubjects.length} selected'),
            _buildSummaryItem('Goals', '${_studyGoals.length} selected'),
            _buildSummaryItem(
                'Weekends', _includeWeekends ? 'Included' : 'Excluded'),
            _buildSummaryItem('Adaptive Difficulty',
                _adaptiveDifficulty ? 'Enabled' : 'Disabled'),
            _buildSummaryItem('Spaced Repetition',
                _spacedRepetition ? 'Enabled' : 'Disabled'),
          ],
        ),
      ),
    );
  }

  Widget _buildSchedulePreviewCard() {
    final preview = _generatePreviewSchedule();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Schedule Preview',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              'Based on your inputs, here\'s a draft weekly plan:',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            ...preview.entries.map((e) {
              final day = e.key;
              final slots = e.value;
              if (slots.isEmpty) {
                return _buildScheduleItem(day, '—');
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    day,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  ...slots.map((s) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(s),
                      )),
                  const SizedBox(height: 8),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleItem(String day, String time) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              day,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Text(time),
        ],
      ),
    );
  }

  Map<String, List<String>> _generatePreviewSchedule() {
    // Simple even distribution across selected days/subjects
    final days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      if (_includeWeekends) 'Saturday',
      if (_includeWeekends) 'Sunday',
    ];

    final sessionsPerDay =
        (_studyDuration / _sessionLength).floor().clamp(1, 12);
    final subjects =
        _selectedSubjects.isEmpty ? ['General'] : _selectedSubjects;

    int subjectIndex = 0;
    final startBaseMinutes = 9 * 60; // 9:00 AM
    final Map<String, List<String>> map = {for (var d in days) d: <String>[]};

    for (final d in days) {
      int cursor = startBaseMinutes;
      for (int i = 0; i < sessionsPerDay; i++) {
        final subject = subjects[subjectIndex % subjects.length];
        final start = _formatTime(cursor);
        final end = _formatTime(cursor + _sessionLength);
        map[d]!.add('$start - $end • $subject');
        cursor += _sessionLength + _breakLength;
        subjectIndex++;
      }
    }
    return map;
  }

  String _formatTime(int minutes) {
    final h = (minutes ~/ 60) % 24;
    final m = minutes % 60;
    final suffix = h >= 12 ? 'PM' : 'AM';
    final displayH = ((h + 11) % 12) + 1;
    final mm = m.toString().padLeft(2, '0');
    return '$displayH:$mm $suffix';
  }

  Future<void> _createStudyPlan() async {
    if (_planNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a plan name'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedSubjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one subject'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user == null) {
        throw Exception('User not authenticated');
      }

      // Create typed study plan
      final plan = StudyPlan(
        id: '',
        userId: authProvider.user!.id,
        name: _planNameController.text,
        description: _descriptionController.text.isEmpty
            ? null
            : _descriptionController.text,
        studyDuration: _studyDuration,
        sessionLength: _sessionLength,
        breakLength: _breakLength,
        difficulty: _difficulty,
        learningStyle: _learningStyle,
        subjects: List<String>.from(_selectedSubjects),
        goals: List<String>.from(_studyGoals),
        includeWeekends: _includeWeekends,
        adaptiveDifficulty: _adaptiveDifficulty,
        spacedRepetition: _spacedRepetition,
        createdAt: DateTime.now(),
        isActive: true,
      );

      // Save to Firestore
      final planRef = await FirebaseFirestore.instance
          .collection('study_plans')
          .add(plan.toFirestore());

      // Persist generated schedule entries
      final preview = _generatePreviewSchedule();
      final batch = FirebaseFirestore.instance.batch();
      for (final entry in _flattenPreviewToEntries(planRef.id, preview)) {
        final docRef = planRef.collection('schedule').doc();
        batch.set(docRef, entry.toFirestore());
      }
      await batch.commit();

      Logger.info('Study plan created: ${plan.name}');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Study plan "${plan.name}" created successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.of(context).pop();
      }
    } catch (e) {
      Logger.error('Error creating study plan: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating study plan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Convert preview lines to typed entries for persistence
  List<StudyPlanScheduleEntry> _flattenPreviewToEntries(
      String planId, Map<String, List<String>> preview) {
    final List<StudyPlanScheduleEntry> entries = [];
    int dayIndex(String day) {
      const order = [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ];
      final idx = order.indexOf(day);
      return idx == -1 ? 1 : (idx + 1);
    }

    for (final d in preview.entries) {
      for (final line in d.value) {
        // format: "HH:MM AM/PM - HH:MM AM/PM • Subject"
        final parts = line.split('•');
        if (parts.length != 2) continue;
        final timeRange = parts[0].trim();
        final subject = parts[1].trim();
        final times = timeRange.split('-');
        if (times.length != 2) continue;
        final start = times[0].trim();
        final end = times[1].trim();
        final startMin = _parseTimeToMinutes(start);
        final endMin = _parseTimeToMinutes(end);
        final duration = (endMin - startMin).clamp(0, 24 * 60);

        entries.add(StudyPlanScheduleEntry(
          id: '',
          planId: planId,
          dayOfWeek: dayIndex(d.key),
          startTimeMinutes: startMin,
          durationMinutes: duration,
          subjectName: subject,
          topic: null,
          createdAt: DateTime.now(),
        ));
      }
    }
    return entries;
  }

  int _parseTimeToMinutes(String input) {
    // expects: "H:MM AM|PM"
    final parts = input.split(' ');
    if (parts.length != 2) return 0;
    final hm = parts[0].split(':');
    if (hm.length != 2) return 0;
    final h = int.tryParse(hm[0]) ?? 0;
    final m = int.tryParse(hm[1]) ?? 0;
    final isPM = parts[1].toUpperCase() == 'PM';
    int hour24 = h % 12 + (isPM ? 12 : 0);
    return hour24 * 60 + m;
  }
}
