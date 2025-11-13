/// Model representing an AI language model with its specifications and pricing
class AIModel {
  final String id;
  final String name;
  final ModelProvider provider;
  final int contextWindow; // Maximum tokens
  final double inputCostPer1M; // Cost per 1M input tokens (USD)
  final double outputCostPer1M; // Cost per 1M output tokens (USD)
  final String description;
  final List<String> capabilities;
  final bool isRecommended;
  final String? iconAsset;

  const AIModel({
    required this.id,
    required this.name,
    required this.provider,
    required this.contextWindow,
    required this.inputCostPer1M,
    required this.outputCostPer1M,
    required this.description,
    this.capabilities = const [],
    this.isRecommended = false,
    this.iconAsset,
  });

  /// Calculate cost for given token counts
  double calculateCost({required int inputTokens, required int outputTokens}) {
    final inputCost = (inputTokens / 1000000) * inputCostPer1M;
    final outputCost = (outputTokens / 1000000) * outputCostPer1M;
    return inputCost + outputCost;
  }

  /// Format cost for display
  String formatCost({required int inputTokens, required int outputTokens}) {
    final cost = calculateCost(inputTokens: inputTokens, outputTokens: outputTokens);
    if (cost < 0.01) {
      return '<\$0.01';
    }
    return '\$${cost.toStringAsFixed(2)}';
  }

  /// Get display name with provider
  String get displayName => '$name (${provider.displayName})';

  /// Check if token count is within context window
  bool isWithinContextWindow(int tokenCount) {
    return tokenCount <= contextWindow;
  }

  /// Get context window usage percentage
  double getContextUsagePercentage(int tokenCount) {
    return (tokenCount / contextWindow) * 100;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'provider': provider.name,
    'contextWindow': contextWindow,
    'inputCostPer1M': inputCostPer1M,
    'outputCostPer1M': outputCostPer1M,
    'description': description,
    'capabilities': capabilities,
    'isRecommended': isRecommended,
    'iconAsset': iconAsset,
  };

  factory AIModel.fromJson(Map<String, dynamic> json) => AIModel(
    id: json['id'] as String,
    name: json['name'] as String,
    provider: ModelProvider.values.firstWhere(
      (p) => p.name == json['provider'],
      orElse: () => ModelProvider.openai,
    ),
    contextWindow: json['contextWindow'] as int,
    inputCostPer1M: (json['inputCostPer1M'] as num).toDouble(),
    outputCostPer1M: (json['outputCostPer1M'] as num).toDouble(),
    description: json['description'] as String,
    capabilities: (json['capabilities'] as List<dynamic>?)?.cast<String>() ?? [],
    isRecommended: json['isRecommended'] as bool? ?? false,
    iconAsset: json['iconAsset'] as String?,
  );

  AIModel copyWith({
    String? id,
    String? name,
    ModelProvider? provider,
    int? contextWindow,
    double? inputCostPer1M,
    double? outputCostPer1M,
    String? description,
    List<String>? capabilities,
    bool? isRecommended,
    String? iconAsset,
  }) {
    return AIModel(
      id: id ?? this.id,
      name: name ?? this.name,
      provider: provider ?? this.provider,
      contextWindow: contextWindow ?? this.contextWindow,
      inputCostPer1M: inputCostPer1M ?? this.inputCostPer1M,
      outputCostPer1M: outputCostPer1M ?? this.outputCostPer1M,
      description: description ?? this.description,
      capabilities: capabilities ?? this.capabilities,
      isRecommended: isRecommended ?? this.isRecommended,
      iconAsset: iconAsset ?? this.iconAsset,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AIModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'AIModel($displayName, $contextWindow tokens)';
}

/// AI model providers
enum ModelProvider {
  openai('OpenAI', '🤖'),
  anthropic('Anthropic', '🧠'),
  google('Google', '🔍'),
  meta('Meta', '📘'),
  mistral('Mistral', '🌪️'),
  cohere('Cohere', '💬'),
  other('Other', '⚡');

  final String displayName;
  final String emoji;

  const ModelProvider(this.displayName, this.emoji);

  String get icon => emoji;
}
