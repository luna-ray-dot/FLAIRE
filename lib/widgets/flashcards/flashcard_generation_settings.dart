import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// 🎛️ Flashcard Generation Settings Widget
///
/// NotebookLM-style controls for customizing flashcard generation:
/// - Difficulty selection (Easy, Medium, Hard)
/// - Quantity adjustment (Fewer, Default, More)
/// - Focus areas (Key Concepts, Details, Applications)
/// - Advanced options (Diagrams, Examples, Memory Hooks)
///
/// Usage:
/// ```dart
/// FlashcardGenerationSettings(
///   onSettingsChanged: (settings) {
///     // Use settings for generation
///   },
/// )
/// ```
class FlashcardGenerationSettings extends StatefulWidget {
  final void Function(FlashcardSettings settings)? onSettingsChanged;
  final FlashcardSettings? initialSettings;
  final bool compact;

  const FlashcardGenerationSettings({
    super.key,
    this.onSettingsChanged,
    this.initialSettings,
    this.compact = false,
  });

  @override
  State<FlashcardGenerationSettings> createState() =>
      _FlashcardGenerationSettingsState();
}

class _FlashcardGenerationSettingsState
    extends State<FlashcardGenerationSettings> {
  late FlashcardSettings _settings;

  @override
  void initState() {
    super.initState();
    _settings = widget.initialSettings ?? FlashcardSettings();
  }

  void _updateSettings(FlashcardSettings newSettings) {
    setState(() => _settings = newSettings);
    widget.onSettingsChanged?.call(newSettings);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.compact) {
      return _buildCompactView();
    }
    return _buildFullView();
  }

  Widget _buildCompactView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Difficulty Row
        Row(
          children: [
            const Icon(Icons.speed, size: 18, color: Colors.grey),
            const SizedBox(width: 8),
            const Text('Difficulty:', style: TextStyle(fontSize: 13)),
            const SizedBox(width: 8),
            Expanded(child: _buildDifficultyChips(compact: true)),
          ],
        ),
        const SizedBox(height: 12),

        // Quantity Row
        Row(
          children: [
            const Icon(Icons.format_list_numbered,
                size: 18, color: Colors.grey),
            const SizedBox(width: 8),
            const Text('Quantity:', style: TextStyle(fontSize: 13)),
            const SizedBox(width: 8),
            Expanded(child: _buildQuantityChips(compact: true)),
          ],
        ),
      ],
    );
  }

  Widget _buildFullView() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(Icons.tune, color: AppTheme.primaryColor, size: 20),
              const SizedBox(width: 8),
              Text(
                'Flashcard Settings',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Difficulty Section
          _buildSectionTitle('Difficulty Level'),
          const SizedBox(height: 8),
          _buildDifficultyChips(),
          _buildDifficultyDescription(),
          const SizedBox(height: 16),

          // Quantity Section
          _buildSectionTitle('Flashcard Quantity'),
          const SizedBox(height: 8),
          _buildQuantitySlider(),
          const SizedBox(height: 16),

          // Focus Areas Section
          _buildSectionTitle('Focus Areas'),
          const SizedBox(height: 8),
          _buildFocusAreaChips(),
          const SizedBox(height: 16),

          // Advanced Options
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text(
              'Advanced Options',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            children: [
              _buildAdvancedOptions(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Colors.grey,
      ),
    );
  }

  Widget _buildDifficultyChips({bool compact = false}) {
    return Wrap(
      spacing: 8,
      children: FlashcardDifficulty.values.map((diff) {
        final isSelected = _settings.difficulty == diff;
        return ChoiceChip(
          label: Text(
            diff.label,
            style: TextStyle(fontSize: compact ? 11 : 13),
          ),
          selected: isSelected,
          onSelected: (selected) {
            if (selected) {
              _updateSettings(_settings.copyWith(difficulty: diff));
            }
          },
          selectedColor: diff.color.withValues(alpha: 0.3),
          avatar: isSelected
              ? Icon(diff.icon, size: compact ? 14 : 16, color: diff.color)
              : null,
          padding: compact
              ? const EdgeInsets.symmetric(horizontal: 4)
              : const EdgeInsets.symmetric(horizontal: 8),
        );
      }).toList(),
    );
  }

  Widget _buildDifficultyDescription() {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        _settings.difficulty.description,
        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
      ),
    );
  }

  Widget _buildQuantityChips({bool compact = false}) {
    return Wrap(
      spacing: 8,
      children: FlashcardQuantity.values.map((qty) {
        final isSelected = _settings.quantity == qty;
        return ChoiceChip(
          label: Text(
            qty.label,
            style: TextStyle(fontSize: compact ? 11 : 13),
          ),
          selected: isSelected,
          onSelected: (selected) {
            if (selected) {
              _updateSettings(_settings.copyWith(quantity: qty));
            }
          },
          selectedColor: AppTheme.primaryColor.withValues(alpha: 0.2),
          padding: compact
              ? const EdgeInsets.symmetric(horizontal: 4)
              : const EdgeInsets.symmetric(horizontal: 8),
        );
      }).toList(),
    );
  }

  Widget _buildQuantitySlider() {
    return Column(
      children: [
        Row(
          children: [
            const Icon(Icons.remove_circle_outline,
                size: 20, color: Colors.grey),
            Expanded(
              child: Slider(
                value: _settings.quantity.multiplier,
                min: 0.5,
                max: 2.0,
                divisions: 3,
                label: _settings.quantity.label,
                onChanged: (value) {
                  final qty = FlashcardQuantity.values.firstWhere(
                    (q) => q.multiplier == value,
                    orElse: () => FlashcardQuantity.normal,
                  );
                  _updateSettings(_settings.copyWith(quantity: qty));
                },
              ),
            ),
            const Icon(Icons.add_circle_outline, size: 20, color: Colors.grey),
          ],
        ),
        Text(
          '${_settings.quantity.label} (${(_settings.quantity.multiplier * 100).toInt()}% of default)',
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
      ],
    );
  }

  Widget _buildFocusAreaChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: FlashcardFocusArea.values.map((area) {
        final isSelected = _settings.focusAreas.contains(area);
        return FilterChip(
          label: Text(area.label, style: const TextStyle(fontSize: 12)),
          selected: isSelected,
          onSelected: (selected) {
            final newAreas =
                List<FlashcardFocusArea>.from(_settings.focusAreas);
            if (selected) {
              newAreas.add(area);
            } else {
              newAreas.remove(area);
            }
            _updateSettings(_settings.copyWith(focusAreas: newAreas));
          },
          avatar: Icon(area.icon, size: 16),
          selectedColor: AppTheme.primaryColor.withValues(alpha: 0.2),
        );
      }).toList(),
    );
  }

  Widget _buildAdvancedOptions() {
    return Column(
      children: [
        SwitchListTile(
          title: const Text('Include Diagrams', style: TextStyle(fontSize: 14)),
          subtitle: const Text(
            'Generate visual aids for complex concepts',
            style: TextStyle(fontSize: 12),
          ),
          value: _settings.includeDiagrams,
          onChanged: (value) {
            _updateSettings(_settings.copyWith(includeDiagrams: value));
          },
          contentPadding: EdgeInsets.zero,
        ),
        SwitchListTile(
          title: const Text('Include Examples', style: TextStyle(fontSize: 14)),
          subtitle: const Text(
            'Add real-world examples for each concept',
            style: TextStyle(fontSize: 12),
          ),
          value: _settings.includeExamples,
          onChanged: (value) {
            _updateSettings(_settings.copyWith(includeExamples: value));
          },
          contentPadding: EdgeInsets.zero,
        ),
        SwitchListTile(
          title: const Text('Memory Hooks', style: TextStyle(fontSize: 14)),
          subtitle: const Text(
            'Include mnemonics and memory aids',
            style: TextStyle(fontSize: 12),
          ),
          value: _settings.includeMemoryHooks,
          onChanged: (value) {
            _updateSettings(_settings.copyWith(includeMemoryHooks: value));
          },
          contentPadding: EdgeInsets.zero,
        ),
        SwitchListTile(
          title: const Text('Source Citations', style: TextStyle(fontSize: 14)),
          subtitle: const Text(
            'Link flashcards to source document sections',
            style: TextStyle(fontSize: 12),
          ),
          value: _settings.includeCitations,
          onChanged: (value) {
            _updateSettings(_settings.copyWith(includeCitations: value));
          },
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }
}

// =========================================================================
// SETTINGS MODEL
// =========================================================================

/// Flashcard generation settings
class FlashcardSettings {
  final FlashcardDifficulty difficulty;
  final FlashcardQuantity quantity;
  final List<FlashcardFocusArea> focusAreas;
  final bool includeDiagrams;
  final bool includeExamples;
  final bool includeMemoryHooks;
  final bool includeCitations;

  FlashcardSettings({
    this.difficulty = FlashcardDifficulty.medium,
    this.quantity = FlashcardQuantity.normal,
    this.focusAreas = const [FlashcardFocusArea.keyConcepts],
    this.includeDiagrams = true,
    this.includeExamples = true,
    this.includeMemoryHooks = true,
    this.includeCitations = true,
  });

  FlashcardSettings copyWith({
    FlashcardDifficulty? difficulty,
    FlashcardQuantity? quantity,
    List<FlashcardFocusArea>? focusAreas,
    bool? includeDiagrams,
    bool? includeExamples,
    bool? includeMemoryHooks,
    bool? includeCitations,
  }) {
    return FlashcardSettings(
      difficulty: difficulty ?? this.difficulty,
      quantity: quantity ?? this.quantity,
      focusAreas: focusAreas ?? this.focusAreas,
      includeDiagrams: includeDiagrams ?? this.includeDiagrams,
      includeExamples: includeExamples ?? this.includeExamples,
      includeMemoryHooks: includeMemoryHooks ?? this.includeMemoryHooks,
      includeCitations: includeCitations ?? this.includeCitations,
    );
  }

  /// Convert to map for API calls
  Map<String, dynamic> toMap() => {
        'difficulty': difficulty.name,
        'quantityMultiplier': quantity.multiplier,
        'focusAreas': focusAreas.map((a) => a.name).toList(),
        'includeDiagrams': includeDiagrams,
        'includeExamples': includeExamples,
        'includeMemoryHooks': includeMemoryHooks,
        'includeCitations': includeCitations,
      };
}

/// Difficulty levels for flashcard generation
enum FlashcardDifficulty {
  easy(
    label: 'Easy',
    description: 'Basic recall questions testing fundamental concepts',
    icon: Icons.sentiment_satisfied,
    color: Colors.green,
  ),
  medium(
    label: 'Medium',
    description: 'Application questions requiring understanding and analysis',
    icon: Icons.sentiment_neutral,
    color: Colors.orange,
  ),
  hard(
    label: 'Hard',
    description: 'Complex synthesis and evaluation questions',
    icon: Icons.sentiment_dissatisfied,
    color: Colors.red,
  );

  final String label;
  final String description;
  final IconData icon;
  final Color color;

  const FlashcardDifficulty({
    required this.label,
    required this.description,
    required this.icon,
    required this.color,
  });
}

/// Quantity presets for flashcard generation
enum FlashcardQuantity {
  fewer(label: 'Fewer', multiplier: 0.5),
  normal(label: 'Normal', multiplier: 1.0),
  more(label: 'More', multiplier: 1.5),
  maximum(label: 'Maximum', multiplier: 2.0);

  final String label;
  final double multiplier;

  const FlashcardQuantity({required this.label, required this.multiplier});
}

/// Focus areas for flashcard content
enum FlashcardFocusArea {
  keyConcepts(label: 'Key Concepts', icon: Icons.lightbulb_outline),
  definitions(label: 'Definitions', icon: Icons.menu_book),
  applications(label: 'Applications', icon: Icons.build_outlined),
  comparisons(label: 'Comparisons', icon: Icons.compare_arrows),
  processes(label: 'Processes', icon: Icons.account_tree),
  formulas(label: 'Formulas', icon: Icons.functions);

  final String label;
  final IconData icon;

  const FlashcardFocusArea({required this.label, required this.icon});
}
