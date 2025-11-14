import 'package:flutter/material.dart';
import 'dart:ui';
import 'dart:io';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../../services/marketplace/lp_economy_service.dart';
import '../../models/marketplace/lp_transaction.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../utils/logger.dart';
import '../../utils/haptics_service.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';

/// Publish Note Screen
/// Enterprise-grade note publishing with AI quality checking
class PublishNoteScreen extends StatefulWidget {
  const PublishNoteScreen({Key? key}) : super(key: key);

  @override
  State<PublishNoteScreen> createState() => _PublishNoteScreenState();
}

class _PublishNoteScreenState extends State<PublishNoteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final HapticsService _haptics = HapticsService();

  String? _selectedSubject;
  String? _selectedLevel;
  List<String> _tags = [];
  final TextEditingController _tagController = TextEditingController();
  File? _selectedFile;
  bool _isUploading = false;
  bool _isAnalyzing = false;
  int _suggestedPrice = 0;
  int _pageCount = 0;

  final List<String> _subjects = [
    'Mathematics',
    'Science',
    'History',
    'Literature',
    'Computer Science',
    'Physics',
    'Chemistry',
    'Biology',
    'Economics',
    'Other',
  ];

  final List<String> _levels = [
    'High School',
    'University',
    'Graduate',
    'Professional',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: false,
        withReadStream: true,
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        final fileSizeMB = file.lengthSync() / (1024 * 1024);

        // Validate file size (max 50 MB)
        if (fileSizeMB > 50) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('File too large. Maximum size is 50 MB'),
                backgroundColor: AppTheme.errorColor,
              ),
            );
          }
          return;
        }

        setState(() {
          _selectedFile = file;
          _isAnalyzing = true;
        });
        _haptics.lightImpact();

        // Get page count and calculate suggested price
        await _analyzeFile();
      }
    } catch (e) {
      Logger.error('Error picking file: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error selecting file: $e')),
        );
      }
    }
  }

  Future<void> _analyzeFile() async {
    if (_selectedFile == null) return;

    try {
      // Read PDF to get page count
      final bytes = await _selectedFile!.readAsBytes();
      _pageCount = await _getPDFPageCount(bytes);

      // Calculate suggested price
      _calculateSuggestedPrice();

      setState(() {
        _isAnalyzing = false;
      });
    } catch (e) {
      Logger.error('Error analyzing file: $e');
      setState(() {
        _pageCount = 10; // Default estimate
        _isAnalyzing = false;
      });
      _calculateSuggestedPrice();
    }
  }

  Future<int> _getPDFPageCount(List<int> bytes) async {
    try {
      // Simple PDF page count estimation
      // Count /Type /Page occurrences
      final String pdfString = String.fromCharCodes(bytes);
      final RegExp pageRegex = RegExp(r'/Type\s*/Page[^s]');
      final matches = pageRegex.allMatches(pdfString);
      return matches.length > 0 ? matches.length : 10;
    } catch (e) {
      Logger.error('Error counting PDF pages: $e');
      return 10;
    }
  }

  void _calculateSuggestedPrice() {
    // Enterprise algorithm for price suggestion
    int basePrice = 50;
    int pageBonus = (_pageCount * 10).clamp(0, 200);

    // Subject demand multipliers
    Map<String, double> demandMultipliers = {
      'Computer Science': 1.5,
      'Mathematics': 1.3,
      'Science': 1.2,
      'Economics': 1.2,
      'Physics': 1.2,
      'Chemistry': 1.1,
      'Biology': 1.1,
      'History': 1.0,
      'Literature': 1.0,
      'Other': 1.0,
    };

    double multiplier = demandMultipliers[_selectedSubject] ?? 1.0;
    int calculatedPrice = ((basePrice + pageBonus) * multiplier).round();

    setState(() {
      _suggestedPrice = calculatedPrice;
      if (_priceController.text.isEmpty) {
        _priceController.text = _suggestedPrice.toString();
      }
    });
  }

  void _addTag() {
    final tag = _tagController.text.trim().toLowerCase();
    if (tag.isNotEmpty && !_tags.contains(tag) && _tags.length < 10) {
      setState(() {
        _tags.add(tag);
        _tagController.clear();
      });
      _haptics.lightImpact();
    }
  }

  void _removeTag(String tag) {
    setState(() {
      _tags.remove(tag);
    });
    _haptics.lightImpact();
  }

  Future<void> _publishNote() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please fill in all required fields'),
          backgroundColor: context.warningColor,
        ),
      );
      return;
    }

    if (_selectedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select a PDF file'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    if (_selectedSubject == null || _selectedLevel == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select subject and level'),
          backgroundColor: context.warningColor,
        ),
      );
      return;
    }

    final userId = Provider.of<String?>(context, listen: false);
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to publish notes')),
      );
      return;
    }

    setState(() => _isUploading = true);

    try {
      final marketplaceService =
          Provider.of<MarketplaceService>(context, listen: false);

      // Show uploading dialog
      _showUploadingDialog();

      // Publish note using unified marketplace API
      await marketplaceService.publishItem(
        type: MarketplaceItemType.note,
        creatorId: userId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        subject: _selectedSubject!,
        level: _selectedLevel!,
        file: _selectedFile!,
        priceLp: int.parse(_priceController.text),
        tags: _tags,
      );

      _haptics.success();

      // Award LP for publishing
      final lpService = Provider.of<LPEconomyService>(context, listen: false);
      await lpService.awardLP(
        userId: userId,
        amount: LPEconomyService.earningRates['note_published']!,
        type: LPTransactionType.notePublished,
        source: 'Published: ${_titleController.text}',
      );

      if (mounted) {
        Navigator.of(context).pop(); // Close uploading dialog

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('✅ Note published! Pending AI review...'),
            backgroundColor: AppTheme.successColor,
            duration: const Duration(seconds: 4),
          ),
        );

        Navigator.of(context).pop(true);
      }
    } catch (e) {
      Logger.error('Error publishing note: $e');
      if (mounted) {
        Navigator.of(context).pop(); // Close dialog

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed: ${e.toString()}'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  void _showUploadingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: context.surfaceColor,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 24),
              Text(
                'Publishing Note...',
                style: TextStyle(
                    color: context.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                'Uploading • AI Quality Check • Plagiarism Scan',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: context.textSecondary.withValues(alpha: 0.7),
                    fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Publish Note'),
        leading: IconButton(
          icon: Icon(Icons.close, color: context.overlayIconColor),
          onPressed: _isUploading ? null : () => Navigator.of(context).pop(),
        ),
      ),
      body: Stack(
        children: [
          // Background
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Theme.of(context).primaryColor.withValues(alpha: 0.3),
                  Theme.of(context).scaffoldBackgroundColor
                ],
              ),
            ),
          ),

          // Content
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 20),
                    _buildFilePickerCard(),
                    const SizedBox(height: 20),
                    _buildTextField(
                      controller: _titleController,
                      label: 'Title *',
                      hint: 'Enter a clear, descriptive title',
                      icon: Icons.title,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a title';
                        }
                        if (value.trim().length < 5) {
                          return 'Title must be at least 5 characters';
                        }
                        return null;
                      },
                      onChanged: (_) => _calculateSuggestedPrice(),
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      controller: _descriptionController,
                      label: 'Description *',
                      hint: 'Describe content, topics, and key features',
                      icon: Icons.description,
                      maxLines: 5,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a description';
                        }
                        if (value.trim().length < 20) {
                          return 'Description must be at least 20 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: _buildSubjectDropdown()),
                        const SizedBox(width: 12),
                        Expanded(child: _buildLevelDropdown()),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildTagsSection(),
                    const SizedBox(height: 16),
                    _buildPriceField(),
                    const SizedBox(height: 24),
                    if (_selectedFile != null && !_isAnalyzing) ...[
                      _buildFileInfo(),
                      const SizedBox(height: 16),
                    ],
                    _buildQualityInfo(),
                    const SizedBox(height: 24),
                    _buildPublishButton(),
                    const SizedBox(height: 20),
                    _buildGuidelines(),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilePickerCard() {
    return GestureDetector(
      onTap: _isUploading ? null : _pickFile,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            height: 200,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _selectedFile != null
                      ? AppTheme.successColor.withValues(alpha: 0.2)
                      : context.surfaceColor.withValues(alpha: 0.1),
                  _selectedFile != null
                      ? AppTheme.successColor.withValues(alpha: 0.1)
                      : context.surfaceColor.withValues(alpha: 0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _selectedFile != null
                    ? AppTheme.successColor.withValues(alpha: 0.5)
                    : context.dividerColor.withValues(alpha: 0.2),
                width: 2,
              ),
            ),
            child: _isAnalyzing
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text('Analyzing PDF...',
                            style: TextStyle(
                                color: context.textPrimary, fontSize: 14)),
                      ],
                    ),
                  )
                : Center(
                    child: _selectedFile == null
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.cloud_upload,
                                  size: 64, color: context.iconSecondary),
                              const SizedBox(height: 16),
                              Text('Tap to select PDF',
                                  style: TextStyle(
                                      color: context.textPrimary,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              Text('Maximum: 50 MB',
                                  style: TextStyle(
                                      color: context.textSecondary
                                          .withValues(alpha: 0.6),
                                      fontSize: 13)),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.check_circle,
                                  size: 64, color: AppTheme.successColor),
                              const SizedBox(height: 16),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 20),
                                child: Text(
                                  _selectedFile!.path.split('/').last,
                                  style: TextStyle(
                                      color: context.textPrimary,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${(_selectedFile!.lengthSync() / 1024 / 1024).toStringAsFixed(2)} MB  •  $_pageCount pages',
                                style: TextStyle(
                                    color: context.textSecondary
                                        .withValues(alpha: 0.7),
                                    fontSize: 13),
                              ),
                              const SizedBox(height: 16),
                              TextButton.icon(
                                onPressed: _isUploading ? null : _pickFile,
                                icon: Icon(Icons.refresh,
                                    color: context.infoColor, size: 20),
                                label: Text('Change File',
                                    style: TextStyle(color: context.infoColor)),
                              ),
                            ],
                          ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    String? Function(String?)? validator,
    void Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: context.iconSecondary, size: 20),
            const SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                    color: context.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                color: context.surfaceColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: context.dividerColor.withValues(alpha: 0.2)),
              ),
              child: TextFormField(
                controller: controller,
                maxLines: maxLines,
                enabled: !_isUploading,
                style: TextStyle(color: context.textPrimary),
                validator: validator,
                onChanged: onChanged,
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: TextStyle(
                      color: context.textSecondary.withValues(alpha: 0.4)),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubjectDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.school, color: context.iconSecondary, size: 18),
            const SizedBox(width: 6),
            Text('Subject *',
                style: TextStyle(
                    color: context.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                color: context.surfaceColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: context.dividerColor.withValues(alpha: 0.2)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: DropdownButtonFormField<String>(
                initialValue: _selectedSubject,
                dropdownColor: context.surfaceColor,
                style: TextStyle(color: context.textPrimary, fontSize: 14),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                ),
                hint: Text('Select',
                    style: TextStyle(
                        color: context.textSecondary.withValues(alpha: 0.5),
                        fontSize: 14)),
                items: _subjects
                    .map((subject) =>
                        DropdownMenuItem(value: subject, child: Text(subject)))
                    .toList(),
                onChanged: _isUploading
                    ? null
                    : (value) {
                        setState(() => _selectedSubject = value);
                        _calculateSuggestedPrice();
                      },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLevelDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.bar_chart, color: context.iconSecondary, size: 18),
            const SizedBox(width: 6),
            Text('Level *',
                style: TextStyle(
                    color: context.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                color: context.surfaceColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: context.dividerColor.withValues(alpha: 0.2)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: DropdownButtonFormField<String>(
                initialValue: _selectedLevel,
                dropdownColor: context.surfaceColor,
                style: TextStyle(color: context.textPrimary, fontSize: 14),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                ),
                hint: Text('Select',
                    style: TextStyle(
                        color: context.textSecondary.withValues(alpha: 0.5),
                        fontSize: 14)),
                items: _levels
                    .map((level) =>
                        DropdownMenuItem(value: level, child: Text(level)))
                    .toList(),
                onChanged: _isUploading
                    ? null
                    : (value) => setState(() => _selectedLevel = value),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTagsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.local_offer, color: context.iconSecondary, size: 20),
            const SizedBox(width: 8),
            Text('Tags',
                style: TextStyle(
                    color: context.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            Text('(${_tags.length}/10)',
                style: TextStyle(
                    color: context.textSecondary.withValues(alpha: 0.5),
                    fontSize: 12)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                color: context.surfaceColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: context.dividerColor.withValues(alpha: 0.2)),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _tagController,
                          enabled: !_isUploading && _tags.length < 10,
                          style: TextStyle(color: context.textPrimary),
                          decoration: InputDecoration(
                            hintText: 'Add tag...',
                            hintStyle: TextStyle(
                                color: context.textSecondary
                                    .withValues(alpha: 0.4)),
                            border: InputBorder.none,
                          ),
                          onSubmitted: (_) => _addTag(),
                        ),
                      ),
                      IconButton(
                        onPressed:
                            _isUploading || _tags.length >= 10 ? null : _addTag,
                        icon: Icon(Icons.add_circle, color: context.infoColor),
                      ),
                    ],
                  ),
                  if (_tags.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _tags.map((tag) {
                        return Chip(
                          label: Text(tag),
                          deleteIcon: const Icon(Icons.close, size: 16),
                          onDeleted:
                              _isUploading ? null : () => _removeTag(tag),
                          backgroundColor: Theme.of(context)
                              .primaryColor
                              .withValues(alpha: 0.3),
                          labelStyle: TextStyle(color: context.textPrimary),
                          deleteIconColor: context.iconSecondary,
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPriceField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.stars, color: context.warningColor, size: 20),
            const SizedBox(width: 8),
            Text('Price (LP) *',
                style: TextStyle(
                    color: context.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
            const Spacer(),
            if (_suggestedPrice > 0)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: context.warningColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: context.warningColor.withValues(alpha: 0.5)),
                ),
                child: Text('Suggested: $_suggestedPrice LP',
                    style: TextStyle(
                        color: context.warningColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                color: context.surfaceColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: context.warningColor.withValues(alpha: 0.3)),
              ),
              child: TextFormField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                enabled: !_isUploading,
                style: TextStyle(color: context.textPrimary, fontSize: 18),
                validator: (value) {
                  if (value == null || value.trim().isEmpty)
                    return 'Please enter a price';
                  final price = int.tryParse(value);
                  if (price == null || price < 10) return 'Minimum: 10 LP';
                  if (price > 10000) return 'Maximum: 10,000 LP';
                  return null;
                },
                decoration: InputDecoration(
                  hintText: 'Enter price',
                  hintStyle: TextStyle(
                      color: context.textSecondary.withValues(alpha: 0.4)),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(16),
                  prefixIcon: Icon(Icons.stars, color: context.warningColor),
                  suffixText: 'LP',
                  suffixStyle:
                      TextStyle(color: context.warningColor, fontSize: 14),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFileInfo() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.infoColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: context.infoColor.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: context.infoColor, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('File Analysis',
                        style: TextStyle(
                            color: context.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                      'Pages: $_pageCount  •  ${(_selectedFile!.lengthSync() / 1024 / 1024).toStringAsFixed(2)} MB',
                      style: TextStyle(
                          color: context.textSecondary.withValues(alpha: 0.7),
                          fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQualityInfo() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.surfaceColor.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(16),
            border:
                Border.all(color: context.dividerColor.withValues(alpha: 0.1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.verified_user,
                      color: AppTheme.successColor, size: 20),
                  const SizedBox(width: 8),
                  Text('AI Quality & Safety',
                      style: TextStyle(
                          color: context.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 12),
              _buildCheckItem('Quality Score (AI)', Icons.star),
              _buildCheckItem('Plagiarism Detection', Icons.content_copy),
              _buildCheckItem('Content Safety', Icons.security),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: context.warningColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: context.warningColor.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule, color: context.warningColor, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Review: 1-5 min. You\'ll be notified.',
                        style: TextStyle(
                            color: context.textPrimary.withValues(alpha: 0.8),
                            fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCheckItem(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.successColor, size: 16),
          const SizedBox(width: 8),
          Text(text,
              style: TextStyle(
                  color: context.textSecondary.withValues(alpha: 0.7),
                  fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildPublishButton() {
    return ElevatedButton(
      onPressed: _isUploading ? null : _publishNote,
      style: ElevatedButton.styleFrom(
        backgroundColor: context.infoColor,
        disabledBackgroundColor: context.dividerColor,
        padding: const EdgeInsets.symmetric(vertical: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: _isUploading
          ? SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(context.onPrimaryColor)),
            )
          : const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.publish, size: 24),
                SizedBox(width: 12),
                Text('Publish Note',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
    );
  }

  Widget _buildGuidelines() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.surfaceColor.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(12),
            border:
                Border.all(color: context.dividerColor.withValues(alpha: 0.1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.lightbulb_outline,
                      color: context.warningColor, size: 18),
                  const SizedBox(width: 8),
                  Text('Guidelines',
                      style: TextStyle(
                          color: context.textPrimary.withValues(alpha: 0.9),
                          fontSize: 13,
                          fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              _buildGuidelineItem('✓ Original content only'),
              _buildGuidelineItem('✓ Clear, well-organized'),
              _buildGuidelineItem('✓ Accurate information'),
              _buildGuidelineItem('✓ Fair pricing'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGuidelineItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Text(text,
          style: TextStyle(
              color: context.textSecondary.withValues(alpha: 0.6),
              fontSize: 11)),
    );
  }
}
