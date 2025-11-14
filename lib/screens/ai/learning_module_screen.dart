// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:open_file/open_file.dart';
import '../../services/advanced_ai_service.dart';
import '../../models/ai_models.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

/// Screen for viewing and interacting with a single learning module
/// within a learning path. Displays module content, resources,
/// progress, and allows marking completion.
class LearningModuleScreen extends StatefulWidget {
  const LearningModuleScreen({
    super.key,
    required this.path,
    required this.module,
    required this.moduleIndex,
  });

  final LearningPath path;
  final LearningModule module;
  final int moduleIndex;

  @override
  State<LearningModuleScreen> createState() => _LearningModuleScreenState();
}

class _LearningModuleScreenState extends State<LearningModuleScreen> {
  bool _isLoading = false;
  bool _showNotes = false;
  final TextEditingController _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadModuleNotes();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  /// Load existing notes from Firestore when screen initializes
  Future<void> _loadModuleNotes() async {
    try {
      final service = context.read<AdvancedAIService>();
      final notes = await service.loadModuleNotes(
        pathId: widget.path.id,
        moduleId: widget.module.id,
      );

      if (notes != null && mounted) {
        setState(() {
          _notesController.text = notes;
        });
      }
    } catch (e) {
      // Silently fail - notes loading is not critical
      // User can still create new notes
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Module ${widget.moduleIndex + 1}',
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.notes, color: Colors.white),
            onPressed: () => setState(() => _showNotes = !_showNotes),
            tooltip: 'Toggle Notes',
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: _isLoading
            ? const LoadingWidget()
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildModuleHeader(),
                    const SizedBox(height: 24),
                    _buildModuleInfo(),
                    const SizedBox(height: 24),
                    _buildTopicsSection(),
                    const SizedBox(height: 24),
                    _buildResourcesSection(),
                    const SizedBox(height: 24),
                    _buildPrerequisitesSection(),
                    if (_showNotes) ...[
                      const SizedBox(height: 24),
                      _buildNotesSection(),
                    ],
                    const SizedBox(height: 24),
                    _buildActionButtons(),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildModuleHeader() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: _getStatusColor().withValues(alpha: 0.1),
                  ),
                  child: Center(
                    child: Text(
                      '${widget.moduleIndex + 1}',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: _getStatusColor(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.module.title,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.path.subject,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: Colors.grey[600],
                                ),
                      ),
                    ],
                  ),
                ),
                if (widget.module.completed)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_circle,
                          color: Colors.green,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'COMPLETED',
                          style: TextStyle(
                            color: Colors.green,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              widget.module.description,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildInfoChip(
                    '${widget.module.estimatedDuration} min', Icons.schedule),
                const SizedBox(width: 8),
                _buildInfoChip(widget.module.difficulty, Icons.trending_up),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.grey[600]),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModuleInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Module Information',
              style: ResponsiveTypography.headline2(context)
                  .copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildInfoRow(
                'Duration', '${widget.module.estimatedDuration} minutes'),
            _buildInfoRow(
                'Difficulty', _getDifficultyText(widget.module.difficulty)),
            _buildInfoRow('Topics', '${widget.module.topics.length} topics'),
            _buildInfoRow(
                'Resources', '${widget.module.resources.length} resources'),
            _buildInfoRow(
                'Prerequisites', '${widget.module.prerequisites.length} items'),
            if (widget.module.completedAt != null)
              _buildInfoRow(
                  'Completed On', _formatDateTime(widget.module.completedAt!)),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[600],
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopicsSection() {
    if (widget.module.topics.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.topic, color: Colors.blue),
                const SizedBox(width: 8),
                Text(
                  'Topics Covered',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...widget.module.topics.asMap().entries.map((entry) {
              final index = entry.key;
              final topic = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        topic,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildResourcesSection() {
    if (widget.module.resources.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(Icons.folder_open, size: 48, color: Colors.grey[400]),
              const SizedBox(height: 8),
              Text(
                'No resources available yet',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.library_books, color: Colors.green),
                const SizedBox(width: 8),
                Text(
                  'Learning Resources',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...widget.module.resources.map((resource) {
              return _buildResourceItem(resource);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildResourceItem(String resource) {
    final IconData icon;
    final Color color;

    if (resource.contains('video') || resource.contains('watch')) {
      icon = Icons.play_circle;
      color = Colors.red;
    } else if (resource.contains('pdf') || resource.contains('document')) {
      icon = Icons.picture_as_pdf;
      color = Colors.orange;
    } else if (resource.contains('quiz') || resource.contains('exercise')) {
      icon = Icons.quiz;
      color = Colors.purple;
    } else if (resource.contains('link') || resource.contains('http')) {
      icon = Icons.link;
      color = Colors.blue;
    } else {
      icon = Icons.description;
      color = Colors.grey;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              resource,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.open_in_new, size: 16),
            onPressed: () => _openResource(resource),
          ),
        ],
      ),
    );
  }

  Widget _buildPrerequisitesSection() {
    if (widget.module.prerequisites.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.lock_outline, color: Colors.orange),
                const SizedBox(width: 8),
                Text(
                  'Prerequisites',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Complete these before starting this module',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 16),
            ...widget.module.prerequisites.map((prerequisite) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: Colors.orange.withValues(alpha: 0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline,
                        color: Colors.orange, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        prerequisite,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildNotesSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.note, color: Colors.indigo),
                const SizedBox(width: 8),
                Text(
                  'Your Notes',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notesController,
              maxLines: 8,
              decoration: InputDecoration(
                hintText: 'Add your notes here...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                filled: true,
                fillColor: Colors.grey[50],
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: _saveNotes,
                icon: const Icon(Icons.save),
                label: const Text('Save Notes'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!widget.module.completed)
              ElevatedButton.icon(
                onPressed: _markAsComplete,
                icon: const Icon(Icons.check_circle),
                label: const Text('Mark as Complete'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(16),
                ),
              )
            else
              ElevatedButton.icon(
                onPressed: _markAsIncomplete,
                icon: const Icon(Icons.refresh),
                label: const Text('Mark as Incomplete'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(16),
                ),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (widget.moduleIndex > 0)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _goToPreviousModule,
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Previous'),
                    ),
                  ),
                if (widget.moduleIndex > 0 &&
                    widget.moduleIndex < widget.path.modules.length - 1)
                  const SizedBox(width: 8),
                if (widget.moduleIndex < widget.path.modules.length - 1)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _goToNextModule,
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text('Next'),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _markAsComplete() async {
    setState(() => _isLoading = true);

    try {
      final service = context.read<AdvancedAIService>();
      await service.markModuleComplete(widget.path.id, widget.module.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Module marked as complete!')),
        );
        Navigator.of(context).pop(true); // Return true to refresh parent
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to mark module complete: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _markAsIncomplete() async {
    setState(() => _isLoading = true);

    try {
      final service = context.read<AdvancedAIService>();
      await service.markModuleIncomplete(widget.path.id, widget.module.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Module marked as incomplete')),
        );
        Navigator.of(context).pop(true); // Return true to refresh parent
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to mark module incomplete: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _goToPreviousModule() {
    if (widget.moduleIndex > 0) {
      final previousModule = widget.path.modules[widget.moduleIndex - 1];
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => LearningModuleScreen(
            path: widget.path,
            module: previousModule,
            moduleIndex: widget.moduleIndex - 1,
          ),
        ),
      );
    }
  }

  void _goToNextModule() {
    if (widget.moduleIndex < widget.path.modules.length - 1) {
      final nextModule = widget.path.modules[widget.moduleIndex + 1];
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => LearningModuleScreen(
            path: widget.path,
            module: nextModule,
            moduleIndex: widget.moduleIndex + 1,
          ),
        ),
      );
    }
  }

  void _openResource(String resource) async {
    try {
      // Determine resource type and open accordingly
      if (resource.startsWith('http://') || resource.startsWith('https://')) {
        // It's a URL - open in browser
        final uri = Uri.parse(resource);
        if (await canLaunchUrl(uri)) {
          await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Opening resource in browser...')),
            );
          }
        } else {
          throw Exception('Could not launch URL');
        }
      } else if (resource.endsWith('.pdf') ||
          resource.endsWith('.docx') ||
          resource.endsWith('.xlsx') ||
          resource.endsWith('.txt') ||
          resource.endsWith('.mp4') ||
          resource.endsWith('.mp3')) {
        // It's a file path - attempt to open with default app
        final result = await OpenFile.open(resource);
        if (mounted) {
          if (result.type == ResultType.done) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Opening file...')),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Could not open file: ${result.message}')),
            );
          }
        }
      } else {
        // Unknown format - show info message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Resource: $resource'),
              action: SnackBarAction(
                label: 'Copy',
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: resource));
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Copied to clipboard!'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  }
                },
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to open resource: $e')),
        );
      }
    }
  }

  void _saveNotes() async {
    final notes = _notesController.text.trim();

    if (notes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add some notes first')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final service = context.read<AdvancedAIService>();

      // Save notes to Firestore (stored in module_notes subcollection)
      await service.saveModuleNotes(
        pathId: widget.path.id,
        moduleId: widget.module.id,
        notes: notes,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notes saved successfully!'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save notes: $e'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Color _getStatusColor() {
    if (widget.module.completed) {
      return Colors.green;
    } else {
      return Colors.blue;
    }
  }

  String _getDifficultyText(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return '⭐ Easy';
      case 'medium':
        return '⭐⭐ Medium';
      case 'hard':
        return '⭐⭐⭐ Hard';
      default:
        return difficulty;
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} at ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
