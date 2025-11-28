import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flaire/models/question_bank.dart';
import 'package:flaire/services/exam/question_bank_service.dart';
import 'package:flaire/widgets/universal/universal_question_flashcard.dart';

class QuestionBankScreen extends StatefulWidget {
  const QuestionBankScreen({super.key});

  @override
  State<QuestionBankScreen> createState() => _QuestionBankScreenState();
}

class _QuestionBankScreenState extends State<QuestionBankScreen> {
  final QuestionBankService _service = QuestionBankService();
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String? _selectedCategory;
  String? _selectedDifficulty;
  bool _showPublicBanks = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1D1E33),
        elevation: 0,
        title: const Text(
          'Question Banks',
          style: TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle, color: Color(0xFFEB1555)),
            tooltip: 'Create Question Bank',
            onPressed: () => _showCreateDialog(),
          ),
          IconButton(
            icon: Icon(
              _showPublicBanks ? Icons.lock_open : Icons.lock,
              color: Colors.white70,
            ),
            tooltip: _showPublicBanks ? 'Show My Banks' : 'Show Public Banks',
            onPressed: () {
              setState(() {
                _showPublicBanks = !_showPublicBanks;
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          _buildFilterChips(),
          Expanded(child: _buildQuestionBankList()),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1D1E33),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Search question banks...',
          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
          prefixIcon: const Icon(Icons.search, color: Color(0xFFEB1555)),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.white70),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                    });
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
      ),
    );
  }

  Widget _buildFilterChips() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _buildFilterChip(
            label: 'All Categories',
            selected: _selectedCategory == null,
            onTap: () => setState(() => _selectedCategory = null),
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Math',
            selected: _selectedCategory == 'Math',
            onTap: () => setState(() => _selectedCategory = 'Math'),
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Science',
            selected: _selectedCategory == 'Science',
            onTap: () => setState(() => _selectedCategory = 'Science'),
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Programming',
            selected: _selectedCategory == 'Programming',
            onTap: () => setState(() => _selectedCategory = 'Programming'),
          ),
          const SizedBox(width: 16),
          _buildFilterChip(
            label: 'Easy',
            color: const Color(0xFF4CAF50),
            selected: _selectedDifficulty == 'easy',
            onTap: () => setState(() => _selectedDifficulty = 'easy'),
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Medium',
            color: const Color(0xFFFF9800),
            selected: _selectedDifficulty == 'medium',
            onTap: () => setState(() => _selectedDifficulty = 'medium'),
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            label: 'Hard',
            color: const Color(0xFFF44336),
            selected: _selectedDifficulty == 'hard',
            onTap: () => setState(() => _selectedDifficulty = 'hard'),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    Color? color,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? (color ?? const Color(0xFFEB1555))
              : const Color(0xFF1D1E33),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? (color ?? const Color(0xFFEB1555))
                : Colors.white.withValues(alpha: 0.2),
            width: 2,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white70,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionBankList() {
    final userId = FirebaseAuth.instance.currentUser?.uid ?? '';
    return StreamBuilder<List<QuestionBank>>(
      stream: _showPublicBanks
          ? _service.getPublicQuestionBanksStream()
          : _service.getMyQuestionBanksStream(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFEB1555)),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error: ${snapshot.error}',
              style: const TextStyle(color: Colors.red),
            ),
          );
        }

        var banks = snapshot.data ?? [];

        // Apply search filter
        if (_searchQuery.isNotEmpty) {
          final lowerQuery = _searchQuery.toLowerCase();
          banks = banks.where((bank) {
            return bank.name.toLowerCase().contains(lowerQuery) ||
                bank.description.toLowerCase().contains(lowerQuery) ||
                bank.tags.any((tag) => tag.toLowerCase().contains(lowerQuery));
          }).toList();
        }

        // Apply category filter
        if (_selectedCategory != null) {
          banks = banks
              .where((bank) => bank.category == _selectedCategory)
              .toList();
        }

        // Apply difficulty filter
        if (_selectedDifficulty != null) {
          banks = banks
              .where((bank) => bank.difficulty == _selectedDifficulty)
              .toList();
        }

        if (banks.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _showPublicBanks ? Icons.public_off : Icons.inbox,
                  size: 64,
                  color: Colors.white.withValues(alpha: 0.3),
                ),
                const SizedBox(height: 16),
                Text(
                  _showPublicBanks
                      ? 'No public question banks available'
                      : 'No question banks yet',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 18,
                  ),
                ),
                if (!_showPublicBanks) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => _showCreateDialog(),
                    icon: const Icon(Icons.add, color: Color(0xFFEB1555)),
                    label: const Text(
                      'Create Your First Question Bank',
                      style: TextStyle(color: Color(0xFFEB1555)),
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: banks.length,
          itemBuilder: (context, index) {
            return _buildQuestionBankCard(banks[index]);
          },
        );
      },
    );
  }

  Widget _buildQuestionBankCard(QuestionBank bank) {
    return GestureDetector(
      onTap: () => _showQuestionBankDetails(bank),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF1D1E33),
              const Color(0xFF1D1E33).withValues(alpha: 0.8),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: QuestionBank.getDifficultyColor(bank.difficulty)
                    .withValues(alpha: 0.2),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
              ),
              child: Row(
                children: [
                  // Difficulty icon
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: QuestionBank.getDifficultyColor(bank.difficulty),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      QuestionBank.getDifficultyIcon(bank.difficulty),
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Name
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bank.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          bank.difficulty.toUpperCase(),
                          style: TextStyle(
                            color: QuestionBank.getDifficultyColor(
                                bank.difficulty),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Public indicator
                  if (bank.isPublic)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4CAF50).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: const Color(0xFF4CAF50),
                          width: 1,
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.public,
                              color: Color(0xFF4CAF50), size: 14),
                          SizedBox(width: 4),
                          Text(
                            'PUBLIC',
                            style: TextStyle(
                              color: Color(0xFF4CAF50),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            // Description
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bank.description,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  // Tags
                  if (bank.tags.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: bank.tags.take(3).map((tag) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFFEB1555).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFEB1555)
                                  .withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            tag,
                            style: const TextStyle(
                              color: Color(0xFFEB1555),
                              fontSize: 12,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
            // Stats
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(16)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem(
                    Icons.quiz,
                    '${bank.questionCount}',
                    'Questions',
                  ),
                  _buildStatItem(
                    Icons.category,
                    bank.category,
                    'Category',
                  ),
                  _buildStatItem(
                    Icons.star,
                    '${bank.totalPoints.toInt()}',
                    'Points',
                  ),
                  _buildStatItem(
                    Icons.trending_up,
                    '${bank.usageCount}',
                    'Uses',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFFEB1555), size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  void _showCreateDialog() {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    String selectedSubject = 'Mathematics';
    String selectedCategory = 'Algebra';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: const Color(0xFF1D1E33),
          title: const Text(
            'Create Question Bank',
            style: TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Bank Name',
                    labelStyle:
                        TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.3)),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFFEB1555)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descController,
                  style: const TextStyle(color: Colors.white),
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    labelStyle:
                        TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.3)),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFFEB1555)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedSubject,
                  dropdownColor: const Color(0xFF1D1E33),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Subject',
                    labelStyle:
                        TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.3)),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFFEB1555)),
                    ),
                  ),
                  items: [
                    'Mathematics',
                    'Physics',
                    'Chemistry',
                    'Biology',
                    'Computer Science'
                  ]
                      .map((subject) => DropdownMenuItem(
                            value: subject,
                            child: Text(subject),
                          ))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => selectedSubject = value);
                    }
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  dropdownColor: const Color(0xFF1D1E33),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Category',
                    labelStyle:
                        TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.3)),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: Color(0xFFEB1555)),
                    ),
                  ),
                  items:
                      ['Algebra', 'Geometry', 'Calculus', 'Statistics', 'Other']
                          .map((category) => DropdownMenuItem(
                                value: category,
                                child: Text(category),
                              ))
                          .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => selectedCategory = value);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Cancel',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a bank name'),
                      backgroundColor: Color(0xFFEB1555),
                    ),
                  );
                  return;
                }

                // Create new question bank in Firestore
                try {
                  final userId = FirebaseAuth.instance.currentUser?.uid;
                  if (userId == null) return;

                  await FirebaseFirestore.instance
                      .collection('users')
                      .doc(userId)
                      .collection('question_banks')
                      .add({
                    'name': nameController.text,
                    'description': descController.text,
                    'subject': selectedSubject,
                    'category': selectedCategory,
                    'questionCount': 0,
                    'createdAt': FieldValue.serverTimestamp(),
                    'updatedAt': FieldValue.serverTimestamp(),
                  });

                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Question bank created successfully!'),
                        backgroundColor: Color(0xFF4CAF50),
                      ),
                    );
                    // List will refresh automatically via StreamBuilder
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error creating bank: $e'),
                        backgroundColor: const Color(0xFFEB1555),
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEB1555),
              ),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  void _showQuestionBankDetails(QuestionBank bank) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => QuestionBankDetailsScreen(bank: bank),
      ),
    );
  }
}

