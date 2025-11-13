import 'package:flutter/material.dart';
import 'package:flaire/models/question_bank.dart';
import 'package:flaire/services/question_bank_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Question Bank Screen
/// Displays and manages question banks with search, filter, and CRUD operations
class QuestionBankScreen extends StatefulWidget {
  const QuestionBankScreen({Key? key}) : super(key: key);

  @override
  State<QuestionBankScreen> createState() => _QuestionBankScreenState();
}

class _QuestionBankScreenState extends State<QuestionBankScreen> {
  final QuestionBankService _service = QuestionBankService();
  final TextEditingController _searchController = TextEditingController();

  List<QuestionBank> _allBanks = [];
  List<QuestionBank> _filteredBanks = [];
  List<String> _availableCategories = [];
  List<String> _availableTags = [];

  String? _selectedCategory;
  String? _selectedDifficulty;
  String? _selectedTag;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadQuestionBanks();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Load question banks from Firestore
  Future<void> _loadQuestionBanks() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not logged in');
      }

      final banks = await _service.getUserQuestionBanks(userId);
      final categories = await _service.getUserCategories(userId);
      final tags = await _service.getUserTags(userId);

      setState(() {
        _allBanks = banks;
        _filteredBanks = banks;
        _availableCategories = categories;
        _availableTags = tags;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  /// Apply search and filters
  void _applyFilters() {
    final query = _searchController.text.toLowerCase();

    setState(() {
      _filteredBanks = _allBanks.where((bank) {
        // Search filter
        final matchesSearch = query.isEmpty ||
            bank.name.toLowerCase().contains(query) ||
            bank.description.toLowerCase().contains(query);

        // Category filter
        final matchesCategory =
            _selectedCategory == null || bank.category == _selectedCategory;

        // Difficulty filter
        final matchesDifficulty = _selectedDifficulty == null ||
            bank.difficulty == _selectedDifficulty;

        // Tag filter
        final matchesTag =
            _selectedTag == null || bank.tags.contains(_selectedTag);

        return matchesSearch &&
            matchesCategory &&
            matchesDifficulty &&
            matchesTag;
      }).toList();
    });
  }

  /// Clear all filters
  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _selectedCategory = null;
      _selectedDifficulty = null;
      _selectedTag = null;
      _filteredBanks = _allBanks;
    });
  }

  /// Delete a question bank
  Future<void> _deleteQuestionBank(QuestionBank bank) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Question Bank'),
        content: Text('Are you sure you want to delete "${bank.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _service.deleteQuestionBank(bank.id);
        _loadQuestionBanks();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Question bank deleted successfully')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Question Banks'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadQuestionBanks,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              // Navigate to create question bank screen
              // Navigator.push(context, MaterialPageRoute(builder: (context) => CreateQuestionBankScreen()));
            },
            tooltip: 'Create New Bank',
          ),
        ],
      ),
      body: Column(
        children: [
          // Search and filter bar
          _buildSearchAndFilterBar(),

          // Active filters display
          if (_selectedCategory != null ||
              _selectedDifficulty != null ||
              _selectedTag != null)
            _buildActiveFilters(),

          // Question banks list
          Expanded(
            child: _buildQuestionBanksList(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // Show import options dialog
          _showImportOptionsDialog();
        },
        icon: const Icon(Icons.upload_file),
        label: const Text('Import'),
      ),
    );
  }

  /// Build search and filter bar
  Widget _buildSearchAndFilterBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Search field
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search question banks...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        _applyFilters();
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Colors.grey[50],
            ),
            onChanged: (_) => _applyFilters(),
          ),

          const SizedBox(height: 12),

          // Filter chips
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      // Category filter
                      _buildFilterChip(
                        label: _selectedCategory ?? 'Category',
                        icon: Icons.category,
                        isSelected: _selectedCategory != null,
                        onPressed: () => _showCategoryFilterDialog(),
                      ),
                      const SizedBox(width: 8),

                      // Difficulty filter
                      _buildFilterChip(
                        label: _selectedDifficulty ?? 'Difficulty',
                        icon: Icons.trending_up,
                        isSelected: _selectedDifficulty != null,
                        onPressed: () => _showDifficultyFilterDialog(),
                      ),
                      const SizedBox(width: 8),

                      // Tag filter
                      _buildFilterChip(
                        label: _selectedTag ?? 'Tags',
                        icon: Icons.label,
                        isSelected: _selectedTag != null,
                        onPressed: () => _showTagFilterDialog(),
                      ),
                      const SizedBox(width: 8),

                      // Clear filters button
                      if (_selectedCategory != null ||
                          _selectedDifficulty != null ||
                          _selectedTag != null)
                        TextButton.icon(
                          onPressed: _clearFilters,
                          icon: const Icon(Icons.clear_all),
                          label: const Text('Clear'),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Build filter chip
  Widget _buildFilterChip({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onPressed,
  }) {
    return ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      backgroundColor: isSelected ? Colors.blue[100] : Colors.grey[100],
      onPressed: onPressed,
    );
  }

  /// Build active filters display
  Widget _buildActiveFilters() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.blue[50],
      child: Row(
        children: [
          const Text(
            'Active filters:',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (_selectedCategory != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Chip(
                        label: Text(_selectedCategory!),
                        deleteIcon: const Icon(Icons.close, size: 16),
                        onDeleted: () {
                          setState(() => _selectedCategory = null);
                          _applyFilters();
                        },
                      ),
                    ),
                  if (_selectedDifficulty != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Chip(
                        label: Text(_selectedDifficulty!),
                        deleteIcon: const Icon(Icons.close, size: 16),
                        onDeleted: () {
                          setState(() => _selectedDifficulty = null);
                          _applyFilters();
                        },
                      ),
                    ),
                  if (_selectedTag != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Chip(
                        label: Text(_selectedTag!),
                        deleteIcon: const Icon(Icons.close, size: 16),
                        onDeleted: () {
                          setState(() => _selectedTag = null);
                          _applyFilters();
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build question banks list
  Widget _buildQuestionBanksList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(_errorMessage!),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadQuestionBanks,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_filteredBanks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.folder_open, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              _allBanks.isEmpty
                  ? 'No question banks yet'
                  : 'No question banks match your filters',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
            if (_allBanks.isEmpty)
              const Text(
                'Create your first question bank to get started',
                style: TextStyle(color: Colors.grey),
              ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _filteredBanks.length,
      itemBuilder: (context, index) {
        return _buildQuestionBankCard(_filteredBanks[index]);
      },
    );
  }

  /// Build question bank card
  Widget _buildQuestionBankCard(QuestionBank bank) {
    final difficultyColor = QuestionBank.getDifficultyColor(bank.difficulty);
    final difficultyIcon = QuestionBank.getDifficultyIcon(bank.difficulty);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              difficultyColor.withOpacity(0.1),
              difficultyColor.withOpacity(0.05),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with title and actions
            ListTile(
              contentPadding: const EdgeInsets.all(16),
              title: Text(
                bank.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    bank.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(difficultyIcon, size: 16, color: difficultyColor),
                      const SizedBox(width: 4),
                      Text(
                        bank.difficulty.toUpperCase(),
                        style: TextStyle(
                          color: difficultyColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Icon(Icons.quiz, size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(
                        '${bank.questionCount} questions',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ],
              ),
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      // Navigate to edit screen
                      break;
                    case 'duplicate':
                      _duplicateQuestionBank(bank);
                      break;
                    case 'delete':
                      _deleteQuestionBank(bank);
                      break;
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit, size: 18),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'duplicate',
                    child: Row(
                      children: [
                        Icon(Icons.content_copy, size: 18),
                        SizedBox(width: 8),
                        Text('Duplicate'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete, size: 18, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Delete', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Tags and category
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  // Category chip
                  Chip(
                    label: Text(bank.category),
                    backgroundColor: Colors.blue[100],
                    labelStyle: const TextStyle(fontSize: 12),
                  ),
                  // Tag chips
                  ...bank.tags.map((tag) => Chip(
                        label: Text(tag),
                        backgroundColor: Colors.grey[200],
                        labelStyle: const TextStyle(fontSize: 12),
                      )),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Footer with stats and actions
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.5),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(Icons.star, size: 16, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Text(
                          '${bank.usageCount} uses',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        const SizedBox(width: 16),
                        Icon(Icons.score, size: 16, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Text(
                          '${bank.totalPoints.round()} pts',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      // Navigate to question bank details
                    },
                    icon: const Icon(Icons.visibility, size: 16),
                    label: const Text('View'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: difficultyColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Show category filter dialog
  void _showCategoryFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter by Category'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('All Categories'),
                leading: Radio<String?>(
                  value: null,
                  groupValue: _selectedCategory,
                  onChanged: (value) {
                    setState(() => _selectedCategory = value);
                    _applyFilters();
                    Navigator.pop(context);
                  },
                ),
                onTap: () {
                  setState(() => _selectedCategory = null);
                  _applyFilters();
                  Navigator.pop(context);
                },
              ),
              ..._availableCategories.map((category) => ListTile(
                    title: Text(category),
                    leading: Radio<String?>(
                      value: category,
                      groupValue: _selectedCategory,
                      onChanged: (value) {
                        setState(() => _selectedCategory = value);
                        _applyFilters();
                        Navigator.pop(context);
                      },
                    ),
                    onTap: () {
                      setState(() => _selectedCategory = category);
                      _applyFilters();
                      Navigator.pop(context);
                    },
                  )),
            ],
          ),
        ),
      ),
    );
  }

  /// Show difficulty filter dialog
  void _showDifficultyFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter by Difficulty'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('All Difficulties'),
              leading: Radio<String?>(
                value: null,
                groupValue: _selectedDifficulty,
                onChanged: (value) {
                  setState(() => _selectedDifficulty = value);
                  _applyFilters();
                  Navigator.pop(context);
                },
              ),
              onTap: () {
                setState(() => _selectedDifficulty = null);
                _applyFilters();
                Navigator.pop(context);
              },
            ),
            ...['easy', 'medium', 'hard'].map((difficulty) => ListTile(
                  title: Text(difficulty.toUpperCase()),
                  leading: Radio<String?>(
                    value: difficulty,
                    groupValue: _selectedDifficulty,
                    onChanged: (value) {
                      setState(() => _selectedDifficulty = value);
                      _applyFilters();
                      Navigator.pop(context);
                    },
                  ),
                  trailing: Icon(
                    QuestionBank.getDifficultyIcon(difficulty),
                    color: QuestionBank.getDifficultyColor(difficulty),
                  ),
                  onTap: () {
                    setState(() => _selectedDifficulty = difficulty);
                    _applyFilters();
                    Navigator.pop(context);
                  },
                )),
          ],
        ),
      ),
    );
  }

  /// Show tag filter dialog
  void _showTagFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter by Tag'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('All Tags'),
                leading: Radio<String?>(
                  value: null,
                  groupValue: _selectedTag,
                  onChanged: (value) {
                    setState(() => _selectedTag = value);
                    _applyFilters();
                    Navigator.pop(context);
                  },
                ),
                onTap: () {
                  setState(() => _selectedTag = null);
                  _applyFilters();
                  Navigator.pop(context);
                },
              ),
              ..._availableTags.map((tag) => ListTile(
                    title: Text(tag),
                    leading: Radio<String?>(
                      value: tag,
                      groupValue: _selectedTag,
                      onChanged: (value) {
                        setState(() => _selectedTag = value);
                        _applyFilters();
                        Navigator.pop(context);
                      },
                    ),
                    onTap: () {
                      setState(() => _selectedTag = tag);
                      _applyFilters();
                      Navigator.pop(context);
                    },
                  )),
            ],
          ),
        ),
      ),
    );
  }

  /// Show import options dialog
  void _showImportOptionsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import Questions'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.description),
              title: const Text('Import from CSV'),
              subtitle: const Text('Comma-separated values file'),
              onTap: () {
                Navigator.pop(context);
                // Implement CSV import
              },
            ),
            ListTile(
              leading: const Icon(Icons.table_chart),
              title: const Text('Import from Excel'),
              subtitle: const Text('Excel spreadsheet (.xlsx)'),
              onTap: () {
                Navigator.pop(context);
                // Implement Excel import
              },
            ),
            ListTile(
              leading: const Icon(Icons.code),
              title: const Text('Import from QTI'),
              subtitle: const Text('Question & Test Interoperability format'),
              onTap: () {
                Navigator.pop(context);
                // Implement QTI import
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Duplicate a question bank
  Future<void> _duplicateQuestionBank(QuestionBank bank) async {
    final nameController = TextEditingController(text: '${bank.name} (Copy)');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Duplicate Question Bank'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'New Bank Name',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Duplicate'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final userId = FirebaseAuth.instance.currentUser?.uid;
        if (userId == null) {
          throw Exception('User not logged in');
        }

        await _service.duplicateQuestionBank(
          bank.id,
          userId,
          nameController.text,
        );

        _loadQuestionBanks();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Question bank duplicated successfully')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to duplicate: $e')),
        );
      }
    }

    nameController.dispose();
  }
}
