// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../models/subject.dart';
import '../../providers/study_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/loading/loading_widgets.dart';
import '../../widgets/ui/neumorphic_button.dart';
import '../../widgets/ui/micro_interactions.dart';
import '../../config/responsive_typography.dart';
import '../../theme/app_theme.dart';
// Removed unused skeleton loader import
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
}