// Question Bank Details Screen
class QuestionBankDetailsScreen extends StatefulWidget {
  final QuestionBank bank;

  const QuestionBankDetailsScreen({super.key, required this.bank});

  @override
  State<QuestionBankDetailsScreen> createState() =>
      _QuestionBankDetailsScreenState();
}

class _QuestionBankDetailsScreenState extends State<QuestionBankDetailsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1D1E33),
        elevation: 0,
        title: Text(
          widget.bank.name,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.white70),
            onPressed: () => _showEditBankDialog(widget.bank),
          ),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: () => _showDeleteBankDialog(widget.bank),
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: widget.bank.questions.length,
        itemBuilder: (context, index) {
          final q = widget.bank.questions[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: UniversalQuestionFlashcard(
              question: q.question,
              options: q.options,
              correctAnswer: q.correctAnswer,
              explanation: q.explanation,
              hint: q.hints.isNotEmpty ? q.hints.first : null,
              difficulty: q.difficulty,
              questionNumber: index + 1,
              totalQuestions: widget.bank.questions.length,
              onAnswerSelected: (_) {}, // Read-only
              isAnswered: false,
              questionType: q.type,
              // Essay fields
              minWords: q.minWords,
              maxWords: q.maxWords,
              rubric: q.rubric,
              // Code fields
              programmingLanguage: q.programmingLanguage,
              starterCode: q.starterCode,
              // Math fields
              latexFormula: q.latexFormula,
              requiresWorkShown: q.requiresWorkShown,
              // Matching fields
              matchingPairs: q.matchingPairs,
              matchingOptions: q.matchingOptions,
            ),
          );
        },
      ),
    );
  }

  void _showEditBankDialog(QuestionBank bank) {
    final nameController = TextEditingController(text: bank.name);
    final descController = TextEditingController(text: bank.description);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1D1E33),
        title: const Text(
          'Edit Question Bank',
          style: TextStyle(color: Colors.white),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Bank Name',
                  labelStyle:
                      TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                  enabledBorder: OutlineInputBorder(
                    borderSide:
                        BorderSide(color: Colors.white.withValues(alpha: 0.3)),
                  ),
                  focusedBorder: const OutlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFFEB1555)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descController,
                style: const TextStyle(color: Colors.white),
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Description',
                  labelStyle:
                      TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                  enabledBorder: OutlineInputBorder(
                    borderSide:
                        BorderSide(color: Colors.white.withValues(alpha: 0.3)),
                  ),
                  focusedBorder: const OutlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFFEB1555)),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please enter a bank name'),
                    backgroundColor: Color(0xFFEB1555),
                  ),
                );
                return;
              }

              try {
                final userId = FirebaseAuth.instance.currentUser?.uid;
                if (userId == null) return;

                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(userId)
                    .collection('question_banks')
                    .doc(bank.id)
                    .update({
                  'name': nameController.text,
                  'description': descController.text,
                  'updatedAt': FieldValue.serverTimestamp(),
                });

                if (context.mounted) {
                  Navigator.pop(context); // Close dialog
                  Navigator.pop(context); // Go back to list
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Question bank updated successfully!'),
                      backgroundColor: Color(0xFF4CAF50),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error updating bank: $e'),
                      backgroundColor: const Color(0xFFEB1555),
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEB1555),
            ),
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  void _showDeleteBankDialog(QuestionBank bank) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1D1E33),
        title: const Text(
          'Delete Question Bank',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to delete "${bank.name}"? This action cannot be undone.',
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                final userId = FirebaseAuth.instance.currentUser?.uid;
                if (userId == null) return;

                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(userId)
                    .collection('question_banks')
                    .doc(bank.id)
                    .delete();

                if (context.mounted) {
                  Navigator.pop(context); // Close dialog
                  Navigator.pop(context); // Go back to list
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Question bank deleted successfully!'),
                      backgroundColor: Color(0xFF4CAF50),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error deleting bank: $e'),
                      backgroundColor: const Color(0xFFEB1555),
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
