import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/enhanced_battle.dart';
import '../../models/study_material.dart';
import '../../services/enhanced_battle_service.dart';
import '../../services/study_materials_service.dart';
import '../../services/document_extraction_service.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../theme/app_theme.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';
import 'widgets/battle_code_display_screen.dart';

/// 🚀 P1.1: Enterprise Battle Creation Wizard
/// Kahoot-style step-by-step battle creation experience
/// 3 Steps: Type Selection → Content & Settings → Privacy & Preview
class CreateBattleWizardScreen extends StatefulWidget {
  const CreateBattleWizardScreen({super.key});

  @override
  State<CreateBattleWizardScreen> createState() =>
      _CreateBattleWizardScreenState();
}

class _CreateBattleWizardScreenState extends State<CreateBattleWizardScreen> {
  final EnhancedBattleService _battleService = EnhancedBattleService();
  final StudyMaterialsService _materialsService = StudyMaterialsService();
  final DocumentExtractionService _documentService =
      DocumentExtractionService();

  // Wizard State
  int _currentStep = 0;
  final _formKey = GlobalKey<FormState>();

  // Battle Configuration
  final _nameController = TextEditingController();
  BattleType _selectedType = BattleType.quick;
  BattleMode _selectedMode = BattleMode.turnBased;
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
  String _fileName = '';
  int _wordCount = 0;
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
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: SafeArea(
          child: Theme(
            data: Theme.of(context).copyWith(
              colorScheme: ColorScheme.light(
                primary: Colors.white,
                onSurface: Colors.white,
              ),
            ),
            child: Stepper(
              type: StepperType.horizontal,
              currentStep: _currentStep,
              onStepContinue: _onStepContinue,
              onStepCancel: _onStepCancel,
              onStepTapped: (step) => setState(() => _currentStep = step),
              controlsBuilder: _buildControls,
              steps: [
                // STEP 1: Battle Type Selection
                Step(
                  title:
                      const Text('Type', style: TextStyle(color: Colors.white)),
                  subtitle: const Text('Choose battle type',
                      style: TextStyle(color: Colors.white70, fontSize: 10)),
                  content: _buildTypeSelectionStep(),
                  isActive: _currentStep >= 0,
                  state:
                      _currentStep > 0 ? StepState.complete : StepState.indexed,
                ),
                // STEP 2: Content & Settings
                Step(
                  title: const Text('Content',
                      style: TextStyle(color: Colors.white)),
                  subtitle: const Text('Configure battle',
                      style: TextStyle(color: Colors.white70, fontSize: 10)),
                  content: _buildContentSettingsStep(),
                  isActive: _currentStep >= 1,
                  state:
                      _currentStep > 1 ? StepState.complete : StepState.indexed,
                ),
                // STEP 3: Privacy & Preview
                Step(
                  title: const Text('Preview',
                      style: TextStyle(color: Colors.white)),
                  subtitle: const Text('Review & create',
                      style: TextStyle(color: Colors.white70, fontSize: 10)),
                  content: _buildPreviewStep(),
                  isActive: _currentStep >= 2,
                  state:
                      _currentStep == 2 ? StepState.indexed : StepState.indexed,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================================
  // STEP 1: BATTLE TYPE SELECTION
  // ============================================================================

  Widget _buildTypeSelectionStep() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),

          // Battle Name Input
          GlassCard(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: TextFormField(
                controller: _nameController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Battle Name',
                  labelStyle: TextStyle(color: Colors.white70),
                  hintText: 'Enter a catchy battle name',
                  hintStyle: TextStyle(color: Colors.white38),
                  prefixIcon: Icon(Icons.text_fields, color: Colors.white70),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.white38),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.white),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a battle name';
                  }
                  return null;
                },
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Battle Type Cards (Quick vs Library)
          Text(
            'Choose Battle Type',
            style: ResponsiveTypography.headline2(context)
                .copyWith(color: Colors.white),
          ),
          const SizedBox(height: 12),

          _buildBattleTypeCard(
            type: BattleType.quick,
            title: '⚡ Quick Battle',
            description:
                'Upload a document and battle on its content instantly',
            icon: Icons.flash_on,
            color: Colors.amber,
          ),

          const SizedBox(height: 12),

          _buildBattleTypeCard(
            type: BattleType.library,
            title: '📚 Library Battle',
            description: 'Battle using questions from your study materials',
            icon: Icons.library_books,
            color: Colors.blue,
          ),

          const SizedBox(height: 24),

          // Battle Mode Selection
          Text(
            'Battle Mode',
            style: ResponsiveTypography.headline3(context)
                .copyWith(color: Colors.white),
          ),
          const SizedBox(height: 8),

          _buildModeSelector(),
        ],
      ),
    );
  }

  Widget _buildBattleTypeCard({
    required BattleType type,
    required String title,
    required String description,
    required IconData icon,
    required Color color,
  }) {
    final isSelected = _selectedType == type;

    return GestureDetector(
      onTap: () => setState(() => _selectedType = type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.3)
              : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? color : Colors.white38,
            width: isSelected ? 3 : 1,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 32),
              ),
              const SizedBox(width: 16),
              // Text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              // Checkmark
              if (isSelected) Icon(Icons.check_circle, color: color, size: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeSelector() {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            _buildModeOption(
              mode: BattleMode.turnBased,
              title: '🎯 Turn-Based',
              description: 'Players take turns answering questions',
            ),
            const Divider(color: Colors.white24),
            _buildModeOption(
              mode: BattleMode.simultaneous,
              title: '⚡ Simultaneous',
              description: 'All players answer at the same time',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeOption({
    required BattleMode mode,
    required String title,
    required String description,
  }) {
    final isSelected = _selectedMode == mode;

    return InkWell(
      onTap: () => setState(() => _selectedMode = mode),
      borderRadius: BorderRadius.circular(12),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white,
              width: 2,
            ),
            color: isSelected ? Colors.white : Colors.transparent,
          ),
          child: isSelected
              ? Center(
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.blue,
                    ),
                  ),
                )
              : null,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white70,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        subtitle: Text(
          description,
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
      ),
    );
  }

  // ============================================================================
  // STEP 2: CONTENT & SETTINGS
  // ============================================================================

  Widget _buildContentSettingsStep() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),

          // Type-specific content selection
          if (_selectedType == BattleType.quick)
            _buildQuickBattleContent()
          else
            _buildLibraryBattleContent(),

          const SizedBox(height: 24),

          // Battle Settings
          Text(
            'Battle Settings',
            style: ResponsiveTypography.headline2(context)
                .copyWith(color: Colors.white),
          ),
          const SizedBox(height: 12),

          _buildSettingsCard(),
        ],
      ),
    );
  }

  Widget _buildQuickBattleContent() {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '📄 Upload Document',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Upload a PDF, DOCX, or TXT file. Claude AI will generate questions automatically.',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 16),
            if (_selectedFile == null && !_isProcessing)
              ElevatedButton.icon(
                onPressed: _pickAndProcessDocument,
                icon: const Icon(Icons.upload_file),
                label: const Text('Choose File (PDF, DOCX, TXT)'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                ),
              )
            else if (_isProcessing)
              const Column(
                children: [
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(height: 12),
                  Text(
                    'Extracting text from document...',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              )
            else
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.description,
                            color: Colors.green, size: 32),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _fileName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$_wordCount words • ${_extractedText.length} characters',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.red),
                          onPressed: () => setState(() {
                            _selectedFile = null;
                            _extractedText = '';
                            _fileName = '';
                            _wordCount = 0;
                          }),
                        ),
                      ],
                    ),
                  ),
                  if (_extractedText.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle, color: Colors.green),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Ready! Claude AI will generate $_questionCount questions when you continue.',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// Pick document and extract text using DocumentExtractionService
  Future<void> _pickAndProcessDocument() async {
    setState(() => _isProcessing = true);

    try {
      final result = await _documentService.pickAndExtractDocument();

      if (result == null) {
        // User cancelled
        setState(() => _isProcessing = false);
        return;
      }

      // Validate extracted text
      if (!_documentService.validateTextForQuestions(result.extractedText)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                '❌ Document too short. Please upload a document with at least 100 words.',
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
        setState(() => _isProcessing = false);
        return;
      }

      setState(() {
        _selectedFile = File(result.filePath);
        _extractedText = result.extractedText;
        _fileName = result.fileName;
        _wordCount = result.wordCount;
        _isProcessing = false;
      });

      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '✅ Extracted ${result.wordCount} words from ${result.fileName}',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      setState(() => _isProcessing = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildLibraryBattleContent() {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '📚 Select Study Materials',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (_availableMaterials.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text(
                    'No study materials available',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _availableMaterials.length,
                itemBuilder: (context, index) {
                  final material = _availableMaterials[index];
                  final isSelected = _selectedMaterialIds.contains(material.id);

                  return CheckboxListTile(
                    value: isSelected,
                    onChanged: (value) {
                      setState(() {
                        if (value == true) {
                          _selectedMaterialIds.add(material.id);
                        } else {
                          _selectedMaterialIds.remove(material.id);
                        }
                      });
                    },
                    title: Text(
                      material.name,
                      style: const TextStyle(color: Colors.white),
                    ),
                    subtitle: Text(
                      material.subject,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    activeColor: Colors.white,
                    checkColor: Colors.blue,
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsCard() {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Question Count
            _buildSliderSetting(
              label: 'Question Count',
              value: _questionCount.toDouble(),
              min: 5,
              max: 50,
              divisions: 9,
              onChanged: (value) =>
                  setState(() => _questionCount = value.toInt()),
              suffix: 'questions',
            ),

            const Divider(color: Colors.white24),

            // Time Per Question
            _buildSliderSetting(
              label: 'Time Per Question',
              value: _timePerQuestion.toDouble(),
              min: 10,
              max: 120,
              divisions: 11,
              onChanged: (value) =>
                  setState(() => _timePerQuestion = value.toInt()),
              suffix: 'seconds',
            ),

            const Divider(color: Colors.white24),

            // Max Players
            _buildSliderSetting(
              label: 'Max Players',
              value: _maxPlayers.toDouble(),
              min: 2,
              max: 20,
              divisions: 18,
              onChanged: (value) => setState(() => _maxPlayers = value.toInt()),
              suffix: 'players',
            ),

            const Divider(color: Colors.white24),

            // Difficulty
            _buildDifficultySelector(),
          ],
        ),
      ),
    );
  }

  Widget _buildSliderSetting({
    required String label,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required void Function(double) onChanged,
    required String suffix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            Text(
              '${value.toInt()} $suffix',
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
          activeColor: Colors.white,
          inactiveColor: Colors.white24,
        ),
      ],
    );
  }

  Widget _buildDifficultySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Difficulty',
          style: TextStyle(color: Colors.white, fontSize: 16),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildDifficultyChip(
                BattleDifficulty.easy, '😊 Easy', Colors.green),
            _buildDifficultyChip(
                BattleDifficulty.medium, '😐 Medium', Colors.orange),
            _buildDifficultyChip(BattleDifficulty.hard, '😰 Hard', Colors.red),
          ],
        ),
      ],
    );
  }

  Widget _buildDifficultyChip(
      BattleDifficulty difficulty, String label, Color color) {
    final isSelected = _difficulty == difficulty;

    return GestureDetector(
      onTap: () => setState(() => _difficulty = difficulty),
      child: Chip(
        label: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white70,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        backgroundColor: isSelected
            ? color.withValues(alpha: 0.5)
            : Colors.white.withValues(alpha: 0.1),
        side: BorderSide(
          color: isSelected ? color : Colors.white38,
          width: isSelected ? 2 : 1,
        ),
      ),
    );
  }

  // ============================================================================
  // STEP 3: PREVIEW & CREATE
  // ============================================================================

  Widget _buildPreviewStep() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),

          // Privacy Settings
          Text(
            'Privacy Settings',
            style: ResponsiveTypography.headline2(context)
                .copyWith(color: Colors.white),
          ),
          const SizedBox(height: 12),

          _buildPrivacySelector(),

          const SizedBox(height: 24),

          // Battle Preview
          Text(
            'Battle Preview',
            style: ResponsiveTypography.headline2(context)
                .copyWith(color: Colors.white),
          ),
          const SizedBox(height: 12),

          _buildBattlePreviewCard(),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildPrivacySelector() {
    return Column(
      children: [
        GlassCard(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                _buildPrivacyOption(
                  access: BattleAccess.public,
                  title: '🌐 Public Battle',
                  description: 'Anyone can discover and join this battle',
                  icon: Icons.public,
                ),
                const Divider(color: Colors.white24),
                _buildPrivacyOption(
                  access: BattleAccess.private,
                  title: '🔒 Private Battle',
                  description: 'Only users with the battle code can join',
                  icon: Icons.lock,
                ),
              ],
            ),
          ),
        ),

        // Spectator Whitelist Management for Private Battles
        if (_access == BattleAccess.private) ...[
          const SizedBox(height: 16),
          GlassCard(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.visibility,
                        color: Colors.white70,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Spectator Access',
                        style: ResponsiveTypography.body1(context).copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'By default, private battles block all spectators. You can grant specific users permission to spectate this battle.',
                    style: ResponsiveTypography.body2(context).copyWith(
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () {
                      // Note: Whitelist can only be managed after battle is created
                      // Show info dialog
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Row(
                            children: [
                              Icon(Icons.info_outline, color: Colors.blue),
                              SizedBox(width: 8),
                              Text('Spectator Whitelist'),
                            ],
                          ),
                          content: const Text(
                            'You can manage spectator access after creating the battle.\n\n'
                            'Once the battle is created, you\'ll be able to:\n'
                            '• Search and add specific users\n'
                            '• Remove users from the whitelist\n'
                            '• View all whitelisted spectators\n\n'
                            'Only whitelisted users will be able to spectate your private battle.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Got it'),
                            ),
                          ],
                        ),
                      );
                    },
                    icon: const Icon(Icons.people_outline, size: 18),
                    label: const Text('Manage Spectators (After Creation)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.withValues(alpha: 0.2),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPrivacyOption({
    required BattleAccess access,
    required String title,
    required String description,
    required IconData icon,
  }) {
    final isSelected = _access == access;

    return InkWell(
      onTap: () => setState(() => _access = access),
      borderRadius: BorderRadius.circular(12),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white,
              width: 2,
            ),
            color: isSelected ? Colors.white : Colors.transparent,
          ),
          child: isSelected
              ? Center(
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.blue,
                    ),
                  ),
                )
              : null,
        ),
        title: Row(
          children: [
            Icon(icon,
                color: isSelected ? Colors.white : Colors.white70, size: 20),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
        subtitle: Text(
          description,
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
      ),
    );
  }

  Widget _buildBattlePreviewCard() {
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Battle Name
            Text(
              _nameController.text.trim().isEmpty
                  ? 'Unnamed Battle'
                  : _nameController.text.trim(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Battle Info Grid
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _buildInfoChip(
                    Icons.category,
                    _selectedType == BattleType.quick
                        ? 'Quick Battle'
                        : 'Library Battle'),
                _buildInfoChip(
                    Icons.speed,
                    _selectedMode == BattleMode.turnBased
                        ? 'Turn-Based'
                        : 'Real-Time'),
                _buildInfoChip(Icons.quiz, '$_questionCount Questions'),
                _buildInfoChip(Icons.timer, '$_timePerQuestion sec/Q'),
                _buildInfoChip(Icons.people, 'Max $_maxPlayers Players'),
                _buildInfoChip(Icons.signal_cellular_alt,
                    _difficulty.toString().split('.').last.toUpperCase()),
                _buildInfoChip(
                  _access == BattleAccess.public ? Icons.public : Icons.lock,
                  _access == BattleAccess.public ? 'Public' : 'Private',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label) {
    return Chip(
      avatar: Icon(icon, size: 16, color: Colors.white),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      backgroundColor: Colors.white.withValues(alpha: 0.2),
      labelStyle: const TextStyle(color: Colors.white),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }

  // ============================================================================
  // STEP NAVIGATION
  // ============================================================================

  void _onStepContinue() {
    // 🐛 DEBUG: Log current step and validation status
    print('🎮 Battle Wizard: Continue clicked on step $_currentStep');

    if (_currentStep < 2) {
      // Validate current step
      if (_currentStep == 0 && !_formKey.currentState!.validate()) {
        print('❌ Step 0 validation failed');
        return;
      }

      if (_currentStep == 1) {
        // Validate content is selected
        if (_selectedType == BattleType.quick && _extractedText.isEmpty) {
          print('❌ Step 1 validation failed: No document uploaded');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please upload a document first')),
          );
          return;
        }
        if (_selectedType == BattleType.library &&
            _selectedMaterialIds.isEmpty) {
          print('❌ Step 1 validation failed: No materials selected');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Please select at least one study material')),
          );
          return;
        }
        print('✅ Step 1 validation passed');
      }

      print('✅ Moving to step ${_currentStep + 1}');
      setState(() => _currentStep++);
    } else {
      // Create battle
      print('🎮 Creating battle...');
      _createBattle();
    }
  }

  void _onStepCancel() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    } else {
      Navigator.of(context).pop();
    }
  }

  Widget _buildControls(BuildContext context, ControlsDetails details) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        children: [
          if (_currentStep > 0)
            TextButton(
              onPressed: details.onStepCancel,
              child: const Text('Back', style: TextStyle(color: Colors.white)),
            ),
          const Spacer(),
          ElevatedButton(
            onPressed: _isProcessing ? null : details.onStepContinue,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.blue,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            ),
            child: _isProcessing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_currentStep == 2 ? 'Create Battle' : 'Continue'),
          ),
        ],
      ),
    );
  }

  // ============================================================================
  // BATTLE CREATION
  // ============================================================================

  Future<void> _createBattle() async {
    setState(() => _isProcessing = true);

    // ✅ FIX: Show progress dialog with AI generation message
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                '🤖 AI is generating battle questions...',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'This may take 30-60 seconds',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );

    try {
      Map<String, dynamic>? battleData;

      if (_selectedType == BattleType.quick) {
        battleData = await _battleService.createQuickBattleWithData(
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
        battleData = await _battleService.createLibraryBattleWithData(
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

      // Close progress dialog
      if (mounted) Navigator.pop(context);

      if (battleData == null || battleData.containsKey('error')) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(battleData?['error'] ?? 'Failed to create battle'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } else {
        // Success - show success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Battle created successfully!'),
              backgroundColor: Colors.green,
            ),
          );

          // Navigate to battle code display (replaces current screen)
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => BattleCodeDisplayScreen(
                battleCode: battleData?['battleCode'] ?? 'N/A',
                battleId: battleData?['battleId'] ?? '',
                battleName: _nameController.text.trim(),
              ),
            ),
          );
        }
      }
    } catch (e) {
      // Close progress dialog
      if (mounted) Navigator.pop(context);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }
}
