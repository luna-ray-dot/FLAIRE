// ignore_for_file: duplicate_import
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/subject.dart';
import '../../models/flashcard.dart';
import '../../providers/study_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/loading/loading_widgets.dart';
import '../../widgets/ui/neumorphic_button.dart';
import '../../widgets/ui/micro_interactions.dart';
import '../../config/responsive_typography.dart';
import '../../theme/app_theme.dart';
import '../../services/flashcard_import_export_service.dart';
import '../../core/services/service_registry.dart';
import 'flashcard_player_screen.dart';
import 'add_subject_screen.dart';
import 'subject_detail_screen.dart';
import '../upload/upload_screen.dart';

class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  bool _isImporting = false;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSubjects();
    });
  }

  Future<void> _loadSubjects() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user != null) {
      final sp = Provider.of<StudyProvider>(context, listen: false);
      await sp.fetchSubjects(userId: authProvider.user!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Study',
          style: Theme.of(context).textTheme.titleLarge!,
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: () {
              _showSearchDialog();
            },
          ),
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const AddSubjectScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.getGradientForType(GradientType.study),
        ),
        child: Consumer<StudyProvider>(
          builder: (context, studyProvider, child) {
            if (studyProvider.isLoading) {
              return LoadingWidgets.mainLoader(
                message: 'Loading subjects...',
                context: context,
              );
            }

            if (studyProvider.subjects.isEmpty) {
              return _buildEmptyState();
            }

            return RefreshIndicator(
              onRefresh: _loadSubjects,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Subjects Grid
                    _buildSubjectsGrid(studyProvider.subjects),

                    const SizedBox(height: 24),

                    // Revision Queue
                    _buildRevisionQueue(),

                    const SizedBox(height: 24),

                    // Quick Actions
                    _buildQuickActions(),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.school_outlined,
              size: 80,
              color:
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
            )
                .animate()
                .scale(duration: 600.ms, curve: Curves.elasticOut)
                .fadeIn(duration: 400.ms),
            const SizedBox(height: 24),
            AppTheme.gradientText(
              'No subjects yet',
              style: ResponsiveTypography.headline2(context),
            )
                .animate()
                .fadeIn(duration: 600.ms, delay: 200.ms)
                .slideY(begin: 0.3, end: 0, duration: 600.ms, delay: 200.ms),
            const SizedBox(height: 8),
            Text(
              'Add your first subject to start studying with AI-powered flashcards!',
              style: ResponsiveTypography.body1(context).copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            )
                .animate()
                .fadeIn(duration: 600.ms, delay: 400.ms)
                .slideY(begin: 0.3, end: 0, duration: 600.ms, delay: 400.ms),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const AddSubjectScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Subject'),
            )
                .animate()
                .fadeIn(duration: 600.ms, delay: 600.ms)
                .slideY(begin: 0.3, end: 0, duration: 600.ms, delay: 600.ms),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectsGrid(List<Subject> subjects) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTheme.gradientText(
          'Your Subjects (${subjects.length})',
          style: ResponsiveTypography.title1(context),
        )
            .animate()
            .fadeIn(duration: 600.ms, delay: 200.ms)
            .slideX(begin: -0.3, end: 0, duration: 600.ms, delay: 200.ms),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 1.2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
          ),
          itemCount: subjects.length,
          itemBuilder: (context, index) {
            return AnimatedListCard(
              index: index,
              child: _buildSubjectCard(subjects[index]),
            );
          },
        ),
      ],
    );
  }

  Widget _buildSubjectCard(Subject subject) {
    // Hero animation for subject card
    return Hero(
      tag: 'subject_${subject.id}',
      child: Material(
        type: MaterialType.transparency,
        child: MicroInteractions.elevatedCard(
          onTap: () => _openSubjectDetail(subject),
          elevation: 2.0,
          pressedElevation: 0.0,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Subject Icon and Name
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _getSubjectIcon(subject.name),
                        color: Colors.white,
                        size: 20,
                      ),
                    )
                        .animate()
                        .scale(duration: 400.ms, curve: Curves.elasticOut)
                        .fadeIn(duration: 300.ms),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        subject.name,
                        style: ResponsiveTypography.title2(context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Optional: mastery/stats can be wired later when available.

                const Spacer(),

                // Study Button with Neumorphic Design
                NeumorphicButton(
                  onPressed: () => _startStudyingSimple(subject),
                  style: NeumorphicStyle.flat,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Center(
                      child: Text(
                        'Study',
                        style: ResponsiveTypography.label1(context),
                      ),
                    ),
                  ),
                ).animate().fadeIn(duration: 400.ms, delay: 300.ms).slideY(
                    begin: 0.3, end: 0, duration: 400.ms, delay: 300.ms),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRevisionQueue() {
    return AnimatedListCard(
      index: 0,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.refresh,
                    color: Theme.of(context).colorScheme.primary,
                  )
                      .animate()
                      .rotate(duration: 2000.ms)
                      .then()
                      .rotate(duration: 2000.ms),
                  const SizedBox(width: 8),
                  Expanded(
                    child: AppTheme.gradientText(
                      'Revision Queue',
                      style: ResponsiveTypography.title2(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '12 cards need review',
                style: ResponsiveTypography.body2(context).copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.7),
                ),
              ).animate().fadeIn(duration: 400.ms, delay: 100.ms),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    _startRevisionQueue();
                  },
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Review Now'),
                ),
              )
                  .animate()
                  .fadeIn(duration: 400.ms, delay: 200.ms)
                  .slideY(begin: 0.3, end: 0, duration: 400.ms, delay: 200.ms),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return AnimatedListCard(
      index: 1,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppTheme.gradientText(
                'Quick Actions',
                style: ResponsiveTypography.title2(context),
              )
                  .animate()
                  .fadeIn(duration: 400.ms, delay: 100.ms)
                  .slideX(begin: -0.3, end: 0, duration: 400.ms, delay: 100.ms),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildQuickActionButton(
                      icon: Icons.upload,
                      label: 'Upload',
                      onTap: () {
                        _navigateToUploadScreen();
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildQuickActionButton(
                      icon: Icons.quiz,
                      label: 'Quiz',
                      onTap: () {
                        _startRandomQuiz();
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildQuickActionButton(
                      icon: Icons.analytics,
                      label: 'Stats',
                      onTap: () {
                        _showStudyStatistics();
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Import/Export Row - A+ Integration
              Row(
                children: [
                  Expanded(
                    child: _buildQuickActionButton(
                      icon: Icons.file_download_outlined,
                      label: 'Import',
                      onTap: () {
                        _showImportOptions();
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildQuickActionButton(
                      icon: Icons.file_upload_outlined,
                      label: 'Export',
                      onTap: () {
                        _showExportOptions();
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildQuickActionButton(
                      icon: Icons.hub_outlined,
                      label: 'Graph',
                      onTap: () {
                        _navigateToKnowledgeGraph();
                      },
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

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return AnimatedCard(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: Theme.of(context).colorScheme.primary,
              size: 24,
            )
                .animate()
                .scale(duration: 300.ms, curve: Curves.elasticOut)
                .fadeIn(duration: 200.ms),
            const SizedBox(height: 8),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ).animate().fadeIn(duration: 300.ms, delay: 100.ms),
          ],
        ),
      ),
    );
  }

  void _openSubjectDetail(Subject subject) {
    // Navigate to subject detail screen with Hero animation
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SubjectDetailScreen(subject: subject),
      ),
    );
  }

  void _showSearchDialog() {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Search Subjects'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Search',
            hintText: 'Enter subject name...',
            prefixIcon: Icon(Icons.search),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final query = controller.text.trim();
              if (query.isNotEmpty) {
                Navigator.of(context).pop();
                _searchSubjects(query);
              }
            },
            child: const Text('Search'),
          ),
        ],
      ),
    );
  }

  void _searchSubjects(String query) {
    final studyProvider = Provider.of<StudyProvider>(context, listen: false);
    final filteredSubjects = studyProvider.subjects
        .where((s) => s.name.toLowerCase().contains(query.toLowerCase()))
        .toList();

    if (filteredSubjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No subjects found matching your search'),
        ),
      );
    } else {
      // Show search results
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Search Results (${filteredSubjects.length})'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: filteredSubjects.length,
              itemBuilder: (context, index) {
                final subject = filteredSubjects[index];
                return ListTile(
                  leading: Icon(_getSubjectIcon(subject.name)),
                  title: Text(subject.name),
                  subtitle: const Text(''),
                  onTap: () {
                    Navigator.of(context).pop();
                    _openSubjectDetail(subject);
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _startStudyingSimple(Subject subject) async {
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final sp = Provider.of<StudyProvider>(context, listen: false);
      final result = await sp.getFlashcardsForSubject(
        userId: auth.user!.id,
        subjectId: subject.id,
        limit: 100,
      );
      final cards = result.data ?? [];
      if (cards.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No flashcards available for this subject'),
          ),
        );
        return;
      }

      // Navigate to flashcard player
      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => FlashcardPlayerScreen(
              subject: subject,
              flashcards: cards,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading flashcards: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  IconData _getSubjectIcon(String subjectName) {
    final name = subjectName.toLowerCase();
    if (name.contains('math')) return Icons.calculate;
    if (name.contains('physics')) return Icons.science;
    if (name.contains('chemistry')) return Icons.biotech;
    if (name.contains('biology')) return Icons.eco;
    if (name.contains('english')) return Icons.menu_book;
    if (name.contains('history')) return Icons.history_edu;
    if (name.contains('geography')) return Icons.public;
    if (name.contains('computer')) return Icons.computer;
    return Icons.school;
  }

  Future<void> _startRevisionQueue() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      if (authProvider.user == null) return;

      // Pull due flashcards across all subjects
      final sp = Provider.of<StudyProvider>(context, listen: false);
      final result =
          await sp.getRevisionFlashcards(userId: authProvider.user!.id);
      final revisionCards = result.data ?? [];
      if (revisionCards.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No cards need revision right now!'),
            backgroundColor: Colors.green,
          ),
        );
        return;
      }

      // Navigate to flashcard player for revision
      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => FlashcardPlayerScreen(
              subject: Subject(
                id: '',
                userId: authProvider.user!.id,
                name: 'Revision Queue',
                color: '#2563EB',
                createdAt: DateTime.now(),
                documentCount: 0,
                totalCards: revisionCards.length,
                masteryLevel: 0,
              ),
              flashcards: revisionCards,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading revision cards: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _navigateToUploadScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const UploadScreen(),
      ),
    );
  }

  Future<void> _startRandomQuiz() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      if (authProvider.user == null) return;
      final sp = Provider.of<StudyProvider>(context, listen: false);
      final result =
          await sp.getRandomQuizFlashcards(userId: authProvider.user!.id);
      final randomCards = result.data ?? [];
      if (randomCards.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No flashcards available for quiz'),
          ),
        );
        return;
      }

      // Navigate to flashcard player for random quiz
      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => FlashcardPlayerScreen(
              subject: Subject(
                id: '',
                userId: authProvider.user!.id,
                name: 'Random Quiz',
                color: '#2563EB',
                createdAt: DateTime.now(),
                documentCount: 0,
                totalCards: randomCards.length,
                masteryLevel: 0,
              ),
              flashcards: randomCards,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error starting random quiz: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showStudyStatistics() {
    final studyProvider = Provider.of<StudyProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);

    // Compute simple, real stats from current provider data
    final subjects = studyProvider.subjects;
    final totalSubjects = subjects.length;
    final totalCards = subjects.fold<int>(0, (sum, s) => sum + (s.totalCards));
    final masteredSubjects =
        subjects.where((s) => (s.masteryLevel) >= 80).length; // >=80% mastery

    // Due now across all subjects (best-effort: async fetch limited set)
    showDialog(
      context: context,
      builder: (context) {
        return FutureBuilder(
          future: auth.user == null
              ? Future.value(0)
              : studyProvider
                  .getRevisionFlashcards(userId: auth.user!.id, limit: 100)
                  .then((r) => (r.data ?? []).length)
                  .catchError((_) => 0),
          builder: (context, snapshot) {
            final dueNow = snapshot.data is int ? snapshot.data as int : 0;
            return AlertDialog(
              title: const Text('Study Statistics'),
              content: SizedBox(
                width: 360,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStatRow('Subjects', totalSubjects.toString()),
                    const SizedBox(height: 8),
                    _buildStatRow('Total Cards', totalCards.toString()),
                    const SizedBox(height: 8),
                    _buildStatRow('Due Now', dueNow.toString()),
                    const SizedBox(height: 8),
                    _buildStatRow('Mastered Subjects (>=80%)',
                        masteredSubjects.toString()),
                    const Divider(height: 24),
                    Text(
                      'Top Subjects',
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    ...(() {
                      final top = [...subjects];
                      top.sort(
                          (a, b) => b.masteryLevel.compareTo(a.masteryLevel));
                      return top.take(3).map((s) => ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(_getSubjectIcon(s.name), size: 20),
                            title: Text(s.name),
                            subtitle: Text(
                                'Cards: ${s.totalCards} • Mastery: ${s.masteryLevel.toStringAsFixed(0)}%'),
                          ));
                    })(),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: Theme.of(context).colorScheme.onSurface)),
        Text(
          value,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  // ===========================================================================
  // A+ Import/Export & Knowledge Graph Integration
  // ===========================================================================

  void _showImportOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Import Flashcards',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Import flashcards from various sources',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.7),
                            ),
                      ),
                      const SizedBox(height: 24),
                      _buildImportOption(
                        icon: Icons.grid_on,
                        title: 'CSV/TSV File',
                        subtitle: 'Import from spreadsheet format',
                        onTap: () {
                          Navigator.pop(context);
                          _importFromCSV();
                        },
                      ),
                      _buildImportOption(
                        icon: Icons.school_outlined,
                        title: 'Quizlet',
                        subtitle: 'Import from Quizlet export',
                        onTap: () {
                          Navigator.pop(context);
                          _importFromQuizlet();
                        },
                      ),
                      _buildImportOption(
                        icon: Icons.folder_outlined,
                        title: 'Anki',
                        subtitle: 'Import from .apkg file',
                        onTap: () {
                          Navigator.pop(context);
                          _importFromAnki();
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showExportOptions() {
    final studyProvider = context.read<StudyProvider>();
    final subjects = studyProvider.subjects;

    if (subjects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No subjects to export')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Export Flashcards',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Export to use in other apps',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.7),
                            ),
                      ),
                      const SizedBox(height: 24),
                      _buildImportOption(
                        icon: Icons.grid_on,
                        title: 'CSV Format',
                        subtitle: 'Universal spreadsheet format',
                        onTap: () {
                          Navigator.pop(context);
                          _exportToCSV();
                        },
                      ),
                      _buildImportOption(
                        icon: Icons.code,
                        title: 'JSON Format',
                        subtitle: 'Full data with metadata',
                        onTap: () {
                          Navigator.pop(context);
                          _exportToJSON();
                        },
                      ),
                      _buildImportOption(
                        icon: Icons.folder_outlined,
                        title: 'Anki Package',
                        subtitle: 'Export as .apkg file',
                        onTap: () {
                          Navigator.pop(context);
                          _exportToAnki();
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildImportOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  /// Import flashcards from CSV file
  Future<void> _importFromCSV() async {
    if (_isImporting) return;

    try {
      setState(() => _isImporting = true);

      // Pick CSV file
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'tsv', 'txt'],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        setState(() => _isImporting = false);
        return;
      }

      final file = result.files.first;
      String content;

      if (file.bytes != null) {
        content = utf8.decode(file.bytes!);
      } else if (file.path != null) {
        content = await File(file.path!).readAsString();
      } else {
        throw Exception('Could not read file');
      }

      // Parse CSV using service
      final importService =
          ServiceRegistry().get<FlashcardImportExportService>();
      final importResult = await importService.importFromCSV(content);

      if (importResult.isError) {
        _showErrorSnackBar(importResult.errorMessage ?? 'Failed to parse CSV');
        return;
      }

      final importedCards = importResult.data!;
      if (importedCards.isEmpty) {
        _showErrorSnackBar('No valid flashcards found in the file');
        return;
      }

      // Show import preview dialog
      if (!mounted) return;
      await _showImportPreviewDialog(importedCards, 'CSV');
    } catch (e) {
      _showErrorSnackBar('Import failed: $e');
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  /// Import flashcards from Quizlet export
  Future<void> _importFromQuizlet() async {
    if (_isImporting) return;

    // Show dialog to paste Quizlet content
    final controller = TextEditingController();

    final content = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import from Quizlet'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Paste your Quizlet export here (JSON or text format):',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 8,
                decoration: const InputDecoration(
                  hintText: 'Paste content here...',
                  border: OutlineInputBorder(),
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
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Import'),
          ),
        ],
      ),
    );

    if (content == null || content.trim().isEmpty) return;

    try {
      setState(() => _isImporting = true);

      final importService =
          ServiceRegistry().get<FlashcardImportExportService>();
      final importResult = await importService.importFromQuizlet(content);

      if (importResult.isError) {
        _showErrorSnackBar(
            importResult.errorMessage ?? 'Failed to parse Quizlet export');
        return;
      }

      final importedCards = importResult.data!;
      if (importedCards.isEmpty) {
        _showErrorSnackBar('No valid flashcards found');
        return;
      }

      if (!mounted) return;
      await _showImportPreviewDialog(importedCards, 'Quizlet');
    } catch (e) {
      _showErrorSnackBar('Import failed: $e');
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  /// Import flashcards from Anki .apkg file
  Future<void> _importFromAnki() async {
    if (_isImporting) return;

    try {
      setState(() => _isImporting = true);

      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['apkg'],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        setState(() => _isImporting = false);
        return;
      }

      final file = result.files.first;
      Uint8List bytes;

      if (file.bytes != null) {
        bytes = file.bytes!;
      } else if (file.path != null) {
        bytes = await File(file.path!).readAsBytes();
      } else {
        throw Exception('Could not read file');
      }

      final importService =
          ServiceRegistry().get<FlashcardImportExportService>();

      // Parse the Anki package to get info and media files
      final packageResult = await importService.parseAnkiPackage(bytes);

      if (packageResult.isError) {
        _showErrorSnackBar(
            packageResult.errorMessage ?? 'Failed to parse Anki file');
        return;
      }

      final packageInfo = packageResult.data!;

      // Anki .apkg uses SQLite internally which can't be fully parsed in pure Dart
      // Show info about what we found and suggest text export instead
      if (packageInfo.hasSqliteCollection) {
        if (!mounted) return;
        final useTextExport = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Anki Package Detected'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Found ${packageInfo.mediaCount} media files.'),
                const SizedBox(height: 8),
                const Text(
                  'For full card import, please export from Anki as:\n'
                  '"Cards in Plain Text" (.txt format)\n\n'
                  'Then use "Import from CSV/TSV" option.',
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('I Understand'),
              ),
            ],
          ),
        );
        if (useTextExport != true) {
          setState(() => _isImporting = false);
          return;
        }
      }

      // Create placeholder cards from media count if we have media files
      final importedCards = <ImportedCard>[];
      if (packageInfo.mediaManifest != null) {
        for (final entry in packageInfo.mediaManifest!.entries) {
          importedCards.add(ImportedCard(
            front: 'Media: ${entry.value}',
            back: 'Imported from Anki package',
            topic: 'Anki Import',
            tags: const ['anki-import'],
          ));
        }
      }

      if (importedCards.isEmpty) {
        _showErrorSnackBar(
          'Could not extract cards. Please export from Anki as "Cards in Plain Text" and use CSV import.',
        );
        return;
      }

      if (!mounted) return;
      await _showImportPreviewDialog(importedCards, 'Anki');
    } catch (e) {
      _showErrorSnackBar('Import failed: $e');
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  /// Show import preview dialog
  Future<void> _showImportPreviewDialog(
      List<ImportedCard> cards, String source) async {
    final topicController = TextEditingController(text: cards.first.topic);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Import ${cards.length} Cards from $source'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: topicController,
                decoration: const InputDecoration(
                  labelText: 'Subject/Topic Name',
                  hintText: 'Enter a name for this deck',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Preview:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Container(
                height: 200,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: cards.length.clamp(0, 10),
                  itemBuilder: (context, index) {
                    final card = cards[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(
                          card.front,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          card.back,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        dense: true,
                      ),
                    );
                  },
                ),
              ),
              if (cards.length > 10)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '... and ${cards.length - 10} more cards',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Import All'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Create subject and add flashcards
    final studyProvider = context.read<StudyProvider>();
    final auth = context.read<AuthProvider>();

    if (auth.user == null) {
      _showErrorSnackBar('Please log in to import flashcards');
      return;
    }

    // Create new subject with imported cards
    final topicName = topicController.text.isNotEmpty
        ? topicController.text
        : 'Imported from $source';

    try {
      // First create the subject
      final subjectResult = await studyProvider.addSubject(
        userId: auth.user!.id,
        name: topicName,
        color: '#2563EB', // Default blue color
      );

      if (subjectResult.isError) {
        _showErrorSnackBar(
            subjectResult.errorMessage ?? 'Failed to create subject');
        return;
      }

      final subjectId = subjectResult.data!;

      // Now add each flashcard to the subject
      int successCount = 0;
      for (final card in cards) {
        final cardResult = await studyProvider.createFlashcard(
          front: card.front,
          back: card.back,
          topic: topicName,
          subject: subjectId,
          tags: card.tags,
        );
        if (!cardResult.isError) {
          successCount++;
        }
      }

      // Update subject's totalCards count
      if (successCount > 0) {
        await FirebaseFirestore.instance
            .collection('subjects')
            .doc(subjectId)
            .update({
          'totalCards': FieldValue.increment(successCount),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Create default timetable entry for the imported subject
        // This enables adaptive timetable to track and adjust this subject
        await _createDefaultTimetableEntry(
          userId: auth.user!.id,
          subjectId: subjectId,
          subjectName: topicName,
          cardCount: successCount,
        );
      }

      _showSuccessSnackBar(
          'Successfully imported $successCount of ${cards.length} flashcards!');
      await _loadSubjects();
    } catch (e) {
      _showErrorSnackBar('Failed to save imported cards: $e');
    }
  }

  /// Create a default timetable entry for imported subject
  /// This enables the adaptive timetable system to track and optimize study time
  Future<void> _createDefaultTimetableEntry({
    required String userId,
    required String subjectId,
    required String subjectName,
    required int cardCount,
  }) async {
    try {
      // Calculate suggested study time based on card count
      // Rule: ~2 minutes per card, minimum 15 minutes, maximum 60 minutes
      final suggestedMinutes = (cardCount * 2).clamp(15, 60);

      // Get current day of week
      final daysOfWeek = [
        'monday',
        'tuesday',
        'wednesday',
        'thursday',
        'friday',
        'saturday',
        'sunday'
      ];
      final today = DateTime.now();
      final todayDayOfWeek = daysOfWeek[today.weekday - 1];

      // Create timetable entry for the subject
      await FirebaseFirestore.instance.collection('timetables').add({
        'userId': userId,
        'subjectId': subjectId,
        'subjectTitle': subjectName,
        'type': 'imported_study', // Mark as imported content
        'dayOfWeek': todayDayOfWeek,
        'startTime': '18:00', // Default: 6 PM
        'endTime': _calculateEndTime('18:00', suggestedMinutes),
        'durationMinutes': suggestedMinutes,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'source': 'import', // Track origin
        'originalCardCount': cardCount,
        // Adaptation fields (will be updated by AdaptiveTimetableService)
        'adaptedAt': null,
        'adaptationReason': null,
        'originalDurationMinutes': suggestedMinutes,
      });

      debugPrint(
          '📅 Created timetable entry for imported subject: $subjectName ($suggestedMinutes min)');
    } catch (e) {
      // Don't fail the import if timetable creation fails
      debugPrint('⚠️ Failed to create timetable entry: $e');
    }
  }

  /// Calculate end time given start time and duration
  String _calculateEndTime(String startTime, int durationMinutes) {
    final parts = startTime.split(':');
    final startHour = int.parse(parts[0]);
    final startMinute = int.parse(parts[1]);

    final totalMinutes = startHour * 60 + startMinute + durationMinutes;
    final endHour = (totalMinutes ~/ 60) % 24;
    final endMinute = totalMinutes % 60;

    return '${endHour.toString().padLeft(2, '0')}:${endMinute.toString().padLeft(2, '0')}';
  }

  /// Export all flashcards to CSV
  Future<void> _exportToCSV() async {
    if (_isExporting) return;

    try {
      setState(() => _isExporting = true);

      final studyProvider = context.read<StudyProvider>();
      final auth = context.read<AuthProvider>();

      if (auth.user == null) {
        _showErrorSnackBar('Please log in to export flashcards');
        return;
      }

      // Get all flashcards from all subjects
      final allFlashcards = <Flashcard>[];
      for (final subject in studyProvider.subjects) {
        final result = await studyProvider.getFlashcardsForSubject(
          subjectId: subject.id,
          userId: auth.user!.id,
        );
        if (!result.isError && result.data != null) {
          allFlashcards.addAll(result.data!);
        }
      }

      if (allFlashcards.isEmpty) {
        _showErrorSnackBar('No flashcards to export');
        return;
      }

      final exportService =
          ServiceRegistry().get<FlashcardImportExportService>();
      final csvContent = exportService.exportToCSV(
        allFlashcards,
        includeMetadata: true,
      );

      await _shareExportedContent(
          csvContent, 'flashcards_export.csv', 'text/csv');
      _showSuccessSnackBar(
          'Exported ${allFlashcards.length} flashcards to CSV');
    } catch (e) {
      _showErrorSnackBar('Export failed: $e');
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  /// Export all flashcards to JSON
  Future<void> _exportToJSON() async {
    if (_isExporting) return;

    try {
      setState(() => _isExporting = true);

      final studyProvider = context.read<StudyProvider>();
      final auth = context.read<AuthProvider>();

      if (auth.user == null) {
        _showErrorSnackBar('Please log in to export flashcards');
        return;
      }

      // Build export data structure
      final exportData = <String, dynamic>{
        'exportDate': DateTime.now().toIso8601String(),
        'version': '1.0',
        'subjects': <Map<String, dynamic>>[],
      };

      for (final subject in studyProvider.subjects) {
        final result = await studyProvider.getFlashcardsForSubject(
          subjectId: subject.id,
          userId: auth.user!.id,
        );

        final subjectData = {
          'id': subject.id,
          'name': subject.name,
          'color': subject.color,
          'masteryLevel': subject.masteryLevel,
          'totalCards': subject.totalCards,
          'flashcards': result.data
                  ?.map((fc) => {
                        'front': fc.displayContent,
                        'back': fc.testContent,
                        'tags': fc.tags,
                        'topic': fc.topic,
                        'difficulty': fc.difficulty,
                        'easeFactor': fc.easeFactor,
                        'interval': fc.interval,
                        'reviewCount': fc.reviewCount,
                      })
                  .toList() ??
              [],
        };
        (exportData['subjects'] as List).add(subjectData);
      }

      final jsonContent =
          const JsonEncoder.withIndent('  ').convert(exportData);
      await _shareExportedContent(
          jsonContent, 'flashcards_export.json', 'application/json');
      _showSuccessSnackBar('Exported to JSON successfully');
    } catch (e) {
      _showErrorSnackBar('Export failed: $e');
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  /// Export to Anki-compatible format
  Future<void> _exportToAnki() async {
    if (_isExporting) return;

    try {
      setState(() => _isExporting = true);

      final studyProvider = context.read<StudyProvider>();
      final auth = context.read<AuthProvider>();

      if (auth.user == null) {
        _showErrorSnackBar('Please log in to export flashcards');
        return;
      }

      // Get all flashcards
      final allFlashcards = <Flashcard>[];
      for (final subject in studyProvider.subjects) {
        final result = await studyProvider.getFlashcardsForSubject(
          subjectId: subject.id,
          userId: auth.user!.id,
        );
        if (!result.isError && result.data != null) {
          allFlashcards.addAll(result.data!);
        }
      }

      if (allFlashcards.isEmpty) {
        _showErrorSnackBar('No flashcards to export');
        return;
      }

      // Export to Anki-compatible text format (tab-separated for Anki import)
      final buffer = StringBuffer();
      buffer.writeln('#separator:tab');
      buffer.writeln('#html:true');
      buffer.writeln('#tags column:3');
      buffer.writeln();

      for (final card in allFlashcards) {
        final front =
            card.displayContent.replaceAll('\t', ' ').replaceAll('\n', '<br>');
        final back =
            card.testContent.replaceAll('\t', ' ').replaceAll('\n', '<br>');
        final tags = card.tags.join(' ');
        buffer.writeln('$front\t$back\t$tags');
      }

      await _shareExportedContent(
          buffer.toString(), 'flashcards_anki.txt', 'text/plain');
      _showSuccessSnackBar(
          'Exported ${allFlashcards.length} cards for Anki import');
    } catch (e) {
      _showErrorSnackBar('Export failed: $e');
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  /// Share exported content as file
  Future<void> _shareExportedContent(
      String content, String filename, String mimeType) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$filename');
    await file.writeAsString(content);

    await Share.shareXFiles(
      [XFile(file.path, mimeType: mimeType)],
      subject: 'Flashcard Export',
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _navigateToKnowledgeGraph() {
    Navigator.pushNamed(context, '/analytics/knowledge-graph');
  }
}
