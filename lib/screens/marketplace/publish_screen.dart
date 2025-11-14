import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../models/flashcard.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../../utils/haptics_service.dart';
import '../../utils/logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Type of content being published
enum PublishType { note, deck }

/// Screen for publishing content to the unified marketplace
class PublishScreen extends StatefulWidget {
  final String userId;

  // Optional initial data for pre-filling (e.g., from document upload)
  final List<Flashcard>? initialDeckCards;
  final String? initialTitle;
  final String? initialSubject;
  final String? initialDescription;

  const PublishScreen({
    Key? key,
    required this.userId,
    this.initialDeckCards,
    this.initialTitle,
    this.initialSubject,
    this.initialDescription,
  }) : super(key: key);

  @override
  State<PublishScreen> createState() => _PublishScreenState();
}

class _PublishScreenState extends State<PublishScreen> {
  final _marketplaceService = MarketplaceService();
  final _haptics = HapticsService();

  // State
  PublishType _selectedType = PublishType.note;
  bool _isLoading = false;
  bool _isPublishing = false;
  bool _isAnalyzing = false;

  // Form controllers
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _tagsController = TextEditingController();

  // Form state
  File? _selectedFile;
  String? _selectedFileName;
  int? _selectedFileSize;
  List<Flashcard> _selectedDeckCards = []; // Store deck cards
  String _selectedSubject = 'Mathematics';

  // AI Analysis results
  double? _qualityScore;
  int? _suggestedPrice;
  Map<String, dynamic>? _qualityBreakdown;

  // Available subjects
  final List<String> _subjects = [
    'Mathematics',
    'Science',
    'History',
    'Language Arts',
    'Computer Science',
    'Business',
    'Art',
    'Music',
    'Other',
  ];

