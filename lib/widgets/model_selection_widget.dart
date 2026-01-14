import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/ai_model.dart';
import '../constants/ai_models_catalog.dart';
import '../providers/model_selection_provider.dart';

/// Widget for selecting AI models
class ModelSelectionWidget extends StatelessWidget {
  final String? conversationId;
  final bool showConversationOption;

  const ModelSelectionWidget({
    super.key,
    this.conversationId,
    this.showConversationOption = false,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<ModelSelectionProvider>(
      builder: (context, provider, child) {
        final currentModel = conversationId != null
            ? provider.getModelForConversation(conversationId!)
            : provider.selectedModel;

        return InkWell(
          onTap: () => _showModelSelector(context),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  currentModel.provider.emoji,
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        currentModel.name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        currentModel.provider.displayName,
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.color
                              ?.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.arrow_drop_down,
                  size: 20,
                  color: Theme.of(context).iconTheme.color?.withValues(alpha: 0.6),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showModelSelector(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ModelSelectorBottomSheet(
        conversationId: conversationId,
        showConversationOption: showConversationOption,
      ),
    );
  }
}

/// Bottom sheet for model selection
class ModelSelectorBottomSheet extends StatefulWidget {
  final String? conversationId;
  final bool showConversationOption;

  const ModelSelectorBottomSheet({
    super.key,
    this.conversationId,
    this.showConversationOption = false,
  });

  @override
  State<ModelSelectorBottomSheet> createState() =>
      _ModelSelectorBottomSheetState();
}

class _ModelSelectorBottomSheetState extends State<ModelSelectorBottomSheet> {
  String _selectedFilter = 'recommended';
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ModelSelectionProvider>();
    final currentModel = widget.conversationId != null
        ? provider.getModelForConversation(widget.conversationId!)
        : provider.selectedModel;

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(20),
            ),
          ),
          child: Column(
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              
              // Header
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    const Text(
                      'Select AI Model',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),

              // Search bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search models...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value.toLowerCase();
                    });
                  },
                ),
              ),

              // Filter chips
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('recommended', '⭐ Recommended'),
                      const SizedBox(width: 8),
                      _buildFilterChip('all', 'All Models'),
                      const SizedBox(width: 8),
                      _buildFilterChip('openai', '🤖 OpenAI'),
                      const SizedBox(width: 8),
                      _buildFilterChip('anthropic', '🧠 Anthropic'),
                      const SizedBox(width: 8),
                      _buildFilterChip('google', '🔍 Google'),
                    ],
                  ),
                ),
              ),

              // Models list
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: _buildModelsList(currentModel),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFilterChip(String filter, String label) {
    final isSelected = _selectedFilter == filter;
    
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = filter;
        });
      },
      backgroundColor: Colors.transparent,
      selectedColor: Theme.of(context).primaryColor.withValues(alpha: 0.2),
      checkmarkColor: Theme.of(context).primaryColor,
    );
  }

  List<Widget> _buildModelsList(AIModel currentModel) {
    List<AIModel> models;
    
    // Apply filters
    switch (_selectedFilter) {
      case 'recommended':
        models = AIModelsCatalog.recommendedModels;
        break;
      case 'openai':
        models = AIModelsCatalog.getModelsByProvider(ModelProvider.openai);
        break;
      case 'anthropic':
        models = AIModelsCatalog.getModelsByProvider(ModelProvider.anthropic);
        break;
      case 'google':
        models = AIModelsCatalog.getModelsByProvider(ModelProvider.google);
        break;
      default:
        models = AIModelsCatalog.allModels;
    }

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      models = models.where((model) {
        return model.name.toLowerCase().contains(_searchQuery) ||
            model.description.toLowerCase().contains(_searchQuery) ||
            model.provider.displayName.toLowerCase().contains(_searchQuery);
      }).toList();
    }

    if (models.isEmpty) {
      return [
        Center(
          child: Padding(
            padding: const EdgeInsets.all(40),
            child: Text(
              'No models found',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 16,
              ),
            ),
          ),
        ),
      ];
    }

    return models.map((model) {
      return ModelCard(
        model: model,
        isSelected: model.id == currentModel.id,
        onSelect: () => _selectModel(context, model),
      );
    }).toList();
  }

  void _selectModel(BuildContext context, AIModel model) {
    final provider = context.read<ModelSelectionProvider>();
    
    if (widget.conversationId != null && widget.showConversationOption) {
      // Show option to set for conversation or globally
      _showScopeSelector(context, model);
    } else if (widget.conversationId != null) {
      provider.setModelForConversation(widget.conversationId!, model);
      Navigator.pop(context);
    } else {
      provider.selectModel(model);
      Navigator.pop(context);
    }
  }

  void _showScopeSelector(BuildContext context, AIModel model) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Set Model For'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.chat),
              title: const Text('This Conversation'),
              subtitle: const Text('Only affects current chat'),
              onTap: () {
                context.read<ModelSelectionProvider>()
                    .setModelForConversation(widget.conversationId!, model);
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Close bottom sheet
              },
            ),
            ListTile(
              leading: const Icon(Icons.public),
              title: const Text('All Conversations'),
              subtitle: const Text('Set as default model'),
              onTap: () {
                context.read<ModelSelectionProvider>().selectModel(model);
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Close bottom sheet
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Card displaying model information
class ModelCard extends StatelessWidget {
  final AIModel model;
  final bool isSelected;
  final VoidCallback onSelect;

  const ModelCard({
    super.key,
    required this.model,
    required this.isSelected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isSelected
            ? BorderSide(
                color: Theme.of(context).primaryColor,
                width: 2,
              )
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Text(
                    model.provider.emoji,
                    style: const TextStyle(fontSize: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                model.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (model.isRecommended) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.amber.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  '⭐ Recommended',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.amber,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          model.provider.displayName,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    Icon(
                      Icons.check_circle,
                      color: Theme.of(context).primaryColor,
                    ),
                ],
              ),

              const SizedBox(height: 12),

              // Description
              Text(
                model.description,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey[700],
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 12),

              // Capabilities
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: model.capabilities.take(4).map((capability) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      capability,
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).primaryColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }).toList(),
              ),

              const SizedBox(height: 12),

              // Specs
              Row(
                children: [
                  _buildSpec(
                    context,
                    Icons.memory,
                    '${(model.contextWindow / 1000).toStringAsFixed(0)}K tokens',
                  ),
                  const SizedBox(width: 16),
                  _buildSpec(
                    context,
                    Icons.attach_money,
                    '\$${model.inputCostPer1M.toStringAsFixed(2)}/1M',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSpec(BuildContext context, IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 16,
          color: Colors.grey[600],
        ),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
}
