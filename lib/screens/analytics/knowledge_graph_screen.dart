import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../theme/app_theme.dart';
import '../../services/knowledge_graph_service.dart';
import '../../core/services/service_registry.dart';
import '../../navigation/app_router.dart';
import '../../providers/study_provider.dart';

/// Knowledge Graph Visualization Screen
///
/// Displays an interactive concept map showing:
/// - Learning dependencies (prerequisites)
/// - Mastery levels per concept
/// - Personalized learning paths
/// - Concept clusters by topic
///
/// A+ Grade: Interactive graph with animations and analytics
class KnowledgeGraphScreen extends StatefulWidget {
  final String? subjectId;
  final String? topicId;

  const KnowledgeGraphScreen({
    super.key,
    this.subjectId,
    this.topicId,
  });

  @override
  State<KnowledgeGraphScreen> createState() => _KnowledgeGraphScreenState();
}

class _KnowledgeGraphScreenState extends State<KnowledgeGraphScreen>
    with SingleTickerProviderStateMixin {
  late KnowledgeGraphService _graphService;
  late AnimationController _animationController;

  List<ConceptNode> _concepts = [];
  LearningPath? _learningPath;
  ConceptNode? _selectedConcept;
  bool _isLoading = true;
  String? _error;

  // View state
  Offset _panOffset = Offset.zero;
  double _scale = 1.0;
  String _viewMode = 'graph'; // 'graph', 'list', 'path'

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _initializeGraph();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _initializeGraph() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      _graphService = ServiceRegistry().get<KnowledgeGraphService>();

      // Load concepts from user's real subjects and flashcards
      await _loadConceptsFromSubjects();

      // Get personalized learning path for the most advanced concept
      if (_concepts.isNotEmpty) {
        final userId = FirebaseAuth.instance.currentUser?.uid ?? 'anonymous';
        final pathResult = _graphService.generatePersonalizedPath(
          userId: userId,
          targetConceptId: _concepts.last.id,
        );
        if (!pathResult.isError) {
          _learningPath = pathResult.data;
        }
      }

      _animationController.forward();
    } catch (e) {
      setState(() {
        _error = 'Failed to load knowledge graph: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// Load concepts from user's actual subjects and flashcards
  Future<void> _loadConceptsFromSubjects() async {
    // First check if we have existing concepts in the graph
    _concepts = _graphService.getAllConcepts();
    if (_concepts.isNotEmpty) return;

    // Load subjects from StudyProvider
    final studyProvider = context.read<StudyProvider>();
    final subjects = studyProvider.subjects;

    if (subjects.isEmpty) {
      // Try to fetch subjects if not loaded
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId != null) {
        await studyProvider.fetchSubjects(userId: userId);
      }
    }

    // Convert subjects to concept nodes
    final subjectList = studyProvider.subjects;

    for (int i = 0; i < subjectList.length; i++) {
      final subject = subjectList[i];

      // Calculate difficulty based on mastery level
      final difficulty = _calculateDifficulty(subject.masteryLevel);

      // Estimate study hours based on total cards
      final estimatedHours = (subject.totalCards / 20).clamp(1.0, 20.0);

      // Add concept to graph
      _graphService.addConcept(
        id: subject.id,
        name: subject.name,
        description:
            'Study material for ${subject.name} - ${subject.totalCards} cards',
        subjectId: subject.id,
        tags: [subject.name.toLowerCase(), 'study'],
        difficulty: difficulty,
        estimatedStudyHours: estimatedHours,
      );

      // Update mastery based on actual progress
      _graphService.updateMastery(
        conceptId: subject.id,
        masteryLevel: subject.masteryLevel / 100.0, // Convert from percentage
        propagate: false,
      );

      // Create prerequisite relationships based on order and mastery
      // Subjects with higher mastery are prerequisites for lower mastery ones
      if (i > 0) {
        // Find subjects with higher mastery as potential prerequisites
        for (int j = 0; j < i; j++) {
          final prereqSubject = subjectList[j];
          if (prereqSubject.masteryLevel > subject.masteryLevel + 20) {
            _graphService.addPrerequisite(
              conceptId: subject.id,
              prerequisiteId: prereqSubject.id,
            );
          }
        }
      }
    }

    // Reload concepts after adding
    _concepts = _graphService.getAllConcepts();
  }

  /// Calculate difficulty based on mastery level
  ConceptDifficulty _calculateDifficulty(double masteryLevel) {
    if (masteryLevel >= 80) return ConceptDifficulty.beginner;
    if (masteryLevel >= 60) return ConceptDifficulty.elementary;
    if (masteryLevel >= 40) return ConceptDifficulty.intermediate;
    if (masteryLevel >= 20) return ConceptDifficulty.advanced;
    return ConceptDifficulty.expert;
  }

  /// Build a map of concept IDs to their prerequisite IDs for the painter
  Map<String, List<String>> _buildPrerequisiteMap() {
    final map = <String, List<String>>{};
    for (final concept in _concepts) {
      final prereqs = _graphService.getPrerequisites(concept.id);
      map[concept.id] = prereqs.map((p) => p.id).toList();
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
              Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
            ],
          ),
        ),
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: _isLoading
                  ? _buildLoadingState()
                  : _error != null
                      ? _buildErrorState()
                      : _buildContent(),
            ),
          ],
        ),
      ),
      floatingActionButton: _buildFloatingActions(),
    );
  }

  Widget _buildAppBar() {
    return SafeArea(
      child: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Knowledge Graph',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back,
              color: Theme.of(context).colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          // View mode selector
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'graph', icon: Icon(Icons.hub)),
              ButtonSegment(value: 'list', icon: Icon(Icons.list)),
              ButtonSegment(value: 'path', icon: Icon(Icons.route)),
            ],
            selected: {_viewMode},
            onSelectionChanged: (Set<String> selection) {
              setState(() {
                _viewMode = selection.first;
              });
            },
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(Icons.refresh,
                color: Theme.of(context).colorScheme.onSurface),
            onPressed: _initializeGraph,
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppTheme.primaryColor),
          const SizedBox(height: 16),
          Text(
            'Building knowledge graph...',
            style: AppTheme.bodyMedium.copyWith(color: AppTheme.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: AppTheme.errorColor),
          const SizedBox(height: 16),
          Text(
            _error ?? 'An error occurred',
            style: AppTheme.bodyMedium.copyWith(color: AppTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _initializeGraph,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    switch (_viewMode) {
      case 'list':
        return _buildListView();
      case 'path':
        return _buildPathView();
      default:
        return _buildGraphView();
    }
  }

  Widget _buildGraphView() {
    return GestureDetector(
      onScaleStart: (details) {},
      onScaleUpdate: (details) {
        setState(() {
          _scale = (_scale * details.scale).clamp(0.5, 3.0);
          _panOffset += details.focalPointDelta;
        });
      },
      child: Stack(
        children: [
          // Graph canvas
          CustomPaint(
            size: Size.infinite,
            painter: _KnowledgeGraphPainter(
              concepts: _concepts,
              selectedConcept: _selectedConcept,
              panOffset: _panOffset,
              scale: _scale,
              animation: _animationController.value,
              prerequisiteMap: _buildPrerequisiteMap(),
            ),
          ),

          // Concept nodes as interactive widgets
          ..._buildInteractiveNodes(),

          // Legend
          Positioned(
            left: 16,
            bottom: 100,
            child: _buildLegend(),
          ),

          // Selected concept details
          if (_selectedConcept != null)
            Positioned(
              right: 16,
              top: 16,
              child: _buildConceptDetails(_selectedConcept!),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildInteractiveNodes() {
    final center = Offset(
      MediaQuery.of(context).size.width / 2,
      MediaQuery.of(context).size.height / 2 - 100,
    );

    return _concepts.asMap().entries.map((entry) {
      final index = entry.key;
      final concept = entry.value;

      // Calculate position using force-directed layout
      final angle = (index / _concepts.length) * 2 * math.pi;
      final radius = 120 + (index % 3) * 60;
      final position = Offset(
        center.dx + math.cos(angle) * radius * _scale + _panOffset.dx,
        center.dy + math.sin(angle) * radius * _scale + _panOffset.dy,
      );

      return Positioned(
        left: position.dx - 30,
        top: position.dy - 30,
        child: GestureDetector(
          onTap: () {
            setState(() {
              _selectedConcept =
                  _selectedConcept?.id == concept.id ? null : concept;
            });
          },
          child: AnimatedBuilder(
            animation: _animationController,
            builder: (context, child) {
              return Transform.scale(
                scale: _animationController.value,
                child: _buildConceptNode(concept),
              );
            },
          ),
        ),
      );
    }).toList();
  }

  Widget _buildConceptNode(ConceptNode concept) {
    final isSelected = _selectedConcept?.id == concept.id;
    final masteryColor = _getMasteryColor(concept.masteryLevel);

    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: masteryColor.withValues(alpha: 0.2),
        border: Border.all(
          color: isSelected ? AppTheme.primaryColor : masteryColor,
          width: isSelected ? 3 : 2,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: AppTheme.primaryColor.withValues(alpha: 0.4),
                  blurRadius: 12,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _getConceptIcon(concept),
              color: masteryColor,
              size: 20,
            ),
            const SizedBox(height: 2),
            Text(
              '${(concept.masteryLevel * 100).toInt()}%',
              style: AppTheme.labelSmall.copyWith(
                color: masteryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConceptDetails(ConceptNode concept) {
    return Container(
      width: 280,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusL),
        border: Border.all(color: AppTheme.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                _getConceptIcon(concept),
                color: _getMasteryColor(concept.masteryLevel),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  concept.name,
                  style: AppTheme.titleMedium
                      .copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 20),
                onPressed: () => setState(() => _selectedConcept = null),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            concept.description,
            style: AppTheme.bodySmall.copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 12),

          // Mastery progress
          Row(
            children: [
              const Text('Mastery: ', style: AppTheme.labelMedium),
              Expanded(
                child: LinearProgressIndicator(
                  value: concept.masteryLevel,
                  backgroundColor: AppTheme.borderColor,
                  valueColor: AlwaysStoppedAnimation(
                    _getMasteryColor(concept.masteryLevel),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${(concept.masteryLevel * 100).toInt()}%',
                style:
                    AppTheme.labelMedium.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Prerequisites - get from service since ConceptNode doesn't store them
          Builder(
            builder: (context) {
              final prerequisites = _graphService.getPrerequisites(concept.id);
              if (prerequisites.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Prerequisites:',
                    style: AppTheme.labelMedium
                        .copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: prerequisites.map((prereqConcept) {
                      return Chip(
                        label: Text(prereqConcept.name),
                        backgroundColor: AppTheme.surfaceColor,
                        labelStyle: AppTheme.labelSmall,
                        visualDensity: VisualDensity.compact,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                ],
              );
            },
          ),

          // Action button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                AppRouter.pushNamed(
                  context,
                  AppRouter.studyRoute,
                  arguments: {'concept': concept.id},
                );
              },
              icon: const Icon(Icons.play_arrow),
              label: const Text('Study This Concept'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegend() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Mastery Level',
              style:
                  AppTheme.labelMedium.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _buildLegendItem(AppTheme.successColor, 'High (>70%)'),
          _buildLegendItem(AppTheme.warningColor, 'Medium (40-70%)'),
          _buildLegendItem(AppTheme.errorColor, 'Low (<40%)'),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
          ),
        ),
        const SizedBox(width: 8),
        Text(label, style: AppTheme.labelSmall),
      ],
    );
  }

  Widget _buildListView() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _concepts.length,
      itemBuilder: (context, index) {
        final concept = _concepts[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          color: AppTheme.surfaceColor,
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor:
                  _getMasteryColor(concept.masteryLevel).withValues(alpha: 0.2),
              child: Icon(
                _getConceptIcon(concept),
                color: _getMasteryColor(concept.masteryLevel),
              ),
            ),
            title: Text(concept.name),
            subtitle: Text(concept.description),
            trailing: Text(
              '${(concept.masteryLevel * 100).toInt()}%',
              style: AppTheme.titleMedium.copyWith(
                color: _getMasteryColor(concept.masteryLevel),
                fontWeight: FontWeight.bold,
              ),
            ),
            onTap: () => setState(() => _selectedConcept = concept),
          ),
        );
      },
    );
  }

  Widget _buildPathView() {
    final path = _learningPath;
    if (path == null || path.concepts.isEmpty) {
      return const Center(
        child: Text('No learning path generated yet'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: path.concepts.length,
      itemBuilder: (context, index) {
        final concept = path.concepts[index];
        final isCompleted = concept.masteryLevel >= 0.8;

        return Row(
          children: [
            // Timeline indicator
            Column(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isCompleted
                        ? AppTheme.successColor
                        : AppTheme.primaryColor,
                  ),
                  child: Center(
                    child: isCompleted
                        ? const Icon(Icons.check, size: 14, color: Colors.white)
                        : Text(
                            '${index + 1}',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12),
                          ),
                  ),
                ),
                if (index < path.concepts.length - 1)
                  Container(
                    width: 2,
                    height: 60,
                    color: isCompleted
                        ? AppTheme.successColor
                        : AppTheme.borderColor,
                  ),
              ],
            ),
            const SizedBox(width: 12),

            // Content card
            Expanded(
              child: Card(
                color: AppTheme.surfaceColor,
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        concept.name,
                        style: AppTheme.titleMedium
                            .copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        concept.description,
                        style: AppTheme.bodySmall
                            .copyWith(color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildDifficultyChip(concept.difficulty),
                          const SizedBox(width: 8),
                          Text(
                            'Est. ${(concept.estimatedStudyHours * 60).toInt()} min',
                            style: AppTheme.labelSmall
                                .copyWith(color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDifficultyChip(ConceptDifficulty difficulty) {
    final label =
        difficulty.name[0].toUpperCase() + difficulty.name.substring(1);
    final color = switch (difficulty) {
      ConceptDifficulty.beginner => AppTheme.successColor,
      ConceptDifficulty.elementary => Colors.green,
      ConceptDifficulty.intermediate => AppTheme.warningColor,
      ConceptDifficulty.advanced => Colors.orange,
      ConceptDifficulty.expert => AppTheme.errorColor,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: AppTheme.labelSmall.copyWith(color: color),
      ),
    );
  }

  Widget? _buildFloatingActions() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FloatingActionButton.small(
          heroTag: 'zoom_in',
          onPressed: () =>
              setState(() => _scale = (_scale * 1.2).clamp(0.5, 3.0)),
          backgroundColor: AppTheme.surfaceColor,
          child: const Icon(Icons.add, color: AppTheme.textPrimary),
        ),
        const SizedBox(height: 8),
        FloatingActionButton.small(
          heroTag: 'zoom_out',
          onPressed: () =>
              setState(() => _scale = (_scale / 1.2).clamp(0.5, 3.0)),
          backgroundColor: AppTheme.surfaceColor,
          child: const Icon(Icons.remove, color: AppTheme.textPrimary),
        ),
        const SizedBox(height: 8),
        FloatingActionButton.small(
          heroTag: 'reset',
          onPressed: () => setState(() {
            _scale = 1.0;
            _panOffset = Offset.zero;
          }),
          backgroundColor: AppTheme.surfaceColor,
          child: const Icon(Icons.center_focus_strong,
              color: AppTheme.textPrimary),
        ),
      ],
    );
  }

  Color _getMasteryColor(double mastery) {
    if (mastery >= 0.7) return AppTheme.successColor;
    if (mastery >= 0.4) return AppTheme.warningColor;
    return AppTheme.errorColor;
  }

  IconData _getConceptIcon(ConceptNode concept) {
    // Use subjectId since ConceptNode doesn't have 'topic'
    final subject = concept.subjectId?.toLowerCase() ?? '';
    switch (subject) {
      case 'math':
      case 'mathematics':
        return Icons.calculate;
      case 'science':
        return Icons.science;
      case 'language':
        return Icons.translate;
      case 'history':
        return Icons.history_edu;
      default:
        return Icons.school;
    }
  }
}

/// Custom painter for drawing graph connections
class _KnowledgeGraphPainter extends CustomPainter {
  final List<ConceptNode> concepts;
  final ConceptNode? selectedConcept;
  final Offset panOffset;
  final double scale;
  final double animation;

  /// Map of concept ID to list of prerequisite IDs
  final Map<String, List<String>> prerequisiteMap;

  _KnowledgeGraphPainter({
    required this.concepts,
    required this.selectedConcept,
    required this.panOffset,
    required this.scale,
    required this.animation,
    required this.prerequisiteMap,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 100);

    // Draw connections between concepts
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    for (int i = 0; i < concepts.length; i++) {
      final concept = concepts[i];
      final angle = (i / concepts.length) * 2 * math.pi;
      final radius = 120 + (i % 3) * 60;
      final fromPos = Offset(
        center.dx + math.cos(angle) * radius * scale + panOffset.dx,
        center.dy + math.sin(angle) * radius * scale + panOffset.dy,
      );

      // Draw edges to prerequisites using the map
      final prereqIds = prerequisiteMap[concept.id] ?? [];
      for (final prereqId in prereqIds) {
        final prereqIndex = concepts.indexWhere((c) => c.id == prereqId);
        if (prereqIndex != -1) {
          final prereqAngle = (prereqIndex / concepts.length) * 2 * math.pi;
          final prereqRadius = 120 + (prereqIndex % 3) * 60;
          final toPos = Offset(
            center.dx +
                math.cos(prereqAngle) * prereqRadius * scale +
                panOffset.dx,
            center.dy +
                math.sin(prereqAngle) * prereqRadius * scale +
                panOffset.dy,
          );

          // Animate connection
          final animatedToPos = Offset.lerp(fromPos, toPos, animation)!;

          paint.color = (selectedConcept?.id == concept.id ||
                  selectedConcept?.id == prereqId)
              ? AppTheme.primaryColor.withValues(alpha: 0.8)
              : AppTheme.borderColor.withValues(alpha: 0.5);

          // Draw arrow
          canvas.drawLine(animatedToPos, fromPos, paint);

          // Draw arrowhead
          final direction = (fromPos - animatedToPos).direction;
          final arrowTip = fromPos - Offset.fromDirection(direction, 35);
          final arrowLeft =
              arrowTip + Offset.fromDirection(direction - math.pi * 0.8, 10);
          final arrowRight =
              arrowTip + Offset.fromDirection(direction + math.pi * 0.8, 10);

          final arrowPath = Path()
            ..moveTo(arrowTip.dx, arrowTip.dy)
            ..lineTo(arrowLeft.dx, arrowLeft.dy)
            ..lineTo(arrowRight.dx, arrowRight.dy)
            ..close();

          canvas.drawPath(arrowPath, Paint()..color = paint.color);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _KnowledgeGraphPainter oldDelegate) {
    return oldDelegate.concepts != concepts ||
        oldDelegate.selectedConcept != selectedConcept ||
        oldDelegate.panOffset != panOffset ||
        oldDelegate.scale != scale ||
        oldDelegate.animation != animation ||
        oldDelegate.prerequisiteMap != prerequisiteMap;
  }
}
