import '../models/ai_model.dart';

/// Comprehensive catalog of available AI models
class AIModelsCatalog {
  // Private constructor to prevent instantiation
  AIModelsCatalog._();

  /// All available models
  static final List<AIModel> allModels = [
    // OpenAI Models
    gpt4Turbo,
    gpt4,
    gpt35Turbo,

    // Anthropic Models
    claude3Opus,
    claude3Sonnet,
    claude3Haiku,

    // Google Models
    geminiPro,
    geminiProVision,

    // Meta Models
    llama2_70b,
    llama2_13b,

    // Mistral Models
    mistralLarge,
    mistralMedium,
    mistralSmall,
  ];

  /// Get recommended models
  static List<AIModel> get recommendedModels =>
      allModels.where((m) => m.isRecommended).toList();

  /// Get models by provider
  static List<AIModel> getModelsByProvider(ModelProvider provider) =>
      allModels.where((m) => m.provider == provider).toList();

  /// Find model by ID
  static AIModel? findById(String id) {
    try {
      return allModels.firstWhere((m) => m.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Get default model (GPT-4 Turbo)
  static AIModel get defaultModel => gpt4Turbo;

  // ============================================================================
  // OpenAI Models
  // ============================================================================

  static const AIModel gpt4Turbo = AIModel(
    id: 'gpt-4-turbo-preview',
    name: 'GPT-4 Turbo',
    provider: ModelProvider.openai,
    contextWindow: 128000,
    inputCostPer1M: 10.0,
    outputCostPer1M: 30.0,
    description:
        'Most capable GPT-4 model with 128K context window. Best for complex reasoning, coding, and analysis.',
    capabilities: [
      'Advanced reasoning',
      'Code generation',
      'Long context',
      'JSON mode',
      'Function calling',
    ],
    isRecommended: true,
  );

  static const AIModel gpt4 = AIModel(
    id: 'gpt-4',
    name: 'GPT-4',
    provider: ModelProvider.openai,
    contextWindow: 8192,
    inputCostPer1M: 30.0,
    outputCostPer1M: 60.0,
    description:
        'Original GPT-4 model with 8K context. Most reliable for general tasks.',
    capabilities: [
      'Strong reasoning',
      'Creative writing',
      'Code generation',
      'Analysis',
    ],
    isRecommended: false,
  );

  static const AIModel gpt35Turbo = AIModel(
    id: 'gpt-3.5-turbo',
    name: 'GPT-3.5 Turbo',
    provider: ModelProvider.openai,
    contextWindow: 16385,
    inputCostPer1M: 0.5,
    outputCostPer1M: 1.5,
    description:
        'Fast and cost-effective model for simple tasks and quick responses.',
    capabilities: [
      'Fast responses',
      'Basic reasoning',
      'Code assistance',
      'Low cost',
    ],
    isRecommended: true,
  );

  // ============================================================================
  // Anthropic Models
  // ============================================================================

  static const AIModel claude3Opus = AIModel(
    id: 'claude-3-opus-20240229',
    name: 'Claude 3 Opus',
    provider: ModelProvider.anthropic,
    contextWindow: 200000,
    inputCostPer1M: 15.0,
    outputCostPer1M: 75.0,
    description:
        'Most powerful Claude model with exceptional reasoning and analysis capabilities.',
    capabilities: [
      'Superior reasoning',
      'Complex analysis',
      'Long documents',
      'Nuanced understanding',
    ],
    isRecommended: true,
  );

  static const AIModel claude3Sonnet = AIModel(
    id: 'claude-3-sonnet-20240229',
    name: 'Claude 3 Sonnet',
    provider: ModelProvider.anthropic,
    contextWindow: 200000,
    inputCostPer1M: 3.0,
    outputCostPer1M: 15.0,
    description:
        'Balanced Claude model offering great performance at lower cost.',
    capabilities: [
      'Strong reasoning',
      'Balanced performance',
      'Long context',
      'Cost effective',
    ],
    isRecommended: true,
  );

  static const AIModel claude3Haiku = AIModel(
    id: 'claude-3-haiku-20240307',
    name: 'Claude 3 Haiku',
    provider: ModelProvider.anthropic,
    contextWindow: 200000,
    inputCostPer1M: 0.25,
    outputCostPer1M: 1.25,
    description: 'Fast and cost-effective Claude model for quick interactions.',
    capabilities: [
      'Fast responses',
      'Low cost',
      'Long context',
      'Good for simple tasks',
    ],
    isRecommended: false,
  );

  // ============================================================================
  // Google Models
  // ============================================================================

  static const AIModel geminiPro = AIModel(
    id: 'gemini-pro',
    name: 'Gemini Pro',
    provider: ModelProvider.google,
    contextWindow: 32768,
    inputCostPer1M: 0.5,
    outputCostPer1M: 1.5,
    description: 'Google\'s most capable AI model for text-based tasks.',
    capabilities: [
      'Multimodal understanding',
      'Code generation',
      'Reasoning',
      'Low cost',
    ],
    isRecommended: false,
  );

  static const AIModel geminiProVision = AIModel(
    id: 'gemini-pro-vision',
    name: 'Gemini Pro Vision',
    provider: ModelProvider.google,
    contextWindow: 16384,
    inputCostPer1M: 0.5,
    outputCostPer1M: 1.5,
    description:
        'Gemini model with advanced vision capabilities for image understanding.',
    capabilities: [
      'Vision understanding',
      'Image analysis',
      'Multimodal',
      'Code from images',
    ],
    isRecommended: false,
  );

  // ============================================================================
  // Meta Models (Llama 2)
  // ============================================================================

  static const AIModel llama2_70b = AIModel(
    id: 'llama-2-70b-chat',
    name: 'Llama 2 70B',
    provider: ModelProvider.meta,
    contextWindow: 4096,
    inputCostPer1M: 0.65,
    outputCostPer1M: 0.8,
    description: 'Meta\'s largest open-source model with strong performance.',
    capabilities: [
      'Open source',
      'Strong reasoning',
      'Code generation',
      'Low cost',
    ],
    isRecommended: false,
  );

  static const AIModel llama2_13b = AIModel(
    id: 'llama-2-13b-chat',
    name: 'Llama 2 13B',
    provider: ModelProvider.meta,
    contextWindow: 4096,
    inputCostPer1M: 0.22,
    outputCostPer1M: 0.22,
    description: 'Smaller Llama model for faster, cost-effective responses.',
    capabilities: [
      'Open source',
      'Fast responses',
      'Very low cost',
      'Basic tasks',
    ],
    isRecommended: false,
  );

  // ============================================================================
  // Mistral Models
  // ============================================================================

  static const AIModel mistralLarge = AIModel(
    id: 'mistral-large-latest',
    name: 'Mistral Large',
    provider: ModelProvider.mistral,
    contextWindow: 32768,
    inputCostPer1M: 8.0,
    outputCostPer1M: 24.0,
    description:
        'Mistral\'s most powerful model with strong reasoning capabilities.',
    capabilities: [
      'Strong reasoning',
      'Multilingual',
      'Code generation',
      'Function calling',
    ],
    isRecommended: false,
  );

  static const AIModel mistralMedium = AIModel(
    id: 'mistral-medium-latest',
    name: 'Mistral Medium',
    provider: ModelProvider.mistral,
    contextWindow: 32768,
    inputCostPer1M: 2.7,
    outputCostPer1M: 8.1,
    description: 'Balanced Mistral model for most use cases.',
    capabilities: [
      'Good reasoning',
      'Multilingual',
      'Balanced cost',
      'Versatile',
    ],
    isRecommended: false,
  );

  static const AIModel mistralSmall = AIModel(
    id: 'mistral-small-latest',
    name: 'Mistral Small',
    provider: ModelProvider.mistral,
    contextWindow: 32768,
    inputCostPer1M: 1.0,
    outputCostPer1M: 3.0,
    description: 'Fast and cost-effective Mistral model.',
    capabilities: [
      'Fast responses',
      'Low cost',
      'Basic reasoning',
      'Multilingual',
    ],
    isRecommended: false,
  );
}
