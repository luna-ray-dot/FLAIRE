import 'dart:io';
// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/enhanced_battle.dart';
import '../../models/study_material.dart';
import '../../services/enhanced_battle_service.dart';
import '../../services/study_materials_service.dart';
import '../../services/document_text_extraction_service.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../theme/app_theme.dart';
import '../../config/responsive_typography.dart';
import '../../utils/theme_helper.dart';

class CreateEnhancedBattleScreen extends StatefulWidget {
  const CreateEnhancedBattleScreen({super.key});

  @override
  State<CreateEnhancedBattleScreen> createState() =>
      _CreateEnhancedBattleScreenState();
}

class _CreateEnhancedBattleScreenState
    extends State<CreateEnhancedBattleScreen> {
  final EnhancedBattleService _battleService = EnhancedBattleService();
  final StudyMaterialsService _materialsService = StudyMaterialsService();
  final DocumentTextExtractionService _extractionService =
      DocumentTextExtractionService();
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  BattleType _selectedType = BattleType.quick;
  BattleMode _selectedMode = BattleMode.turnBased; // Default to spec-compliant
  String _selectedSubject = '';
  int _questionCount = 20;
  BattleDifficulty _difficulty = BattleDifficulty.medium;
  int _timePerQuestion = 30;
  int _maxPlayers = 4;
  BattleAccess _access = BattleAccess.public;
  bool _enableGrading = true;
  final List<BattleModifier> _modifiers = [];

  // Quick Battle specific
  File? _selectedFile;
  String _extractedText = '';
  bool _isProcessing = false;

  // Library Battle specific
  List<StudyMaterial> _availableMaterials = [];
  final List<String> _selectedMaterialIds = [];

  @override
  void initState() {
    super.initState();
    _loadAvailableMaterials();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadAvailableMaterials() async {
    final materials = await _materialsService.getCoveredMaterials();
    setState(() {
      _availableMaterials = materials;
    });
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Create Battle',
          style: ResponsiveTypography.headline1(context),
        ),
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Battle Type Selection
                _buildBattleTypeSelection(),

                const SizedBox(height: 24),

                // Battle Name
                _buildBattleNameField(),

                const SizedBox(height: 24),

                // Type-specific content
                if (_selectedType == BattleType.quick)
                  _buildQuickBattleContent()
                else
                  _buildLibraryBattleContent(),

                const SizedBox(height: 24),

                // Battle Settings
                _buildBattleSettings(),

                const SizedBox(height: 24),

                // Advanced Settings
                _buildAdvancedSettings(),

                const SizedBox(height: 32),

                // Create Button
                _buildCreateButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBattleTypeSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Battle Type',
          style: ResponsiveTypography.headline2(context)
              .copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildTypeCard(
                'Quick Battle',
                'Upload new document and generate questions instantly',
                Icons.flash_on,
                BattleType.quick,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTypeCard(
                'Library Battle',
                'Use your covered study materials',
                Icons.library_books,
                BattleType.library,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTypeCard(
      String title, String description, IconData icon, BattleType type) {
    final isSelected = _selectedType == type;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedType = type;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? context.surfaceColor : context.surfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Colors.deepPurple : context.dividerColor,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 32,
              color: isSelected ? Colors.deepPurple : context.textSecondary,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.deepPurple : context.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: TextStyle(
                fontSize: 12,
                color: context.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBattleNameField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Battle Name',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _nameController,
          decoration: const InputDecoration(
            hintText: 'Enter battle name',
            border: OutlineInputBorder(),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter a battle name';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildQuickBattleContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Upload Document',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),

        // File Upload Options
        Row(
          children: [
            Expanded(
              child: _buildUploadOption(
                'Upload File',
                Icons.upload_file,
                () => _pickFile(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildUploadOption(
                'Take Photo',
                Icons.camera_alt,
                () => _takePhoto(),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Selected File Display
        if (_selectedFile != null) _buildSelectedFileDisplay(),

        // Subject Selection
        const SizedBox(height: 16),
        _buildSubjectSelection(),
      ],
    );
  }

  Widget _buildUploadOption(String title, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: context.dividerColor),
        ),
        child: Column(
          children: [
            Icon(icon, size: 32, color: Colors.deepPurple),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedFileDisplay() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.dividerColor),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle, color: context.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _selectedFile!.path.split('/').last,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _selectedFile = null;
                _extractedText = '';
              });
            },
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }

  Widget _buildLibraryBattleContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select Study Materials',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          'Choose from your covered materials',
          style: TextStyle(color: context.textSecondary),
        ),
        const SizedBox(height: 12),
        if (_availableMaterials.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: context.dividerColor),
            ),
            child: Row(
              children: [
                Icon(Icons.warning, color: context.textSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'No covered materials available. Please mark some materials as covered first.',
                    style: TextStyle(color: context.textPrimary),
                  ),
                ),
              ],
            ),
          )
        else
          ..._availableMaterials
              .map((material) => _buildMaterialCard(material)),
      ],
    );
  }

  Widget _buildMaterialCard(StudyMaterial material) {
    final isSelected = _selectedMaterialIds.contains(material.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _toggleMaterial(material.id),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSelected ? context.surfaceColor : context.surfaceColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected ? Colors.deepPurple : context.dividerColor,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Checkbox(
                  value: isSelected,
                  onChanged: (value) => _toggleMaterial(material.id),
                  fillColor: WidgetStateProperty.all(Colors.deepPurple),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        material.displayName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${material.stats.availableQuestions} questions available',
                        style: TextStyle(
                          fontSize: 12,
                          color: context.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  isSelected
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: isSelected ? Colors.deepPurple : context.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubjectSelection() {
    final subjects = [
      'Biology',
      'Physics',
      'Chemistry',
      'Mathematics',
      'History',
      'Geography',
      'English',
      'Other'
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Subject',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _selectedSubject.isEmpty ? null : _selectedSubject,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Select subject',
          ),
          items: subjects.map((subject) {
            return DropdownMenuItem(
              value: subject,
              child: Text(subject),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedSubject = value ?? '';
            });
          },
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please select a subject';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildBattleSettings() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Battle Settings',
          style: ResponsiveTypography.headline2(context)
              .copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),

        // Question Count
        _buildSliderSetting(
          'Number of Questions',
          _questionCount.toDouble(),
          5.0,
          50.0,
          (value) => setState(() => _questionCount = value.round()),
        ),

        const SizedBox(height: 16),

        // Time Per Question
        _buildSliderSetting(
          'Time Per Question (seconds)',
          _timePerQuestion.toDouble(),
          10.0,
          60.0,
          (value) => setState(() => _timePerQuestion = value.round()),
        ),

        const SizedBox(height: 16),

        // Battle Mode
        _buildModeSelection(),

        const SizedBox(height: 16),

        // Difficulty
        _buildDifficultySelection(),

        const SizedBox(height: 16),

        // Max Players
        _buildMaxPlayersSelection(),

        const SizedBox(height: 16),

        // Battle Access
        _buildAccessSelection(),
      ],
    );
  }

  Widget _buildSliderSetting(String title, double value, double min, double max,
      ValueChanged<double> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              value.round().toString(),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.deepPurple,
              ),
            ),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: (max - min).round(),
          onChanged: onChanged,
          // Colors handled by theme; keep default track colors
        ),
      ],
    );
  }

  Widget _buildModeSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Battle Mode',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Row(
          children: BattleMode.values.map((mode) {
            final isSelected = _selectedMode == mode;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedMode = mode),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: isSelected
                        ? const LinearGradient(
                            colors: [Color(0xFF3F51B5), Color(0xFF009688)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    color: isSelected ? null : context.surfaceColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected
                          ? context.overlayIconColor.withValues(alpha: 0.2)
                          : Colors.transparent,
                      width: 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        mode.icon,
                        color: isSelected
                            ? context.overlayIconColor
                            : context.textPrimary,
                        size: 28,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        mode.displayName,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isSelected
                              ? context.overlayTextColor
                              : context.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        mode.description,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isSelected
                              ? context.overlayTextColor.withValues(alpha: 0.9)
                              : context.textSecondary,
                          fontSize: 10,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildDifficultySelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Difficulty',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Row(
          children: BattleDifficulty.values.map((difficulty) {
            final isSelected = _difficulty == difficulty;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _difficulty = difficulty),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color:
                        isSelected ? Colors.deepPurple : context.surfaceColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _getDifficultyIcon(difficulty),
                        color: isSelected
                            ? context.onPrimaryColor
                            : _getDifficultyColor(difficulty),
                        size: 24,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        difficulty.name.toUpperCase(),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isSelected
                              ? context.onPrimaryColor
                              : context.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  IconData _getDifficultyIcon(BattleDifficulty difficulty) {
    switch (difficulty) {
      case BattleDifficulty.easy:
        return Icons.circle; // 🟢 Green circle
      case BattleDifficulty.medium:
        return Icons.circle; // 🟡 Yellow circle
      case BattleDifficulty.hard:
        return Icons.circle; // 🔴 Red circle
      case BattleDifficulty.mixed:
        return Icons.star; // ⭐ Star for mixed difficulty
    }
  }

  Color _getDifficultyColor(BattleDifficulty difficulty) {
    switch (difficulty) {
      case BattleDifficulty.easy:
        return const Color(0xFF4CAF50); // Green
      case BattleDifficulty.medium:
        return const Color(0xFFFFA726); // Orange/Yellow
      case BattleDifficulty.hard:
        return const Color(0xFFEF5350); // Red
      case BattleDifficulty.mixed:
        return const Color(0xFF9C27B0); // Purple for mixed
    }
  }

  Widget _buildMaxPlayersSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Maximum Players',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Row(
          children: [2, 4, 6, 8, 10].map((count) {
            final isSelected = _maxPlayers == count;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _maxPlayers = count),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color:
                        isSelected ? Colors.deepPurple : context.surfaceColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    count == 10 ? '∞' : count.toString(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isSelected
                          ? context.onPrimaryColor
                          : context.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildAccessSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Battle Access',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        SegmentedButton<BattleAccess>(
          segments: [
            for (final access in BattleAccess.values)
              ButtonSegment(
                value: access,
                label: Text(_getAccessTitle(access)),
                icon: const Icon(Icons.security),
              ),
          ],
          selected: {_access},
          onSelectionChanged: (selection) {
            setState(() => _access = selection.first);
          },
        ),
      ],
    );
  }

  Widget _buildAdvancedSettings() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Advanced Settings',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 16),

        // Enable Grading
        SwitchListTile(
          title: const Text('Enable Grading'),
          subtitle: const Text('Show letter grades and percentages'),
          value: _enableGrading,
          onChanged: (value) => setState(() => _enableGrading = value),
          thumbColor: const WidgetStatePropertyAll(Colors.deepPurple),
        ),

        // Battle Modifiers
        const Text(
          'Battle Modifiers',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        ...BattleModifier.values.map((modifier) {
          final isSelected = _modifiers.contains(modifier);
          return CheckboxListTile(
            title: Text(_getModifierTitle(modifier)),
            subtitle: Text(_getModifierDescription(modifier)),
            value: isSelected,
            onChanged: (value) {
              setState(() {
                if (value!) {
                  _modifiers.add(modifier);
                } else {
                  _modifiers.remove(modifier);
                }
              });
            },
            fillColor: const WidgetStatePropertyAll(Colors.deepPurple),
          );
        }),
      ],
    );
  }

  Widget _buildCreateButton() {
    final canCreate = _selectedType == BattleType.quick
        ? _selectedFile != null && _selectedSubject.isNotEmpty
        : _selectedMaterialIds.isNotEmpty;

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: canCreate && !_isProcessing ? _createBattle : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.deepPurple,
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        child: _isProcessing
            ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  SizedBox(width: 12),
                  Text('Creating Battle...'),
                ],
              )
            : const Text(
                'Create Battle',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
      ),
    );
  }

  // Helper methods
  String _getAccessTitle(BattleAccess access) {
    switch (access) {
      case BattleAccess.public:
        return 'Public';
      case BattleAccess.private:
        return 'Private';
      case BattleAccess.friendsOnly:
        return 'Friends Only';
    }
  }

  String _getModifierTitle(BattleModifier modifier) {
    switch (modifier) {
      case BattleModifier.lifelines:
        return 'Lifelines';
      case BattleModifier.speedRound:
        return 'Speed Round';
      case BattleModifier.bonusQuestions:
        return 'Bonus Questions';
      case BattleModifier.accuracyMode:
        return 'Accuracy Mode';
      case BattleModifier.teamMode:
        return 'Team Mode';
      case BattleModifier.handicap:
        return 'Handicap System';
    }
  }

  String _getModifierDescription(BattleModifier modifier) {
    switch (modifier) {
      case BattleModifier.lifelines:
        return '50/50, extra time, and skip options';
      case BattleModifier.speedRound:
        return 'Faster questions at the end';
      case BattleModifier.bonusQuestions:
        return 'Random high-value questions';
      case BattleModifier.accuracyMode:
        return 'Wrong answers deduct points';
      case BattleModifier.teamMode:
        return 'Players compete in teams';
      case BattleModifier.handicap:
        return 'Adjust difficulty by skill level';
    }
  }

  // Action methods
  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'txt', 'jpg', 'jpeg', 'png'],
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _selectedFile = File(result.files.single.path!);
        });
        await _extractTextFromFile();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking file: $e')),
      );
    }
  }

  Future<void> _takePhoto() async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(source: ImageSource.camera);

      if (image != null) {
        setState(() {
          _selectedFile = File(image.path);
        });
        await _extractTextFromFile();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error taking photo: $e')),
      );
    }
  }

  Future<void> _extractTextFromFile() async {
    if (_selectedFile == null) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      // Extract text from uploaded file
      final extractedText = await _doExtractTextFromFile(_selectedFile!);

      setState(() {
        _extractedText = extractedText;
        _isProcessing = false;
      });
    } catch (e) {
      setState(() {
        _isProcessing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error extracting text: $e')),
      );
    }
  }

  void _toggleMaterial(String materialId) {
    setState(() {
      if (_selectedMaterialIds.contains(materialId)) {
        _selectedMaterialIds.remove(materialId);
      } else {
        _selectedMaterialIds.add(materialId);
      }
    });
  }

  Future<void> _createBattle() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      BattleCreationResult result;

      if (_selectedType == BattleType.quick) {
        result = await _battleService.createQuickBattle(
          name: _nameController.text.trim(),
          documentText: _extractedText,
          subject: _selectedSubject,
          questionCount: _questionCount,
          difficulty: _difficulty,
          timePerQuestion: _timePerQuestion,
          maxPlayers: _maxPlayers,
          access: _access,
          enableGrading: _enableGrading,
          modifiers: _modifiers,
          mode: _selectedMode,
        );
      } else {
        result = await _battleService.createLibraryBattle(
          name: _nameController.text.trim(),
          materialIds: _selectedMaterialIds,
          questionCount: _questionCount,
          difficulty: _difficulty,
          timePerQuestion: _timePerQuestion,
          maxPlayers: _maxPlayers,
          access: _access,
          enableGrading: _enableGrading,
          modifiers: _modifiers,
          mode: _selectedMode,
        );
      }

      if (!result.isSuccess) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result.error ?? 'Failed to create battle')),
          );
        }
      } else {
        // Success - show battle code dialog if private, otherwise show success
        if (mounted) {
          if (_access == BattleAccess.private && result.battleCode != null) {
            _showBattleCodeDialog(result.battleCode!, result.battleId);
          } else {
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Battle created successfully!')),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating battle: $e')),
        );
      }
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  void _showBattleCodeDialog(String battleCode, String battleId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.lock, color: Colors.orange),
            SizedBox(width: 12),
            Text('Private Battle Code'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Share this code with friends to join your battle:',
              style: TextStyle(fontSize: 14),
            ),
            SizedBox(height: 20),
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue, width: 2),
              ),
              child: Text(
                battleCode,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                  color: Colors.blue.shade900,
                ),
              ),
            ),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  icon: Icon(Icons.copy),
                  label: Text('Copy'),
                  onPressed: () => _copyCode(battleCode),
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                ),
                ElevatedButton.icon(
                  icon: Icon(Icons.share),
                  label: Text('Share'),
                  onPressed: () => _shareCode(battleCode, battleId),
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            Text(
              '⏰ Code expires in 1 hour',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.of(context).pop();
            },
            child: Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.of(context).pushReplacementNamed(
                '/battle/enhanced',
                arguments: {'battleId': battleId},
              );
            },
            child: Text('Start Battle'),
          ),
        ],
      ),
    );
  }

  void _copyCode(String code) {
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 8),
            Text('Battle code copied to clipboard!'),
          ],
        ),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.green,
      ),
    );
  }

  void _shareCode(String code, String battleId) {
    final battleName = _nameController.text.trim();
    final shareText = '''
🎮 Join my Battle on FLAIRE!

Battle Name: $battleName
Battle Code: $code

Use this code to join the battle!
Code expires in 1 hour.
''';

    Share.share(
      shareText,
      subject: 'Join Battle - $battleName',
    );
  }

  Future<String> _doExtractTextFromFile(File file) async {
    try {
      // Use the real document text extraction service
      final extractionResult =
          await _extractionService.extractTextWithMetadata(file);

      // Show extraction summary to user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Extracted ${extractionResult.wordCount} words from ${extractionResult.fileName}',
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }

      return extractionResult.text;
    } catch (e) {
      // Handle errors gracefully
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error extracting text: $e'),
            backgroundColor: AppTheme.errorColor,
            duration: const Duration(seconds: 5),
          ),
        );
      }

      // Return error message for display
      return 'Error: Could not extract text from this file. Please try a different file or format.';
    }
  }
}