  @override
  void initState() {
    super.initState();

    // Pre-fill with initial data if provided (e.g., from document upload)
    if (widget.initialDeckCards != null &&
        widget.initialDeckCards!.isNotEmpty) {
      _selectedType = PublishType.deck;
      _selectedDeckCards = widget.initialDeckCards!;

      // Trigger automatic quality analysis
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _analyzeContent();
      });
    }

    if (widget.initialTitle != null) {
      _titleController.text = widget.initialTitle!;
    }

    if (widget.initialSubject != null) {
      _selectedSubject = widget.initialSubject!;
    }

    if (widget.initialDescription != null) {
      _descriptionController.text = widget.initialDescription!;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  // ============================================================================
  // File/Deck Selection
  // ============================================================================

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'docx', 'txt', 'md'],
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _selectedFile = File(result.files.single.path!);
          _selectedFileName = result.files.single.name;
          _selectedFileSize = result.files.single.size;
          _qualityScore = null; // Reset analysis
        });

        _haptics.lightImpact();

        // Auto-analyze file
        await _analyzeContent();
      }
    } catch (e) {
      _showError('Failed to pick file: $e');
    }
  }

  Future<void> _pickDeck() async {
    setState(() => _isLoading = true);

    try {
      // Get user's flashcards from Firestore
      final firestore = FirebaseFirestore.instance;
      final flashcardsSnapshot = await firestore
          .collection('flashcards')
          .where('userId', isEqualTo: widget.userId)
          .get();

      if (!mounted) return;

      if (flashcardsSnapshot.docs.isEmpty) {
        _showError(
            'You don\'t have any flashcards to publish. Create some first!');
        setState(() => _isLoading = false);
        return;
      }

      // Convert to Flashcard objects and group by deck
      final Map<String, List<Flashcard>> deckMap = {};
      for (final doc in flashcardsSnapshot.docs) {
        try {
          final card = Flashcard.fromFirestore(doc);
          if (!deckMap.containsKey(card.deckId)) {
            deckMap[card.deckId] = [];
          }
          deckMap[card.deckId]!.add(card);
        } catch (e) {
          Logger.warning('Failed to parse flashcard ${doc.id}: $e');
        }
      }

      if (deckMap.isEmpty) {
        _showError('No valid decks found');
        setState(() => _isLoading = false);
        return;
      }

      // Show deck picker dialog
      final selectedDeckEntry =
          await showDialog<MapEntry<String, List<Flashcard>>>(
        context: context,
        builder: (context) => _buildDeckPickerDialog(deckMap),
      );

      if (selectedDeckEntry != null) {
        setState(() {
          _selectedDeckCards = selectedDeckEntry.value;
          // Use first card's topic as title if available
          if (_selectedDeckCards.isNotEmpty) {
            _titleController.text = _selectedDeckCards.first.topic.isNotEmpty
                ? _selectedDeckCards.first.topic
                : 'Flashcard Deck';
          }
          _qualityScore = null; // Reset analysis
        });

        _haptics.lightImpact();

        // Auto-analyze deck
        await _analyzeContent();
      }
    } catch (e) {
      Logger.error('Failed to load decks: $e');
      _showError('Failed to load decks: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // ============================================================================
  // AI Analysis
  // ============================================================================

  Future<void> _analyzeContent() async {
    setState(() => _isAnalyzing = true);

    try {
      // Simulate AI analysis (replace with real AI service)
      await Future.delayed(const Duration(seconds: 2));

      // Mock quality analysis
      final baseScore = 70.0 + (DateTime.now().millisecond % 20);
      final contentScore = baseScore + 5;
      final organizationScore = baseScore - 3;
      final completenessScore = baseScore + 2;

      // Calculate suggested price based on quality
      final avgScore =
          (baseScore + contentScore + organizationScore + completenessScore) /
              4;
      final suggestedPrice = (avgScore * 10).round() + 100; // 100-1000 LP range

      setState(() {
        _qualityScore = baseScore;
        _suggestedPrice = suggestedPrice;
        _qualityBreakdown = {
          'overall': baseScore,
          'content': contentScore,
          'organization': organizationScore,
          'completeness': completenessScore,
        };
        _priceController.text = suggestedPrice.toString();
      });

      _haptics.mediumImpact();
    } catch (e) {
      _showError('Failed to analyze content: $e');
    } finally {
      if (mounted) {
        setState(() => _isAnalyzing = false);
      }
    }
  }

  // ============================================================================
  // Publishing
  // ============================================================================

  Future<void> _handlePublish() async {
    // Validation
    if (!_validateForm()) {
      return;
    }

    // Show preview modal
    final confirmed = await _showPreviewModal();
    if (confirmed != true) return;

    setState(() => _isPublishing = true);

    try {
      // Parse tags
      final tags = _tagsController.text
          .split(',')
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList();

      // Call service publishItem method with correct parameters
      await _marketplaceService.publishItem(
        type: _selectedType == PublishType.note
            ? MarketplaceItemType.note
            : MarketplaceItemType.deck,
        creatorId: widget.userId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        subject: _selectedSubject,
        priceLp: int.parse(_priceController.text),
        tags: tags,
        // Note-specific
        file: _selectedType == PublishType.note ? _selectedFile : null,
        // Deck-specific
        cards: _selectedType == PublishType.deck ? _selectedDeckCards : null,
      );

      _haptics.heavyImpact();

      if (!mounted) return;

      // Show success dialog
      await _showSuccessDialog();

      // Navigate back
      Navigator.pop(context, true);
    } catch (e) {
      _showError('Failed to publish: $e');
    } finally {
      if (mounted) {
        setState(() => _isPublishing = false);
      }
    }
  }

  bool _validateForm() {
    // Check content selection
    if (_selectedType == PublishType.note && _selectedFile == null) {
      _showError('Please select a file to publish');
      return false;
    }
    if (_selectedType == PublishType.deck && _selectedDeckCards.isEmpty) {
      _showError('Please select a deck to publish');
      return false;
    }

    // Check title
    final title = _titleController.text.trim();
    if (title.isEmpty || title.length < 3) {
      _showError('Title must be at least 3 characters');
      return false;
    }
    if (title.length > 100) {
      _showError('Title must be less than 100 characters');
      return false;
    }

    // Check description
    final description = _descriptionController.text.trim();
    if (description.isEmpty || description.length < 10) {
      _showError('Description must be at least 10 characters');
      return false;
    }
    if (description.length > 500) {
      _showError('Description must be less than 500 characters');
      return false;
    }

    // Check price
    final priceText = _priceController.text.trim();
    if (priceText.isEmpty) {
      _showError('Please set a price');
      return false;
    }
    final price = int.tryParse(priceText);
    if (price == null || price < 50 || price > 10000) {
      _showError('Price must be between 50 and 10,000 LP');
      return false;
    }

    // Check quality analysis
    if (_qualityScore == null) {
      _showError('Please wait for quality analysis to complete');
      return false;
    }

    return true;
  }

  String _getFileExtension() {
    if (_selectedFileName == null) return 'unknown';
    final parts = _selectedFileName!.split('.');
    return parts.length > 1 ? parts.last.toLowerCase() : 'unknown';
  }

  // ============================================================================
  // UI Builders
  // ============================================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Publish to Marketplace',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTypeSelector(),
                  const SizedBox(height: 24),
                  if (_selectedType == PublishType.note)
                    _buildNoteForm()
                  else
                    _buildDeckForm(),
                  const SizedBox(height: 24),
                  if (_qualityScore != null) ...[
                    _buildQualityPreview(),
                    const SizedBox(height: 24),
                  ],
                  _buildMetadataForm(),
                  const SizedBox(height: 24),
                  _buildPublishButton(),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildTypeSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTypeChip(
              PublishType.note,
              '📄 Publish Note',
              Icons.description,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _buildTypeChip(
              PublishType.deck,
              '🎴 Publish Deck',
              Icons.style,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeChip(PublishType type, String label, IconData icon) {
    final isSelected = _selectedType == type;

    return GestureDetector(
      onTap: () {
        if (_selectedType != type) {
          _haptics.lightImpact();
          setState(() {
            _selectedType = type;
            _clearForm();
          });
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.blue.withValues(alpha: 0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? Colors.blue : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.blue : Colors.white70,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.blue : Colors.white70,
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoteForm() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select File',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          if (_selectedFile != null) ...[
            _buildFilePreview(),
            const SizedBox(height: 12),
          ],
          ElevatedButton.icon(
            onPressed: _isAnalyzing ? null : _pickFile,
            icon: const Icon(Icons.upload_file),
            label: Text(_selectedFile != null ? 'Change File' : 'Pick File'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.withValues(alpha: 0.2),
              foregroundColor: Colors.blue,
              minimumSize: const Size(double.infinity, 48),
            ),
          ),
          if (_isAnalyzing) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            const Text(
              'Analyzing file quality...',
              style: TextStyle(color: Colors.white70, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFilePreview() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            _getFileIcon(),
            color: Colors.blue,
            size: 40,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedFileName ?? 'Unknown',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  _formatFileSize(_selectedFileSize ?? 0),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeckForm() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Deck',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          if (_selectedDeckCards.isNotEmpty) ...[
            _buildDeckPreview(),
            const SizedBox(height: 12),
          ],
          ElevatedButton.icon(
            onPressed: _isAnalyzing ? null : _pickDeck,
            icon: const Icon(Icons.style),
            label: Text(
                _selectedDeckCards.isNotEmpty ? 'Change Deck' : 'Pick Deck'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purple.withValues(alpha: 0.2),
              foregroundColor: Colors.purple,
              minimumSize: const Size(double.infinity, 48),
            ),
          ),
          if (_isAnalyzing) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            const Text(
              'Analyzing deck quality...',
              style: TextStyle(color: Colors.white70, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDeckPreview() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.style,
            color: Colors.purple,
            size: 40,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Deck Preview',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${_selectedDeckCards.length} cards',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQualityPreview() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Quality Analysis',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _getQualityColor().withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _getQualityTier(),
                  style: TextStyle(
                    color: _getQualityColor(),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildQualityBar(
            'Overall Score',
            _qualityBreakdown!['overall'] / 100,
            _qualityBreakdown!['overall'].toStringAsFixed(1),
          ),
          const SizedBox(height: 8),
          _buildQualityBar(
            'Content Quality',
            _qualityBreakdown!['content'] / 100,
            _qualityBreakdown!['content'].toStringAsFixed(1),
          ),
          const SizedBox(height: 8),
          _buildQualityBar(
            'Organization',
            _qualityBreakdown!['organization'] / 100,
            _qualityBreakdown!['organization'].toStringAsFixed(1),
          ),
          const SizedBox(height: 8),
          _buildQualityBar(
            'Completeness',
            _qualityBreakdown!['completeness'] / 100,
            _qualityBreakdown!['completeness'].toStringAsFixed(1),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.lightbulb,
                  color: Colors.blue,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Suggested price: $_suggestedPrice LP based on quality',
                    style: const TextStyle(
                      color: Colors.blue,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQualityBar(String label, double value, String score) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
            Text(
              score,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: value,
            backgroundColor: Colors.white.withValues(alpha: 0.1),
            valueColor: AlwaysStoppedAnimation<Color>(_getQualityColor()),
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  Widget _buildMetadataForm() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Listing Details',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          // Title
          TextField(
            controller: _titleController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Title *',
              labelStyle: const TextStyle(color: Colors.white70),
              hintText: 'Enter a catchy title',
              hintStyle: const TextStyle(color: Colors.white30),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.blue),
              ),
            ),
            maxLength: 100,
          ),
          const SizedBox(height: 16),
          // Description
          TextField(
            controller: _descriptionController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Description *',
              labelStyle: const TextStyle(color: Colors.white70),
              hintText: 'Describe what makes your content valuable',
              hintStyle: const TextStyle(color: Colors.white30),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.blue),
              ),
              alignLabelWithHint: true,
            ),
            maxLines: 4,
            maxLength: 500,
          ),
          const SizedBox(height: 16),
          // Subject dropdown
          DropdownButtonFormField<String>(
            initialValue: _selectedSubject,
            dropdownColor: const Color(0xFF1D1F33),
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Subject *',
              labelStyle: const TextStyle(color: Colors.white70),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
            ),
            items: _subjects.map((subject) {
              return DropdownMenuItem(
                value: subject,
                child: Text(subject),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _selectedSubject = value);
              }
            },
          ),
          const SizedBox(height: 16),
          // Tags
          TextField(
            controller: _tagsController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Tags (optional)',
              labelStyle: const TextStyle(color: Colors.white70),
              hintText: 'e.g., calculus, derivatives, integrals',
              hintStyle: const TextStyle(color: Colors.white30),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.blue),
              ),
              helperText: 'Separate tags with commas',
              helperStyle: const TextStyle(color: Colors.white30, fontSize: 11),
            ),
          ),
          const SizedBox(height: 16),
          // Price
          TextField(
            controller: _priceController,
            style: const TextStyle(color: Colors.white),
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Price (LP) *',
              labelStyle: const TextStyle(color: Colors.white70),
              hintText: 'Enter price (50-10,000 LP)',
              hintStyle: const TextStyle(color: Colors.white30),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Colors.blue),
              ),
              suffixIcon: const Icon(Icons.paid, color: Colors.amber),
              helperText: _suggestedPrice != null
                  ? 'AI suggested: $_suggestedPrice LP'
                  : 'You\'ll earn 70% of each sale',
              helperStyle: TextStyle(
                color: _suggestedPrice != null ? Colors.blue : Colors.white30,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPublishButton() {
    final canPublish = !_isPublishing &&
        (_selectedType == PublishType.note
            ? _selectedFile != null
            : _selectedDeckCards.isNotEmpty) &&
        _qualityScore != null;

    return ElevatedButton(
      onPressed: canPublish ? _handlePublish : null,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        disabledBackgroundColor: Colors.grey.shade700,
        minimumSize: const Size(double.infinity, 56),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: _isPublishing
          ? const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                SizedBox(width: 12),
                Text('Publishing...'),
              ],
            )
          : const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.publish),
                SizedBox(width: 8),
                Text(
                  'Publish to Marketplace',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
    );
  }

  // ============================================================================
  // Dialogs
  // ============================================================================

  Future<bool?> _showPreviewModal() async {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1D1F33),
        title: const Text(
          'Preview Listing',
          style: TextStyle(color: Colors.white),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'How your listing will appear:',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 16),
              // Preview card (simplified)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _selectedType == PublishType.note
                                ? Colors.blue.withValues(alpha: 0.2)
                                : Colors.purple.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _selectedType == PublishType.note
                                ? '📄 NOTE'
                                : '🎴 DECK',
                            style: TextStyle(
                              color: _selectedType == PublishType.note
                                  ? Colors.blue
                                  : Colors.purple,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _getQualityColor().withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _getQualityTier(),
                            style: TextStyle(
                              color: _getQualityColor(),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${_priceController.text} LP',
                          style: const TextStyle(
                            color: Colors.amber,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _titleController.text,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _descriptionController.text,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'You\'ll earn per sale:',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        Text(
                          '${(int.parse(_priceController.text) * 0.7).round()} LP (70%)',
                          style: const TextStyle(
                            color: Colors.green,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '30% marketplace fee applies to all sales',
                      style: TextStyle(color: Colors.white30, fontSize: 10),
                    ),
                  ],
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
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            child: const Text('Confirm & Publish'),
          ),
        ],
      ),
    );
  }

  Future<void> _showSuccessDialog() async {
    final earnings = (int.parse(_priceController.text) * 0.7).round();

    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1D1F33),
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 32),
            SizedBox(width: 12),
            Text(
              'Published!',
              style: TextStyle(color: Colors.white),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your content is now live on the marketplace!',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Your earnings per sale:',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      Text(
                        '$earnings LP',
                        style: const TextStyle(
                          color: Colors.green,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Start promoting your content to maximize earnings!',
                    style: TextStyle(color: Colors.white30, fontSize: 10),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              minimumSize: const Size(double.infinity, 44),
            ),
            child: const Text('View in Marketplace'),
          ),
        ],
      ),
    );
  }

  // ============================================================================
  // Helpers
  // ============================================================================

  void _clearForm() {
    setState(() {
      _titleController.clear();
      _descriptionController.clear();
      _priceController.clear();
      _tagsController.clear();
      _selectedFile = null;
      _selectedFileName = null;
      _selectedFileSize = null;
      _selectedDeckCards = [];
      _qualityScore = null;
      _suggestedPrice = null;
      _qualityBreakdown = null;
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  /// Build deck picker dialog
  Widget _buildDeckPickerDialog(Map<String, List<Flashcard>> deckMap) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1E1E2E),
      title: const Text(
        'Select a Deck to Publish',
        style: TextStyle(color: Colors.white),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: deckMap.length,
          itemBuilder: (context, index) {
            final entry = deckMap.entries.elementAt(index);
            final deckId = entry.key;
            final cards = entry.value;
            final deckName = cards.isNotEmpty && cards.first.topic.isNotEmpty
                ? cards.first.topic
                : 'Deck $deckId';

            return Card(
              color: const Color(0xFF2A2A3E),
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFF6C63FF),
                  child: Text(
                    '${cards.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(
                  deckName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${cards.length} card${cards.length != 1 ? 's' : ''}',
                  style: const TextStyle(color: Colors.white70),
                ),
                trailing: const Icon(Icons.arrow_forward_ios,
                    color: Colors.white54, size: 16),
                onTap: () {
                  Navigator.pop(context, entry);
                },
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Cancel',
            style: TextStyle(color: Colors.white70),
          ),
        ),
      ],
    );
  }

  IconData _getFileIcon() {
    final ext = _getFileExtension();
    switch (ext) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'docx':
        return Icons.description;
      case 'txt':
      case 'md':
        return Icons.text_snippet;
      default:
        return Icons.insert_drive_file;
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Color _getQualityColor() {
    if (_qualityScore == null) return Colors.grey;
    if (_qualityScore! >= 85) return const Color(0xFFFFD700); // Gold
    if (_qualityScore! >= 75) return const Color(0xFFC0C0C0); // Silver
    if (_qualityScore! >= 65) return const Color(0xFFCD7F32); // Bronze
    return Colors.grey;
  }

  String _getQualityTier() {
    if (_qualityScore == null) return 'Unknown';
    if (_qualityScore! >= 85) return 'Gold';
    if (_qualityScore! >= 75) return 'Silver';
    if (_qualityScore! >= 65) return 'Bronze';
    return 'Standard';
  }
}
