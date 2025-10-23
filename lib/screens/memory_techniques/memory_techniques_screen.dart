// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/memory_techniques_service.dart';
import '../../models/memory_techniques.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/ui/glass_card.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class MemoryTechniquesScreen extends StatefulWidget {
  const MemoryTechniquesScreen({super.key});

  @override
  State<MemoryTechniquesScreen> createState() => _MemoryTechniquesScreenState();
}

class _MemoryTechniquesScreenState extends State<MemoryTechniquesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late MemoryTechniquesService _memoryService;
  MemoryTechniquesSettings _settings =
      MemoryTechniquesSettings.defaultSettings();
  MemoryTechniquesStats _stats = MemoryTechniquesStats(
    totalSpacedRepetitionItems: 0,
    itemsForReview: 0,
    totalActiveRecallSessions: 0,
    completedActiveRecallSessions: 0,
    totalMemoryPalaces: 0,
    totalPomodoroSessions: 0,
    completedPomodoroSessions: 0,
    todaySpacedRepetitionReviews: 0,
    todayActiveRecallSessions: 0,
    todayPomodoroSessions: 0,
    averageActiveRecallScore: 0.0,
    lastUpdated: DateTime.now(),
  );
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _memoryService = context.read<MemoryTechniquesService>();
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final settings = _memoryService.getMemoryTechniquesSettings();
      final stats = _memoryService.getMemoryTechniquesStats();

      setState(() {
        _settings = settings;
        _stats = stats;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar('Failed to load memory techniques data');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    if (_isLoading) {
      return Scaffold(
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          decoration: BoxDecoration(
            gradient: gradientProvider.currentGradient,
          ),
          child: const Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Memory Techniques',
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
            Tab(icon: Icon(Icons.repeat), text: 'Spaced Repetition'),
            Tab(icon: Icon(Icons.psychology), text: 'Active Recall'),
            Tab(icon: Icon(Icons.location_on), text: 'Memory Palace'),
            Tab(icon: Icon(Icons.timer), text: 'Pomodoro'),
          ],
        ),
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildSpacedRepetitionTab(),
            _buildActiveRecallTab(),
            _buildMemoryPalaceTab(),
            _buildPomodoroTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildSpacedRepetitionTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStatsCard(),
          const SizedBox(height: 16),
          _buildSpacedRepetitionSettingsCard(),
          const SizedBox(height: 16),
          _buildSpacedRepetitionActionsCard(),
        ],
      ),
    );
  }

  Widget _buildActiveRecallTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildActiveRecallStatsCard(),
          const SizedBox(height: 16),
          _buildActiveRecallSettingsCard(),
          const SizedBox(height: 16),
          _buildActiveRecallActionsCard(),
        ],
      ),
    );
  }

  Widget _buildMemoryPalaceTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildMemoryPalaceStatsCard(),
          const SizedBox(height: 16),
          _buildMemoryPalaceSettingsCard(),
          const SizedBox(height: 16),
          _buildMemoryPalaceActionsCard(),
        ],
      ),
    );
  }

  Widget _buildPomodoroTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPomodoroStatsCard(),
          const SizedBox(height: 16),
          _buildPomodoroSettingsCard(),
          const SizedBox(height: 16),
          _buildPomodoroActionsCard(),
        ],
      ),
    );
  }

  Widget _buildStatsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Spaced Repetition Stats',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatItem(
                      'Total Items',
                      _stats.totalSpacedRepetitionItems.toString(),
                      Icons.library_books,
                      Colors.blue,
                    ),
                  ),
                  Expanded(
                    child: _buildStatItem(
                      'For Review',
                      _stats.itemsForReview.toString(),
                      Icons.schedule,
                      Colors.orange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatItem(
                      'Today Reviews',
                      _stats.todaySpacedRepetitionReviews.toString(),
                      Icons.today,
                      Colors.green,
                    ),
                  ),
                  Expanded(
                    child: _buildStatItem(
                      'Algorithm',
                      _settings.spacedRepetitionAlgorithm,
                      Icons.settings,
                      Colors.purple,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(
      String title, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          title,
          style: const TextStyle(fontSize: 12),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildSpacedRepetitionSettingsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Spaced Repetition Settings',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Enable Spaced Repetition'),
                subtitle:
                    const Text('Use spaced repetition for better retention'),
                value: _settings.enableSpacedRepetition,
                onChanged: (value) {
                  setState(() {
                    _settings = MemoryTechniquesSettings(
                      enableSpacedRepetition: value,
                      enableActiveRecall: _settings.enableActiveRecall,
                      enableMemoryPalace: _settings.enableMemoryPalace,
                      enablePomodoro: _settings.enablePomodoro,
                      spacedRepetitionAlgorithm:
                          _settings.spacedRepetitionAlgorithm,
                      activeRecallInterval: _settings.activeRecallInterval,
                      memoryPalaceCapacity: _settings.memoryPalaceCapacity,
                      pomodoroWorkTime: _settings.pomodoroWorkTime,
                      pomodoroBreakTime: _settings.pomodoroBreakTime,
                      pomodoroLongBreakTime: _settings.pomodoroLongBreakTime,
                      pomodoroSessionsPerCycle:
                          _settings.pomodoroSessionsPerCycle,
                      enableNotifications: _settings.enableNotifications,
                      enableSoundEffects: _settings.enableSoundEffects,
                      enableHapticFeedback: _settings.enableHapticFeedback,
                      lastUpdated: DateTime.now(),
                    );
                  });
                },
              ),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Algorithm',
                  border: OutlineInputBorder(),
                ),
                initialValue: _settings.spacedRepetitionAlgorithm,
                items: const [
                  DropdownMenuItem(
                      value: 'SM-2', child: Text('SM-2 (SuperMemo)')),
                  DropdownMenuItem(
                      value: 'SM-17', child: Text('SM-17 (SuperMemo)')),
                  DropdownMenuItem(
                      value: 'FSRS',
                      child: Text('FSRS (Free Spaced Repetition)')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _settings = MemoryTechniquesSettings(
                        enableSpacedRepetition:
                            _settings.enableSpacedRepetition,
                        enableActiveRecall: _settings.enableActiveRecall,
                        enableMemoryPalace: _settings.enableMemoryPalace,
                        enablePomodoro: _settings.enablePomodoro,
                        spacedRepetitionAlgorithm: value,
                        activeRecallInterval: _settings.activeRecallInterval,
                        memoryPalaceCapacity: _settings.memoryPalaceCapacity,
                        pomodoroWorkTime: _settings.pomodoroWorkTime,
                        pomodoroBreakTime: _settings.pomodoroBreakTime,
                        pomodoroLongBreakTime: _settings.pomodoroLongBreakTime,
                        pomodoroSessionsPerCycle:
                            _settings.pomodoroSessionsPerCycle,
                        enableNotifications: _settings.enableNotifications,
                        enableSoundEffects: _settings.enableSoundEffects,
                        enableHapticFeedback: _settings.enableHapticFeedback,
                        lastUpdated: DateTime.now(),
                      );
                    });
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSpacedRepetitionActionsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Actions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  try {
                    final items =
                        _memoryService.getSpacedRepetitionItemsForReview();
                    if (items.isEmpty) {
                      _showSuccessSnackBar('No items for review right now!');
                    } else {
                      _showSuccessSnackBar(
                          '${items.length} items ready for review');
                    }
                  } catch (e) {
                    _showErrorSnackBar('Failed to check review items');
                  }
                },
                icon: const Icon(Icons.schedule),
                label: const Text('Check Review Items'),
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: () async {
                  try {
                    await _memoryService.addSpacedRepetitionItem(
                      content: 'Sample question',
                      answer: 'Sample answer',
                      category: 'General',
                    );
                    _showSuccessSnackBar('Sample item added');
                    _loadData();
                  } catch (e) {
                    _showErrorSnackBar('Failed to add item');
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Add Sample Item'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveRecallStatsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Active Recall Stats',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatItem(
                      'Total Sessions',
                      _stats.totalActiveRecallSessions.toString(),
                      Icons.psychology,
                      Colors.blue,
                    ),
                  ),
                  Expanded(
                    child: _buildStatItem(
                      'Completed',
                      _stats.completedActiveRecallSessions.toString(),
                      Icons.check_circle,
                      Colors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatItem(
                      'Today Sessions',
                      _stats.todayActiveRecallSessions.toString(),
                      Icons.today,
                      Colors.orange,
                    ),
                  ),
                  Expanded(
                    child: _buildStatItem(
                      'Avg Score',
                      '${_stats.averageActiveRecallScore.toStringAsFixed(1)}%',
                      Icons.trending_up,
                      Colors.purple,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveRecallSettingsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Active Recall Settings',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Enable Active Recall'),
                subtitle: const Text('Practice active recall techniques'),
                value: _settings.enableActiveRecall,
                onChanged: (value) {
                  setState(() {
                    _settings = MemoryTechniquesSettings(
                      enableSpacedRepetition: _settings.enableSpacedRepetition,
                      enableActiveRecall: value,
                      enableMemoryPalace: _settings.enableMemoryPalace,
                      enablePomodoro: _settings.enablePomodoro,
                      spacedRepetitionAlgorithm:
                          _settings.spacedRepetitionAlgorithm,
                      activeRecallInterval: _settings.activeRecallInterval,
                      memoryPalaceCapacity: _settings.memoryPalaceCapacity,
                      pomodoroWorkTime: _settings.pomodoroWorkTime,
                      pomodoroBreakTime: _settings.pomodoroBreakTime,
                      pomodoroLongBreakTime: _settings.pomodoroLongBreakTime,
                      pomodoroSessionsPerCycle:
                          _settings.pomodoroSessionsPerCycle,
                      enableNotifications: _settings.enableNotifications,
                      enableSoundEffects: _settings.enableSoundEffects,
                      enableHapticFeedback: _settings.enableHapticFeedback,
                      lastUpdated: DateTime.now(),
                    );
                  });
                },
              ),
              ListTile(
                title: const Text('Review Interval'),
                subtitle: Slider(
                  value: _settings.activeRecallInterval.toDouble(),
                  min: 1,
                  max: 168, // 1 week
                  divisions: 167,
                  label: '${_settings.activeRecallInterval} hours',
                  onChanged: (value) {
                    setState(() {
                      _settings = MemoryTechniquesSettings(
                        enableSpacedRepetition:
                            _settings.enableSpacedRepetition,
                        enableActiveRecall: _settings.enableActiveRecall,
                        enableMemoryPalace: _settings.enableMemoryPalace,
                        enablePomodoro: _settings.enablePomodoro,
                        spacedRepetitionAlgorithm:
                            _settings.spacedRepetitionAlgorithm,
                        activeRecallInterval: value.round(),
                        memoryPalaceCapacity: _settings.memoryPalaceCapacity,
                        pomodoroWorkTime: _settings.pomodoroWorkTime,
                        pomodoroBreakTime: _settings.pomodoroBreakTime,
                        pomodoroLongBreakTime: _settings.pomodoroLongBreakTime,
                        pomodoroSessionsPerCycle:
                            _settings.pomodoroSessionsPerCycle,
                        enableNotifications: _settings.enableNotifications,
                        enableSoundEffects: _settings.enableSoundEffects,
                        enableHapticFeedback: _settings.enableHapticFeedback,
                        lastUpdated: DateTime.now(),
                      );
                    });
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveRecallActionsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Actions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  try {
                    await _memoryService.startActiveRecallSession(
                      title: 'Sample Active Recall Session',
                      topics: ['General Knowledge'],
                    );
                    _showSuccessSnackBar('Active recall session started');
                    _loadData();
                  } catch (e) {
                    _showErrorSnackBar('Failed to start session');
                  }
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start Session'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMemoryPalaceStatsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Memory Palace Stats',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatItem(
                      'Total Palaces',
                      _stats.totalMemoryPalaces.toString(),
                      Icons.location_on,
                      Colors.blue,
                    ),
                  ),
                  Expanded(
                    child: _buildStatItem(
                      'Capacity',
                      _settings.memoryPalaceCapacity.toString(),
                      Icons.storage,
                      Colors.green,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMemoryPalaceSettingsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Memory Palace Settings',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Enable Memory Palace'),
                subtitle: const Text('Use memory palace technique'),
                value: _settings.enableMemoryPalace,
                onChanged: (value) {
                  setState(() {
                    _settings = MemoryTechniquesSettings(
                      enableSpacedRepetition: _settings.enableSpacedRepetition,
                      enableActiveRecall: _settings.enableActiveRecall,
                      enableMemoryPalace: value,
                      enablePomodoro: _settings.enablePomodoro,
                      spacedRepetitionAlgorithm:
                          _settings.spacedRepetitionAlgorithm,
                      activeRecallInterval: _settings.activeRecallInterval,
                      memoryPalaceCapacity: _settings.memoryPalaceCapacity,
                      pomodoroWorkTime: _settings.pomodoroWorkTime,
                      pomodoroBreakTime: _settings.pomodoroBreakTime,
                      pomodoroLongBreakTime: _settings.pomodoroLongBreakTime,
                      pomodoroSessionsPerCycle:
                          _settings.pomodoroSessionsPerCycle,
                      enableNotifications: _settings.enableNotifications,
                      enableSoundEffects: _settings.enableSoundEffects,
                      enableHapticFeedback: _settings.enableHapticFeedback,
                      lastUpdated: DateTime.now(),
                    );
                  });
                },
              ),
              ListTile(
                title: const Text('Palace Capacity'),
                subtitle: Slider(
                  value: _settings.memoryPalaceCapacity.toDouble(),
                  min: 10,
                  max: 100,
                  divisions: 9,
                  label: '${_settings.memoryPalaceCapacity} items',
                  onChanged: (value) {
                    setState(() {
                      _settings = MemoryTechniquesSettings(
                        enableSpacedRepetition:
                            _settings.enableSpacedRepetition,
                        enableActiveRecall: _settings.enableActiveRecall,
                        enableMemoryPalace: _settings.enableMemoryPalace,
                        enablePomodoro: _settings.enablePomodoro,
                        spacedRepetitionAlgorithm:
                            _settings.spacedRepetitionAlgorithm,
                        activeRecallInterval: _settings.activeRecallInterval,
                        memoryPalaceCapacity: value.round(),
                        pomodoroWorkTime: _settings.pomodoroWorkTime,
                        pomodoroBreakTime: _settings.pomodoroBreakTime,
                        pomodoroLongBreakTime: _settings.pomodoroLongBreakTime,
                        pomodoroSessionsPerCycle:
                            _settings.pomodoroSessionsPerCycle,
                        enableNotifications: _settings.enableNotifications,
                        enableSoundEffects: _settings.enableSoundEffects,
                        enableHapticFeedback: _settings.enableHapticFeedback,
                        lastUpdated: DateTime.now(),
                      );
                    });
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMemoryPalaceActionsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Actions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  try {
                    await _memoryService.createMemoryPalace(
                      name: 'Sample Palace',
                      description: 'A sample memory palace for testing',
                      locations: [
                        MemoryLocation(
                          id: '1',
                          name: 'Entrance',
                          description: 'The main entrance',
                          associations: ['Welcome', 'Start'],
                          order: 1,
                        ),
                        MemoryLocation(
                          id: '2',
                          name: 'Living Room',
                          description: 'The main living area',
                          associations: ['Comfort', 'Relaxation'],
                          order: 2,
                        ),
                      ],
                    );
                    _showSuccessSnackBar('Memory palace created');
                    _loadData();
                  } catch (e) {
                    _showErrorSnackBar('Failed to create memory palace');
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Create Palace'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPomodoroStatsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pomodoro Stats',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatItem(
                      'Total Sessions',
                      _stats.totalPomodoroSessions.toString(),
                      Icons.timer,
                      Colors.blue,
                    ),
                  ),
                  Expanded(
                    child: _buildStatItem(
                      'Completed',
                      _stats.completedPomodoroSessions.toString(),
                      Icons.check_circle,
                      Colors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatItem(
                      'Today Sessions',
                      _stats.todayPomodoroSessions.toString(),
                      Icons.today,
                      Colors.orange,
                    ),
                  ),
                  Expanded(
                    child: _buildStatItem(
                      'Work Time',
                      '${_settings.pomodoroWorkTime} min',
                      Icons.work,
                      Colors.purple,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPomodoroSettingsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pomodoro Settings',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Enable Pomodoro'),
                subtitle:
                    const Text('Use Pomodoro technique for time management'),
                value: _settings.enablePomodoro,
                onChanged: (value) {
                  setState(() {
                    _settings = MemoryTechniquesSettings(
                      enableSpacedRepetition: _settings.enableSpacedRepetition,
                      enableActiveRecall: _settings.enableActiveRecall,
                      enableMemoryPalace: _settings.enableMemoryPalace,
                      enablePomodoro: value,
                      spacedRepetitionAlgorithm:
                          _settings.spacedRepetitionAlgorithm,
                      activeRecallInterval: _settings.activeRecallInterval,
                      memoryPalaceCapacity: _settings.memoryPalaceCapacity,
                      pomodoroWorkTime: _settings.pomodoroWorkTime,
                      pomodoroBreakTime: _settings.pomodoroBreakTime,
                      pomodoroLongBreakTime: _settings.pomodoroLongBreakTime,
                      pomodoroSessionsPerCycle:
                          _settings.pomodoroSessionsPerCycle,
                      enableNotifications: _settings.enableNotifications,
                      enableSoundEffects: _settings.enableSoundEffects,
                      enableHapticFeedback: _settings.enableHapticFeedback,
                      lastUpdated: DateTime.now(),
                    );
                  });
                },
              ),
              ListTile(
                title: const Text('Work Time'),
                subtitle: Slider(
                  value: _settings.pomodoroWorkTime.toDouble(),
                  min: 5,
                  max: 60,
                  divisions: 11,
                  label: '${_settings.pomodoroWorkTime} minutes',
                  onChanged: (value) {
                    setState(() {
                      _settings = MemoryTechniquesSettings(
                        enableSpacedRepetition:
                            _settings.enableSpacedRepetition,
                        enableActiveRecall: _settings.enableActiveRecall,
                        enableMemoryPalace: _settings.enableMemoryPalace,
                        enablePomodoro: _settings.enablePomodoro,
                        spacedRepetitionAlgorithm:
                            _settings.spacedRepetitionAlgorithm,
                        activeRecallInterval: _settings.activeRecallInterval,
                        memoryPalaceCapacity: _settings.memoryPalaceCapacity,
                        pomodoroWorkTime: value.round(),
                        pomodoroBreakTime: _settings.pomodoroBreakTime,
                        pomodoroLongBreakTime: _settings.pomodoroLongBreakTime,
                        pomodoroSessionsPerCycle:
                            _settings.pomodoroSessionsPerCycle,
                        enableNotifications: _settings.enableNotifications,
                        enableSoundEffects: _settings.enableSoundEffects,
                        enableHapticFeedback: _settings.enableHapticFeedback,
                        lastUpdated: DateTime.now(),
                      );
                    });
                  },
                ),
              ),
              ListTile(
                title: const Text('Break Time'),
                subtitle: Slider(
                  value: _settings.pomodoroBreakTime.toDouble(),
                  min: 1,
                  max: 30,
                  divisions: 29,
                  label: '${_settings.pomodoroBreakTime} minutes',
                  onChanged: (value) {
                    setState(() {
                      _settings = MemoryTechniquesSettings(
                        enableSpacedRepetition:
                            _settings.enableSpacedRepetition,
                        enableActiveRecall: _settings.enableActiveRecall,
                        enableMemoryPalace: _settings.enableMemoryPalace,
                        enablePomodoro: _settings.enablePomodoro,
                        spacedRepetitionAlgorithm:
                            _settings.spacedRepetitionAlgorithm,
                        activeRecallInterval: _settings.activeRecallInterval,
                        memoryPalaceCapacity: _settings.memoryPalaceCapacity,
                        pomodoroWorkTime: _settings.pomodoroWorkTime,
                        pomodoroBreakTime: value.round(),
                        pomodoroLongBreakTime: _settings.pomodoroLongBreakTime,
                        pomodoroSessionsPerCycle:
                            _settings.pomodoroSessionsPerCycle,
                        enableNotifications: _settings.enableNotifications,
                        enableSoundEffects: _settings.enableSoundEffects,
                        enableHapticFeedback: _settings.enableHapticFeedback,
                        lastUpdated: DateTime.now(),
                      );
                    });
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPomodoroActionsCard() {
    return AnimatedCard(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Actions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  try {
                    await _memoryService.startPomodoroSession(
                      task: 'Sample Study Session',
                    );
                    _showSuccessSnackBar('Pomodoro session started');
                    _loadData();
                  } catch (e) {
                    _showErrorSnackBar('Failed to start Pomodoro session');
                  }
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start Pomodoro'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
