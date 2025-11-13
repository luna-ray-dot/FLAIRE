import 'package:flutter/material.dart';
import 'package:flaire/models/exam_template.dart';
import 'package:flaire/services/exam_template_service.dart';
import 'package:flaire/utils/logger.dart';
import 'package:flaire/screens/teacher/create_exam_template_screen.dart';

/// Screen for browsing, managing, and using exam templates
/// Teachers can search, filter, duplicate, and use templates for exam creation
class ExamTemplateLibraryScreen extends StatefulWidget {
  const ExamTemplateLibraryScreen({super.key});

  @override
  State<ExamTemplateLibraryScreen> createState() =>
      _ExamTemplateLibraryScreenState();
}

class _ExamTemplateLibraryScreenState extends State<ExamTemplateLibraryScreen>
    with SingleTickerProviderStateMixin {
  final ExamTemplateService _templateService = ExamTemplateService();

  late TabController _tabController;
  List<ExamTemplate> _myTemplates = [];
  List<ExamTemplate> _publicTemplates = [];
  List<ExamTemplate> _filteredTemplates = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String? _selectedSubject;
  String? _selectedDifficulty;
  bool _showFilters = false;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) {
        setState(() {
          _applyFilters();
        });
      }
    });
    _loadTemplates();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadTemplates() async {
    try {
      setState(() => _isLoading = true);

      final myTemplates = await _templateService.getMyTemplates();
      final publicTemplates = await _templateService.getPublicTemplates();

      setState(() {
        _myTemplates = myTemplates;
        _publicTemplates = publicTemplates;
        _applyFilters();
        _isLoading = false;
      });
    } catch (e) {
      Logger.error('Failed to load templates: $e');
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load templates: $e')),
        );
      }
    }
  }

  void _applyFilters() {
    final source = _tabController.index == 0 ? _myTemplates : _publicTemplates;

    var filtered = source;

    // Apply search query
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((t) => t.matchesSearch(_searchQuery)).toList();
    }

    // Apply filters
    if (_selectedSubject != null || _selectedDifficulty != null) {
      filtered = filtered
          .where((t) => t.matchesFilters(
                subject: _selectedSubject,
                difficulty: _selectedDifficulty,
              ))
          .toList();
    }

    setState(() => _filteredTemplates = filtered);
  }

  Future<void> _duplicateTemplate(ExamTemplate template) async {
    final newTitle = await _showDuplicateDialog(template.title);
    if (newTitle == null) return;

    try {
      await _templateService.duplicateTemplate(template.id, newTitle);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Template duplicated successfully!')),
        );
        _loadTemplates();
      }
    } catch (e) {
      Logger.error('Failed to duplicate template: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to duplicate: $e')),
        );
      }
    }
  }

  Future<void> _archiveTemplate(ExamTemplate template) async {
    final confirm = await _showConfirmDialog(
      'Archive Template',
      'Are you sure you want to archive "${template.title}"?',
    );

    if (confirm != true) return;

    try {
      await _templateService.archiveTemplate(template.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Template archived')),
        );
        _loadTemplates();
      }
    } catch (e) {
      Logger.error('Failed to archive template: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to archive: $e')),
        );
      }
    }
  }

  Future<void> _useTemplate(ExamTemplate template) async {
    // Increment usage count
    await _templateService.incrementTemplateUsage(template.id);

    // Navigate to exam creation with template data
    if (mounted) {
      Navigator.pop(context, template);
    }
  }

  Future<String?> _showDuplicateDialog(String originalTitle) async {
    final controller = TextEditingController(text: '$originalTitle (Copy)');

    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Duplicate Template'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'New Template Name',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Duplicate'),
          ),
        ],
      ),
    );
  }

  Future<bool?> _showConfirmDialog(String title, String message) async {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  void _showTemplatePreview(ExamTemplate template) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          width: 600,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      template.title,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                template.description,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 24),
              _buildPreviewInfoRow('Subject', template.subject),
              _buildPreviewInfoRow('Difficulty',
                  '${template.getDifficultyEmoji()} ${template.difficultyLevel}'),
              _buildPreviewInfoRow('Duration', '${template.duration} minutes'),
              _buildPreviewInfoRow('Questions', '${template.questions.length}'),
              _buildPreviewInfoRow('Total Points', '${template.totalPoints}'),
              _buildPreviewInfoRow('Usage Count', '${template.usageCount}'),
              const SizedBox(height: 24),
              const Text(
                'Question Types:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              ...template.getQuestionTypeDistribution().entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(left: 16, bottom: 4),
                      child: Text('• ${entry.key}: ${entry.value}'),
                    ),
                  ),
              const SizedBox(height: 24),
              if (template.tags.isNotEmpty) ...[
                const Text(
                  'Tags:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: template.tags
                      .map((tag) => Chip(label: Text(tag)))
                      .toList(),
                ),
                const SizedBox(height: 24),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _useTemplate(template);
                    },
                    child: const Text('Use Template'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Text(value),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Exam Template Library'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'My Templates'),
            Tab(text: 'Public Templates'),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          if (_showFilters) _buildFilterBar(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredTemplates.isEmpty
                    ? _buildEmptyState()
                    : _buildTemplateList(),
          ),
        ],
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton.extended(
              onPressed: () async {
                // Navigate to template creation screen
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CreateExamTemplateScreen(),
                  ),
                );
                if (result == true) {
                  _loadTemplates();
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('New Template'),
            )
          : null,
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search templates...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                            _applyFilters();
                          });
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                  _applyFilters();
                });
              },
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(
              _showFilters ? Icons.filter_alt : Icons.filter_alt_outlined,
            ),
            onPressed: () {
              setState(() => _showFilters = !_showFilters);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              value: _selectedSubject,
              decoration: const InputDecoration(
                labelText: 'Subject',
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('All')),
                ...['Math', 'Science', 'English', 'History', 'Programming']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s))),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedSubject = value;
                  _applyFilters();
                });
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonFormField<String>(
              value: _selectedDifficulty,
              decoration: const InputDecoration(
                labelText: 'Difficulty',
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('All')),
                ...['easy', 'medium', 'hard'].map((d) => DropdownMenuItem(
                    value: d,
                    child: Text(d[0].toUpperCase() + d.substring(1)))),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedDifficulty = value;
                  _applyFilters();
                });
              },
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () {
              setState(() {
                _selectedSubject = null;
                _selectedDifficulty = null;
                _applyFilters();
              });
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.description_outlined, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            _tabController.index == 0
                ? 'No templates yet'
                : 'No public templates found',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            _tabController.index == 0
                ? 'Create your first template to get started'
                : 'Check back later for community templates',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildTemplateList() {
    return RefreshIndicator(
      onRefresh: _loadTemplates,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _filteredTemplates.length,
        itemBuilder: (context, index) {
          final template = _filteredTemplates[index];
          return _buildTemplateCard(template);
        },
      ),
    );
  }

  Widget _buildTemplateCard(ExamTemplate template) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _showTemplatePreview(template),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      template.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (_tabController.index == 0)
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        switch (value) {
                          case 'use':
                            _useTemplate(template);
                            break;
                          case 'duplicate':
                            _duplicateTemplate(template);
                            break;
                          case 'archive':
                            _archiveTemplate(template);
                            break;
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'use',
                          child: Row(
                            children: [
                              Icon(Icons.check_circle_outline),
                              SizedBox(width: 8),
                              Text('Use Template'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'duplicate',
                          child: Row(
                            children: [
                              Icon(Icons.content_copy),
                              SizedBox(width: 8),
                              Text('Duplicate'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'archive',
                          child: Row(
                            children: [
                              Icon(Icons.archive_outlined),
                              SizedBox(width: 8),
                              Text('Archive'),
                            ],
                          ),
                        ),
                      ],
                    )
                  else
                    ElevatedButton.icon(
                      onPressed: () => _useTemplate(template),
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Use'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                template.description,
                style: TextStyle(color: Colors.grey[600]),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildInfoChip(
                    '${template.getDifficultyEmoji()} ${template.difficultyLevel}',
                    Colors.grey[300]!,
                  ),
                  const SizedBox(width: 8),
                  _buildInfoChip(
                    template.subject,
                    Colors.blue[100]!,
                  ),
                  const SizedBox(width: 8),
                  _buildInfoChip(
                    '${template.questions.length} questions',
                    Colors.grey[300]!,
                  ),
                  const SizedBox(width: 8),
                  _buildInfoChip(
                    '${template.duration} min',
                    Colors.grey[300]!,
                  ),
                  const Spacer(),
                  if (template.usageCount > 0)
                    Text(
                      '${template.usageCount} uses',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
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

  Widget _buildInfoChip(String label, Color backgroundColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 12),
      ),
    );
  }
}
