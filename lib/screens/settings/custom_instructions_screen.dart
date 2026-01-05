import 'package:flutter/material.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:provider/provider.dart';
import '../../providers/ai_tutor_provider.dart';

/// Custom Instructions Settings Screen
///
/// Allows users to configure AI behavior with:
/// - Custom instructions (how AI should respond)
/// - About me (user context)
/// - Preferred style (tone/format preferences)
///
/// Backend: AITutorProvider.getCustomInstructions() / saveCustomInstructions()
class CustomInstructionsScreen extends StatefulWidget {
  const CustomInstructionsScreen({Key? key}) : super(key: key);

  @override
  State<CustomInstructionsScreen> createState() =>
      _CustomInstructionsScreenState();
}

class _CustomInstructionsScreenState extends State<CustomInstructionsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _customInstructionsController = TextEditingController();
  final _aboutMeController = TextEditingController();
  final _preferredStyleController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadCustomInstructions();
  }

  @override
  void dispose() {
    _customInstructionsController.dispose();
    _aboutMeController.dispose();
    _preferredStyleController.dispose();
    super.dispose();
  }

  Future<void> _loadCustomInstructions() async {
    setState(() => _isLoading = true);

    try {
      final provider = Provider.of<AITutorProvider>(context, listen: false);
      final instructions = await provider.getCustomInstructions();

      if (mounted) {
        setState(() {
          _customInstructionsController.text =
              instructions['customInstructions'] ?? '';
          _aboutMeController.text = instructions['aboutMe'] ?? '';
          _preferredStyleController.text = instructions['preferredStyle'] ?? '';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load custom instructions: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveCustomInstructions() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final provider = Provider.of<AITutorProvider>(context, listen: false);
      await provider.saveCustomInstructions(
        customInstructions: _customInstructionsController.text.trim(),
        aboutMe: _aboutMeController.text.trim(),
        preferredStyle: _preferredStyleController.text.trim(),
      );

      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Custom instructions saved successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _resetToDefaults() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset to Defaults?'),
        content: const Text(
          'This will clear all custom instructions and reset to default AI behavior.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _customInstructionsController.clear();
                _aboutMeController.clear();
                _preferredStyleController.clear();
              });
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: const Text('Custom Instructions'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _resetToDefaults,
            tooltip: 'Reset to defaults',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header with info
                    Card(
                      color: Colors.blue.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            Icon(Icons.lightbulb_outline,
                                color: Colors.blue.shade700),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Customize how the AI tutor responds to you. These instructions will be included in every conversation.',
                                style: TextStyle(color: Colors.blue.shade900),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Custom Instructions Field
                    Text(
                      'What would you like the AI to know about you?',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Provide context about yourself, your learning goals, background, or preferences.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey.shade600,
                          ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _aboutMeController,
                      maxLines: 5,
                      decoration: InputDecoration(
                        hintText:
                            'Example: I\'m a computer science student learning algorithms. I prefer detailed explanations with examples.',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade800.withValues(alpha: 0.3),
                      ),
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 24),

                    // About Me Field
                    Text(
                      'How would you like the AI to respond?',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Specify tone, format, length, or any specific instructions for responses.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey.shade600,
                          ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _customInstructionsController,
                      maxLines: 5,
                      decoration: InputDecoration(
                        hintText:
                            'Example: Use simple language, provide code examples, and always include step-by-step explanations.',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade800.withValues(alpha: 0.3),
                      ),
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 24),

                    // Preferred Style Field
                    Text(
                      'Preferred Response Style',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Choose the style of responses (e.g., concise, detailed, conversational).',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey.shade600,
                          ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _preferredStyleController,
                      decoration: InputDecoration(
                        hintText: 'Example: Detailed with real-world examples',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade800.withValues(alpha: 0.3),
                      ),
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 32),

                    // Examples Section
                    ExpansionTile(
                      title: const Text('View Examples'),
                      leading: const Icon(Icons.help_outline),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildExample(
                                'For Students',
                                'About: I\'m learning Python for data science.\n'
                                    'Response: Explain concepts with code examples and visualizations.\n'
                                    'Style: Detailed with step-by-step guidance',
                              ),
                              const SizedBox(height: 12),
                              _buildExample(
                                'For Professionals',
                                'About: I\'m a senior developer working on microservices.\n'
                                    'Response: Focus on best practices, design patterns, and performance.\n'
                                    'Style: Concise with technical depth',
                              ),
                              const SizedBox(height: 12),
                              _buildExample(
                                'For Beginners',
                                'About: I\'m new to programming.\n'
                                    'Response: Use simple language, avoid jargon, explain everything.\n'
                                    'Style: Very detailed with analogies',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveCustomInstructions,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              )
                            : const Text(
                                'Save Custom Instructions',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildExample(String title, String content) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
