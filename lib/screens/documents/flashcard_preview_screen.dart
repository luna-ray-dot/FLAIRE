import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../models/flashcard.dart';
import '../../l10n/app_localizations.dart';
import '../marketplace/publish_screen.dart';
import '../study/flashcard_session_screen.dart';

/// Preview screen for generated flashcards from documents
/// Allows users to review, edit, and confirm flashcards before saving
class FlashcardPreviewScreen extends StatefulWidget {
  final String documentId;
  final String documentName;
  final List<Map<String, dynamic>> generatedCards;
  final String subjectId;
  final String userId;

  const FlashcardPreviewScreen({
    super.key,
    required this.documentId,
    required this.documentName,
    required this.generatedCards,
    required this.subjectId,
    required this.userId,
  });

  @override
  State<FlashcardPreviewScreen> createState() => _FlashcardPreviewScreenState();
}

class _FlashcardPreviewScreenState extends State<FlashcardPreviewScreen> {
  late List<Map<String, dynamic>> _cards;
  final Set<int> _selectedCards = {};
  bool _selectMode = false;
  bool _isSaving = false;
  int _currentCardIndex = 0;
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    _cards = List.from(widget.generatedCards);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: AppTheme.gradientText(
          l10n?.reviewFlashcards ?? 'Review Flashcards',
          style: Theme.of(context).textTheme.titleLarge!,
        ),
        elevation: 0,
        backgroundColor: AppTheme.primaryColor,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_selectMode)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _selectedCards.isEmpty ? null : _deleteSelectedCards,
              tooltip: l10n?.deleteSelected ?? 'Delete Selected',
            )
          else
            IconButton(
              icon: const Icon(Icons.checklist),
              onPressed: () => setState(() => _selectMode = true),
              tooltip: l10n?.selectCards ?? 'Select Cards',
            ),
          if (_selectMode)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => setState(() {
                _selectMode = false;
                _selectedCards.clear();
              }),
              tooltip: l10n?.cancel ?? 'Cancel',
            ),
        ],
      ),
      body: Column(
        children: [
          // Header stats
          _buildHeaderStats(),

          // Card viewer
          Expanded(
            child: _cards.isEmpty
                ? _buildEmptyState()
                : _selectMode
                    ? _buildSelectModeList()
                    : _buildCardPageView(),
          ),

          // Action buttons
          _buildActionButtons(),
        ],
      ),
    );
  }

  Widget _buildHeaderStats() {
    final l10n = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsets.all(AppTheme.spacingM),
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTheme.gradientText(
            l10n?.generatedFrom(widget.documentName) ??
                'Generated from: ${widget.documentName}',
            style: ResponsiveTypography.title2(context),
          ),
          const SizedBox(height: AppTheme.spacingM),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                icon: Icons.style,
                label: l10n?.totalCards ?? 'Total Cards',
                value: '${_cards.length}',
                color: AppTheme.primaryColor,
              ),
              _buildStatItem(
                icon: Icons.check_circle_outline,
                label: l10n?.selected ?? 'Selected',
                value: '${_selectMode ? _selectedCards.length : _cards.length}',
                color: AppTheme.successColor,
              ),
              _buildStatItem(
                icon: Icons.topic,
                label: l10n?.topics ?? 'Topics',
                value: '${_getUniqueTopics().length}',
                color: AppTheme.accentColor,
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: -0.2, end: 0);
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: AppTheme.spacingS),
        Text(
          value,
          style: ResponsiveTypography.headline2(context).copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: AppTheme.spacingXS),
        Text(
          label,
          style: ResponsiveTypography.caption1(context).copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildCardPageView() {
    return Column(
      children: [
        // Progress indicator
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingL),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${_currentCardIndex + 1} / ${_cards.length}',
                style: ResponsiveTypography.body1(context).copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusS),
                  child: LinearProgressIndicator(
                    value: (_currentCardIndex + 1) / _cards.length,
                    backgroundColor:
                        AppTheme.primaryColor.withValues(alpha: 0.2),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppTheme.primaryColor,
                    ),
                    minHeight: 6,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: AppTheme.spacingL),

        // Card page view
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: _cards.length,
            onPageChanged: (index) {
              setState(() => _currentCardIndex = index);
            },
            itemBuilder: (context, index) {
              return _buildFlashcardView(_cards[index], index);
            },
          ),
        ),

        // Navigation buttons
        Padding(
          padding: const EdgeInsets.all(AppTheme.spacingL),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filled(
                icon: const Icon(Icons.arrow_back),
                onPressed: _currentCardIndex > 0
                    ? () {
                        _pageController.previousPage(
                          duration: 300.ms,
                          curve: Curves.easeInOut,
                        );
                      }
                    : null,
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  disabledBackgroundColor: Colors.grey.shade300,
                ),
              ),
              const SizedBox(width: AppTheme.spacingL),
              IconButton.filled(
                icon: const Icon(Icons.edit),
                onPressed: () => _editCard(index: _currentCardIndex),
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.accentColor,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              IconButton.filled(
                icon: const Icon(Icons.delete),
                onPressed: () => _deleteCard(index: _currentCardIndex),
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.errorColor,
                ),
              ),
              const SizedBox(width: AppTheme.spacingL),
              IconButton.filled(
                icon: const Icon(Icons.arrow_forward),
                onPressed: _currentCardIndex < _cards.length - 1
                    ? () {
                        _pageController.nextPage(
                          duration: 300.ms,
                          curve: Curves.easeInOut,
                        );
                      }
                    : null,
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  disabledBackgroundColor: Colors.grey.shade300,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFlashcardView(Map<String, dynamic> card, int index) {
    // Support both old (front/back) and new (concept/conceptNotes) formats
    final concept =
        card['concept']?.toString() ?? card['topic']?.toString() ?? '';
    final conceptNotes = card['conceptNotes']?.toString() ??
        card['front']?.toString() ??
        'No content';
    final question = card['question']?.toString() ?? '';
    final options = card['options'] as List? ?? [];
    final correctAnswer = card['correctAnswer'] as int? ?? 0;
    final explanation = card['explanation']?.toString() ??
        card['back']?.toString() ??
        'No answer';
    final visualCue = card['visualCue']?.toString();
    final memoryHook = card['memoryHook']?.toString();
    final bloomsLevel = card['bloomsLevel']?.toString();
    final examples = card['examples'] as List?;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingL),
      child: GlassCard(
        borderRadius: AppTheme.radiusL,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.spacingXL),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Concept header with topic tag
              if (concept.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacingM,
                    vertical: AppTheme.spacingS,
                  ),
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(AppTheme.radiusS),
                  ),
                  child: Text(
                    concept,
                    style: ResponsiveTypography.title2(context).copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

              const SizedBox(height: AppTheme.spacingL),

              // Difficulty and Bloom's level indicators
              Row(
                children: [
                  const Icon(
                    Icons.star,
                    color: AppTheme.warningColor,
                    size: 20,
                  ),
                  const SizedBox(width: AppTheme.spacingS),
                  Text(
                    'Difficulty: ${_getDifficultyLabel(card['difficulty'])}',
                    style: ResponsiveTypography.caption1(context).copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  if (bloomsLevel != null) ...[
                    const SizedBox(width: AppTheme.spacingL),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingS,
                        vertical: AppTheme.spacingXS,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.accentColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(AppTheme.radiusS),
                      ),
                      child: Text(
                        bloomsLevel.toUpperCase(),
                        style: ResponsiveTypography.caption1(context).copyWith(
                          color: AppTheme.accentColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              const Divider(height: AppTheme.spacingXL * 2),

              // CONCEPT NOTES (Study Material - Front of card)
              AppTheme.gradientText(
                '📚 Study Material:',
                style: ResponsiveTypography.title2(context).copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppTheme.spacingM),
              Text(
                conceptNotes,
                style: ResponsiveTypography.body1(context).copyWith(
                  height: 1.6,
                ),
              ),

              // VISUAL CUE (if available)
              if (visualCue != null && visualCue.isNotEmpty) ...[
                const SizedBox(height: AppTheme.spacingL),
                Container(
                  padding: const EdgeInsets.all(AppTheme.spacingM),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                    border:
                        Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.visibility,
                          color: Colors.blue, size: 20),
                      const SizedBox(width: AppTheme.spacingS),
                      Expanded(
                        child: Text(
                          '💡 Visualize: $visualCue',
                          style: ResponsiveTypography.body2(context).copyWith(
                            color: Colors.blue.shade700,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // MEMORY HOOK (if available)
              if (memoryHook != null && memoryHook.isNotEmpty) ...[
                const SizedBox(height: AppTheme.spacingM),
                Container(
                  padding: const EdgeInsets.all(AppTheme.spacingM),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                    border:
                        Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lightbulb,
                          color: Colors.orange, size: 20),
                      const SizedBox(width: AppTheme.spacingS),
                      Expanded(
                        child: Text(
                          '🧠 Remember: $memoryHook',
                          style: ResponsiveTypography.body2(context).copyWith(
                            color: Colors.orange.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // EXAMPLES (if available)
              if (examples != null && examples.isNotEmpty) ...[
                const SizedBox(height: AppTheme.spacingL),
                AppTheme.gradientText(
                  '📝 Examples:',
                  style: ResponsiveTypography.body1(context).copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingS),
                ...examples.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final example = entry.value as Map<String, dynamic>;
                  final isCounterExample =
                      example.containsKey('counterExample') ||
                          example.containsKey('problem');
                  return Container(
                    margin: const EdgeInsets.only(bottom: AppTheme.spacingS),
                    padding: const EdgeInsets.all(AppTheme.spacingM),
                    decoration: BoxDecoration(
                      color: isCounterExample
                          ? Colors.red.withValues(alpha: 0.1)
                          : Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusS),
                      border: Border.all(
                        color: isCounterExample
                            ? Colors.red.withValues(alpha: 0.3)
                            : Colors.green.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isCounterExample
                              ? '❌ Common Mistake:'
                              : '✅ Example ${idx + 1}:',
                          style:
                              ResponsiveTypography.caption1(context).copyWith(
                            fontWeight: FontWeight.bold,
                            color: isCounterExample
                                ? Colors.red
                                : Colors.green.shade700,
                          ),
                        ),
                        const SizedBox(height: AppTheme.spacingXS),
                        Text(
                          example['scenario']?.toString() ??
                              example['counterExample']?.toString() ??
                              '',
                          style: ResponsiveTypography.body2(context),
                        ),
                        if (example['application'] != null ||
                            example['problem'] != null)
                          Padding(
                            padding:
                                const EdgeInsets.only(top: AppTheme.spacingXS),
                            child: Text(
                              example['application']?.toString() ??
                                  example['problem']?.toString() ??
                                  '',
                              style: ResponsiveTypography.caption1(context)
                                  .copyWith(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              ],

              const Divider(height: AppTheme.spacingXL * 2),

              // QUESTION (Test - Back of card)
              if (question.isNotEmpty) ...[
                AppTheme.gradientText(
                  '❓ Test Question:',
                  style: ResponsiveTypography.title2(context).copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingM),
                Text(
                  question,
                  style: ResponsiveTypography.body1(context).copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),

                // Options
                if (options.isNotEmpty) ...[
                  const SizedBox(height: AppTheme.spacingL),
                  ...options.asMap().entries.map((entry) {
                    final optIdx = entry.key;
                    final option = entry.value.toString();
                    final isCorrect = optIdx == correctAnswer;
                    return Container(
                      margin: const EdgeInsets.only(bottom: AppTheme.spacingS),
                      padding: const EdgeInsets.all(AppTheme.spacingM),
                      decoration: BoxDecoration(
                        color: isCorrect
                            ? Colors.green.withValues(alpha: 0.2)
                            : Colors.grey.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusS),
                        border: Border.all(
                          color:
                              isCorrect ? Colors.green : Colors.grey.shade300,
                          width: isCorrect ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isCorrect
                                  ? Colors.green
                                  : Colors.grey.shade400,
                            ),
                            child: Center(
                              child: Text(
                                String.fromCharCode(65 + optIdx), // A, B, C, D
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppTheme.spacingM),
                          Expanded(
                            child: Text(
                              option,
                              style:
                                  ResponsiveTypography.body2(context).copyWith(
                                fontWeight: isCorrect
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isCorrect ? Colors.green.shade700 : null,
                              ),
                            ),
                          ),
                          if (isCorrect)
                            const Icon(Icons.check_circle,
                                color: Colors.green, size: 20),
                        ],
                      ),
                    );
                  }),
                ],
              ] else ...[
                // Fallback to old format
                AppTheme.gradientText(
                  'Answer:',
                  style: ResponsiveTypography.title2(context).copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingM),
                Text(
                  explanation,
                  style: ResponsiveTypography.body1(context),
                ),
              ],

              // EXPLANATION
              if (explanation.isNotEmpty && question.isNotEmpty) ...[
                const SizedBox(height: AppTheme.spacingL),
                Container(
                  padding: const EdgeInsets.all(AppTheme.spacingM),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.info_outline,
                              color: AppTheme.primaryColor, size: 20),
                          const SizedBox(width: AppTheme.spacingS),
                          Text(
                            'Explanation:',
                            style: ResponsiveTypography.body1(context).copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.spacingS),
                      Text(
                        explanation,
                        style: ResponsiveTypography.body2(context).copyWith(
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.9, 0.9)),
    );
  }

  Widget _buildSelectModeList() {
    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      itemCount: _cards.length,
      itemBuilder: (context, index) {
        final card = _cards[index];
        final isSelected = _selectedCards.contains(index);

        // Support both formats
        final concept = card['concept']?.toString() ??
            card['topic']?.toString() ??
            'Untitled';
        final conceptNotes = card['conceptNotes']?.toString() ??
            card['front']?.toString() ??
            'No content';
        final question = card['question']?.toString() ?? '';
        final bloomsLevel = card['bloomsLevel']?.toString();

        return GlassCard(
          margin: const EdgeInsets.only(bottom: AppTheme.spacingM),
          borderRadius: AppTheme.radiusM,
          child: CheckboxListTile(
            value: isSelected,
            onChanged: (value) {
              setState(() {
                if (value == true) {
                  _selectedCards.add(index);
                } else {
                  _selectedCards.remove(index);
                }
              });
            },
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    concept,
                    style: ResponsiveTypography.body1(context).copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (bloomsLevel != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingS,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.accentColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      bloomsLevel.toUpperCase(),
                      style: ResponsiveTypography.caption1(context).copyWith(
                        color: AppTheme.accentColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 9,
                      ),
                    ),
                  ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppTheme.spacingS),
                Text(
                  conceptNotes,
                  style: ResponsiveTypography.caption1(context).copyWith(
                    color: AppTheme.textSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (question.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppTheme.spacingS),
                    child: Text(
                      '❓ $question',
                      style: ResponsiveTypography.caption1(context).copyWith(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
            secondary: Icon(
              Icons.drag_indicator,
              color: AppTheme.textSecondary,
            ),
            activeColor: AppTheme.primaryColor,
          ),
        ).animate().fadeIn(delay: (index * 50).ms).slideX(begin: -0.2, end: 0);
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.style_outlined,
            size: 80,
            color: AppTheme.textSecondary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: AppTheme.spacingL),
          Text(
            'No flashcards to review',
            style: ResponsiveTypography.headline3(context).copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: AppTheme.spacingM),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Go Back'),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    if (_cards.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Discard all
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _isSaving ? null : _discardAll,
                icon: const Icon(Icons.close),
                label: const Text('Discard All'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.errorColor,
                  side: const BorderSide(color: AppTheme.errorColor),
                  padding:
                      const EdgeInsets.symmetric(vertical: AppTheme.spacingM),
                ),
              ),
            ),

            const SizedBox(width: AppTheme.spacingM),

            // Save flashcards
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveFlashcards,
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Icon(Icons.save),
                label: Text(
                    _isSaving ? 'Saving...' : 'Save ${_cards.length} Cards'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(vertical: AppTheme.spacingM),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Set<String> _getUniqueTopics() {
    return _cards
        .where((card) => card['topic'] != null)
        .map((card) => card['topic'].toString())
        .toSet();
  }

  String _getDifficultyLabel(dynamic difficulty) {
    final int level = difficulty is int ? difficulty : 3;
    switch (level) {
      case 1:
        return 'Very Easy';
      case 2:
        return 'Easy';
      case 3:
        return 'Medium';
      case 4:
        return 'Hard';
      case 5:
        return 'Very Hard';
      default:
        return 'Medium';
    }
  }

  void _editCard({required int index}) {
    final card = _cards[index];

    showDialog(
      context: context,
      builder: (context) => _EditCardDialog(
        card: card,
        onSave: (updatedCard) {
          setState(() {
            _cards[index] = updatedCard;
          });
        },
      ),
    );
  }

  void _deleteCard({required int index}) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Flashcard'),
        content: const Text('Are you sure you want to delete this flashcard?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _cards.removeAt(index);
                if (_currentCardIndex >= _cards.length && _cards.isNotEmpty) {
                  _currentCardIndex = _cards.length - 1;
                  _pageController.jumpToPage(_currentCardIndex);
                }
              });
              Navigator.pop(context);

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Flashcard deleted'),
                  backgroundColor: AppTheme.successColor,
                ),
              );
            },
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _deleteSelectedCards() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Selected Cards'),
        content: Text(
          'Are you sure you want to delete ${_selectedCards.length} flashcard(s)?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final int selectedCount = _selectedCards.length;
              setState(() {
                // Remove cards in reverse order to maintain indices
                final sortedIndices = _selectedCards.toList()
                  ..sort((a, b) => b.compareTo(a));
                for (final index in sortedIndices) {
                  _cards.removeAt(index);
                }
                _selectedCards.clear();
                _selectMode = false;
              });
              Navigator.pop(context);

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('$selectedCount flashcard(s) deleted'),
                  backgroundColor: AppTheme.successColor,
                ),
              );
            },
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _discardAll() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard All Flashcards'),
        content: const Text(
          'Are you sure you want to discard all generated flashcards? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close preview screen
            },
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveFlashcards() async {
    if (_cards.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No flashcards to save'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      print('🚀 Starting flashcard generation');
      print('📄 Document: ${widget.documentName}');
      print('👤 User ID: ${widget.userId}');
      print('📚 Subject ID: ${widget.subjectId}');

      // Step 1: Create a course document FIRST
      final courseId =
          FirebaseFirestore.instance.collection('courses').doc().id;
      print('✅ Course ID generated: $courseId');

      // Get subject name for course title
      final subjectDoc = await FirebaseFirestore.instance
          .collection('subjects')
          .doc(widget.subjectId)
          .get();
      final subjectName = subjectDoc.data()?['name'] ?? 'General';

      final courseData = {
        'id': courseId,
        'userId': widget.userId,
        'title': 'Course from ${widget.documentName}',
        'description':
            'Auto-generated course from document: ${widget.documentName}',
        'documentName': widget.documentName,
        'subjectName': subjectName,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'flashcardCount': _cards.length,
        'status': 'active',
        'estimatedHours': 0,
        'difficulty': 'beginner',
        'chapters': [],
        'learningObjectives': [],
        'prerequisites': [],
        'sourceFile': widget.documentId,
      };

      // Save course to Firestore
      await FirebaseFirestore.instance
          .collection('courses')
          .doc(courseId)
          .set(courseData);

      print('✅ Course created: $courseId');

      // Step 2: Save flashcards with courseId reference
      final batch = FirebaseFirestore.instance.batch();

      for (final cardData in _cards) {
        final docRef =
            FirebaseFirestore.instance.collection('flashcards').doc();
        batch.set(docRef, {
          'userId': widget.userId,
          'subjectId': widget.subjectId,
          'documentId': widget.documentId,
          'courseId': courseId, // ← Link to course
          'front': cardData['front'],
          'back': cardData['back'],
          'topic': cardData['topic'] ?? 'General',
          'difficulty': cardData['difficulty'] ?? 3,
          'nextReviewDate': DateTime.now()
              .add(const Duration(days: 1)), // First review in 1 day
          'reviewCount': 0,
          'easeFactor': 2.5,
          'lastRating': 'good',
          'createdAt': FieldValue.serverTimestamp(),
          'status': 'active',
        });
      }

      // Update document with card count
      await FirebaseFirestore.instance
          .collection('documents')
          .doc(widget.documentId)
          .update({
        'generatedCardCount': FieldValue.increment(_cards.length),
        'processingStatus': 'completed',
        'courseId': courseId, // Link document to course
      });

      await batch.commit();

      print('✅ ${_cards.length} flashcards saved with courseId: $courseId');

      if (!mounted) return;

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${_cards.length} flashcard(s) saved successfully!'),
          backgroundColor: AppTheme.successColor,
        ),
      );

      // Show marketplace publishing suggestion
      await _showMarketplaceSuggestion();

      print('🔄 Navigating to study session');

      // Step 3: Navigate to study session
      if (mounted) {
        _navigateToStudySession(courseId, subjectName);
      }
    } catch (e) {
      print('❌ Error generating flashcards: $e');
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving flashcards: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  /// Navigate to study session with the created course
  void _navigateToStudySession(String courseId, String subjectName) {
    // Use push instead of pushReplacement to allow users to return to preview
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => FlashcardSessionScreen(
          sessionId: courseId,
          subjectId: courseId, // Use courseId for loading flashcards
          subject: subjectName,
          topic: 'All Topics',
        ),
      ),
    );
  }

  /// Show dialog suggesting marketplace publishing
  Future<void> _showMarketplaceSuggestion() async {
    // Get subject name for display
    final subjectDoc = await FirebaseFirestore.instance
        .collection('subjects')
        .doc(widget.subjectId)
        .get();
    final subjectName = subjectDoc.data()?['name'] ?? 'General';

    if (!mounted) return;

    final shouldPublish = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.rocket_launch,
                color: AppTheme.primaryColor,
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Deck Created!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '🎉 ${_cards.length} flashcards saved successfully!',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryColor.withValues(alpha: 0.1),
                    AppTheme.accentColor.withValues(alpha: 0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.primaryColor.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.store,
                        color: AppTheme.primaryColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Publish to Marketplace',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Share your deck with other students\n'
                    '• Earn Learning Points (LP) from sales\n'
                    '• Help others learn this subject\n'
                    '• Build your creator profile',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Would you like to publish "${widget.documentName}" to the marketplace?',
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Maybe Later',
              style: TextStyle(
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.publish),
            label: const Text('Publish to Marketplace'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 12,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );

    if (shouldPublish == true && mounted) {
      // Convert card data to Flashcard objects for PublishScreen
      final flashcards = _cards
          .map((cardData) => Flashcard(
                id: '', // Will be set during publishing
                userId: widget.userId,
                subjectId: widget.subjectId,
                documentId: widget.documentId,
                deckId: '', // Will be set during publishing
                front: cardData['front'] ?? '',
                back: cardData['back'] ?? '',
                topic: cardData['topic'] ?? 'General',
                tags: [], // Will be set during publishing
                difficulty: cardData['difficulty'] ?? 3,
                createdAt: DateTime.now(),
                nextReviewDate: DateTime.now().add(const Duration(days: 1)),
                reviewCount: 0,
                easeFactor: 2.5,
                lastRating: CardRating.good,
                interval: 1,
                repetition: 0,
                totalReviews: 0,
                correctReviews: 0,
                consecutiveCorrect: 0,
              ))
          .toList();

      // Navigate to PublishScreen with pre-filled deck data
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PublishScreen(
            userId: widget.userId,
            initialDeckCards: flashcards,
            initialTitle: widget.documentName,
            initialSubject: subjectName,
            initialDescription:
                'Flashcard deck generated from "${widget.documentName}"',
          ),
        ),
      );
    }
  }
}

/// Dialog for editing a flashcard
class _EditCardDialog extends StatefulWidget {
  final Map<String, dynamic> card;
  final Function(Map<String, dynamic>) onSave;

  const _EditCardDialog({
    required this.card,
    required this.onSave,
  });

  @override
  State<_EditCardDialog> createState() => _EditCardDialogState();
}

class _EditCardDialogState extends State<_EditCardDialog> {
  late TextEditingController _frontController;
  late TextEditingController _backController;
  late TextEditingController _topicController;
  late int _difficulty;

  @override
  void initState() {
    super.initState();
    _frontController =
        TextEditingController(text: widget.card['front']?.toString() ?? '');
    _backController =
        TextEditingController(text: widget.card['back']?.toString() ?? '');
    _topicController =
        TextEditingController(text: widget.card['topic']?.toString() ?? '');
    _difficulty = widget.card['difficulty'] ?? 3;
  }

  @override
  void dispose() {
    _frontController.dispose();
    _backController.dispose();
    _topicController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Flashcard'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Front
            const Text(
              'Question:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppTheme.spacingS),
            TextField(
              controller: _frontController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Enter question',
              ),
              maxLines: 3,
            ),

            const SizedBox(height: AppTheme.spacingL),

            // Back
            const Text(
              'Answer:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppTheme.spacingS),
            TextField(
              controller: _backController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Enter answer',
              ),
              maxLines: 3,
            ),

            const SizedBox(height: AppTheme.spacingL),

            // Topic
            const Text(
              'Topic:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppTheme.spacingS),
            TextField(
              controller: _topicController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Enter topic',
              ),
            ),

            const SizedBox(height: AppTheme.spacingL),

            // Difficulty
            const Text(
              'Difficulty:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppTheme.spacingS),
            Slider(
              value: _difficulty.toDouble(),
              min: 1,
              max: 5,
              divisions: 4,
              label: _getDifficultyLabel(_difficulty),
              onChanged: (value) {
                setState(() => _difficulty = value.toInt());
              },
            ),
            Center(
              child: Text(
                _getDifficultyLabel(_difficulty),
                style: TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final updatedCard = Map<String, dynamic>.from(widget.card);
            updatedCard['front'] = _frontController.text;
            updatedCard['back'] = _backController.text;
            updatedCard['topic'] = _topicController.text;
            updatedCard['difficulty'] = _difficulty;

            widget.onSave(updatedCard);
            Navigator.pop(context);

            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Flashcard updated'),
                backgroundColor: AppTheme.successColor,
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
          ),
          child: const Text('Save'),
        ),
      ],
    );
  }

  String _getDifficultyLabel(int difficulty) {
    switch (difficulty) {
      case 1:
        return 'Very Easy';
      case 2:
        return 'Easy';
      case 3:
        return 'Medium';
      case 4:
        return 'Hard';
      case 5:
        return 'Very Hard';
      default:
        return 'Medium';
    }
  }
}
