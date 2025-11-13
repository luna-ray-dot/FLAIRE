import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ai_model.dart';
import '../constants/ai_models_catalog.dart';

/// Provider for managing AI model selection and preferences
class ModelSelectionProvider with ChangeNotifier {
  static const String _selectedModelKey = 'selected_ai_model';
  static const String _conversationModelsKey = 'conversation_models';
  
  AIModel _selectedModel = AIModelsCatalog.defaultModel;
  final Map<String, AIModel> _conversationModels = {};
  bool _isInitialized = false;

  AIModel get selectedModel => _selectedModel;
  bool get isInitialized => _isInitialized;

  /// Get model for specific conversation
  AIModel getModelForConversation(String conversationId) {
    return _conversationModels[conversationId] ?? _selectedModel;
  }

  /// Initialize from shared preferences
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load selected model
      final modelId = prefs.getString(_selectedModelKey);
      if (modelId != null) {
        final model = AIModelsCatalog.findById(modelId);
        if (model != null) {
          _selectedModel = model;
        }
      }
      
      // Load conversation-specific models
      final conversationModelsJson = prefs.getString(_conversationModelsKey);
      if (conversationModelsJson != null) {
        try {
          final Map<String, dynamic> data = 
              Map<String, dynamic>.from(
                  // ignore: invalid_use_of_visible_for_testing_member
                  const JsonDecoder().convert(conversationModelsJson));
          
          data.forEach((conversationId, modelId) {
            if (modelId is String) {
              final model = AIModelsCatalog.findById(modelId);
              if (model != null) {
                _conversationModels[conversationId] = model;
              }
            }
          });
        } catch (e) {
          debugPrint('Error loading conversation models: $e');
        }
      }
      
      _isInitialized = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Error initializing ModelSelectionProvider: $e');
      _isInitialized = true;
    }
  }

  /// Select a global AI model
  Future<void> selectModel(AIModel model) async {
    if (_selectedModel == model) return;
    
    _selectedModel = model;
    notifyListeners();
    
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_selectedModelKey, model.id);
    } catch (e) {
      debugPrint('Error saving selected model: $e');
    }
  }

  /// Set model for specific conversation
  Future<void> setModelForConversation(
    String conversationId,
    AIModel model,
  ) async {
    _conversationModels[conversationId] = model;
    notifyListeners();
    
    await _saveConversationModels();
  }

  /// Remove conversation-specific model (fall back to global)
  Future<void> removeConversationModel(String conversationId) async {
    if (_conversationModels.remove(conversationId) != null) {
      notifyListeners();
      await _saveConversationModels();
    }
  }

  /// Clear all conversation-specific models
  Future<void> clearConversationModels() async {
    if (_conversationModels.isEmpty) return;
    
    _conversationModels.clear();
    notifyListeners();
    
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_conversationModelsKey);
    } catch (e) {
      debugPrint('Error clearing conversation models: $e');
    }
  }

  /// Get all conversations using a specific model
  List<String> getConversationsUsingModel(AIModel model) {
    return _conversationModels.entries
        .where((entry) => entry.value.id == model.id)
        .map((entry) => entry.key)
        .toList();
  }

  /// Check if conversation has custom model
  bool hasCustomModel(String conversationId) {
    return _conversationModels.containsKey(conversationId);
  }

  /// Get model statistics
  Map<String, int> getModelUsageStats() {
    final stats = <String, int>{};
    
    // Count global usage
    stats[_selectedModel.id] = (stats[_selectedModel.id] ?? 0) + 1;
    
    // Count conversation-specific usage
    for (final model in _conversationModels.values) {
      stats[model.id] = (stats[model.id] ?? 0) + 1;
    }
    
    return stats;
  }

  /// Save conversation models to preferences
  Future<void> _saveConversationModels() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final data = <String, String>{};
      _conversationModels.forEach((conversationId, model) {
        data[conversationId] = model.id;
      });
      
      final jsonString = const JsonEncoder().convert(data);
      await prefs.setString(_conversationModelsKey, jsonString);
    } catch (e) {
      debugPrint('Error saving conversation models: $e');
    }
  }

  /// Reset to default model
  Future<void> resetToDefault() async {
    await selectModel(AIModelsCatalog.defaultModel);
  }
}

// JSON encoder/decoder for non-web platforms
class JsonEncoder {
  const JsonEncoder();
  
  String convert(Map<String, String> data) {
    final entries = data.entries
        .map((e) => '"${e.key}":"${e.value}"')
        .join(',');
    return '{$entries}';
  }
}

class JsonDecoder {
  const JsonDecoder();
  
  Map<String, dynamic> convert(String jsonString) {
    // Simple JSON parser for string-to-string maps
    final data = <String, dynamic>{};
    
    // Remove outer braces
    final content = jsonString.substring(1, jsonString.length - 1);
    if (content.isEmpty) return data;
    
    // Split by commas (simple approach, doesn't handle nested objects)
    final pairs = content.split('","');
    
    for (final pair in pairs) {
      final clean = pair.replaceAll('"', '');
      final parts = clean.split(':');
      if (parts.length == 2) {
        data[parts[0]] = parts[1];
      }
    }
    
    return data;
  }
}
