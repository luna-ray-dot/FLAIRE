import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../config/responsive_typography.dart';
import '../../config/environment_config.dart';
import '../../services/chatgpt_service_v2.dart';

/// Dashboard widget showing AI-generated daily study plan
///
/// Features:
/// - Personalized study recommendations based on subjects and weak areas
/// - Daily plan with topics, estimated time, and priority levels
/// - Refresh button to regenerate plan
/// - 24-hour caching to minimize API calls
/// - Integration with ChatGPT for intelligent suggestions
class AIStudyPlanCard extends StatefulWidget {
  const AIStudyPlanCard({super.key});

  @override
  State<AIStudyPlanCard> createState() => _AIStudyPlanCardState();
}

class _AIStudyPlanCardState extends State<AIStudyPlanCard> {
  ChatGPTServiceV2? _chatGPTService;
  bool _isLoading = false;
  String? _error;
  List<StudyPlanItem> _planItems = [];
  DateTime? _lastGenerated;

  @override
  void initState() {
    super.initState();
    _initService();
    _loadStudyPlan();
  }

  Future<void> _initService() async {
    final apiKey = EnvironmentConfig.openAIApiKey;
    _chatGPTService = ChatGPTServiceV2(apiKey: apiKey);
  }

  Future<void> _loadStudyPlan() async {
    final userId = context.read<AuthProvider>().user?.id;
    if (userId == null) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Check if we have a cached plan from today
      final cachedPlan = await _getCachedPlan(userId);
      if (cachedPlan != null && _isCacheValid(cachedPlan['timestamp'])) {
        setState(() {
          _planItems = (cachedPlan['items'] as List)
              .map((item) => StudyPlanItem.fromMap(item))
              .toList();
          _lastGenerated = (cachedPlan['timestamp'] as Timestamp).toDate();
          _isLoading = false;
        });
        return;
      }

      // Generate new plan
      await _generateNewPlan(userId);
    } catch (e) {
      setState(() {
        _error = 'Failed to load study plan';
        _isLoading = false;
      });
    }
  }

  Future<Map<String, dynamic>?> _getCachedPlan(String userId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('ai_study_plans')
          .doc('current')
          .get();

      return doc.exists ? doc.data() : null;
    } catch (e) {
      return null;
    }
  }

  bool _isCacheValid(Timestamp? timestamp) {
    if (timestamp == null) return false;
    final generated = timestamp.toDate();
    final now = DateTime.now();
    final difference = now.difference(generated);
    return difference.inHours < 24;
  }

  Future<void> _generateNewPlan(String userId) async {
    try {
      // Get user data for context
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      final userData = userDoc.data();
      final subjects = userData?['subjects'] as List<dynamic>? ?? [];
      final learningStyle = userData?['learningStyle'] ?? 'Visual';
      final level = userData?['level'] ?? 1;

      // Create prompt for ChatGPT
      final prompt = '''
Generate a personalized daily study plan for a student with the following profile:
- Subjects: ${subjects.join(', ')}
- Learning Style: $learningStyle
- Level: $level

Create 4-6 specific study tasks for today, each with:
1. Topic/Task name (concise)
2. Subject area
3. Estimated time in minutes
4. Priority (High/Medium/Low)
5. Brief description (1 sentence)

Format as JSON array with structure:
[
  {
    "topic": "string",
    "subject": "string",
    "estimatedMinutes": number,
    "priority": "High|Medium|Low",
    "description": "string"
  }
]

Focus on variety, balance difficulty, and align with their learning style.
Return ONLY the JSON array, no additional text.
''';

      // Call ChatGPT
      if (_chatGPTService == null) {
        throw Exception('ChatGPT service not initialized');
      }

      final result = await _chatGPTService!.makeGenericChatRequest({
        'model': 'gpt-4-turbo',
        'messages': [
          {
            'role': 'system',
            'content': 'You are a helpful study planning assistant.'
          },
          {'role': 'user', 'content': prompt},
        ],
        'temperature': 0.7,
        'max_tokens': 1500,
      });

      if (!result.isSuccess || result.data == null) {
        throw Exception(result.error?.toString() ?? 'Failed to generate plan');
      }

      final response =
          result.data!['choices'][0]['message']['content'] as String;

      // Parse response
      final planItems = _parsePlanResponse(response);

      // Save to cache
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('ai_study_plans')
          .doc('current')
          .set({
        'items': planItems.map((item) => item.toMap()).toList(),
        'timestamp': FieldValue.serverTimestamp(),
        'generatedBy': 'chatgpt',
      });

      setState(() {
        _planItems = planItems;
        _lastGenerated = DateTime.now();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to generate study plan';
        _isLoading = false;
      });
    }
  }

  List<StudyPlanItem> _parsePlanResponse(String response) {
    try {
      // Extract JSON from response (in case there's extra text)
      final jsonStart = response.indexOf('[');
      final jsonEnd = response.lastIndexOf(']') + 1;

      if (jsonStart == -1 || jsonEnd == 0) {
        throw Exception('Invalid response format');
      }

      final jsonString = response.substring(jsonStart, jsonEnd);
      final List<dynamic> jsonList =
          List<dynamic>.from(jsonString.split('},{').map((item) {
        if (!item.startsWith('{')) item = '{$item';
        if (!item.endsWith('}')) item = '$item}';
        return item;
      }));

      return jsonList
          .map((item) => StudyPlanItem.fromJson(item.toString()))
          .toList();
    } catch (e) {
      // Fallback to default plan
      return _getDefaultPlan();
    }
  }

  List<StudyPlanItem> _getDefaultPlan() {
    return [
      StudyPlanItem(
        topic: 'Review flashcards',
        subject: 'General',
        estimatedMinutes: 15,
        priority: 'High',
        description: 'Review yesterday\'s flashcards',
      ),
      StudyPlanItem(
        topic: 'Practice quiz',
        subject: 'General',
        estimatedMinutes: 20,
        priority: 'Medium',
        description: 'Complete a practice quiz',
      ),
      StudyPlanItem(
        topic: 'Join a battle',
        subject: 'General',
        estimatedMinutes: 15,
        priority: 'Medium',
        description: 'Participate in a knowledge battle',
      ),
    ];
  }

  Future<void> _refreshPlan() async {
    final userId = context.read<AuthProvider>().user?.id;
    if (userId == null) return;

    await _generateNewPlan(userId);
  }

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return Colors.red.shade400;
      case 'medium':
        return Colors.orange.shade400;
      case 'low':
        return Colors.green.shade400;
      default:
        return Colors.grey.shade400;
    }
  }

  IconData _getPriorityIcon(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return Icons.priority_high;
      case 'medium':
        return Icons.horizontal_rule;
      case 'low':
        return Icons.arrow_downward;
      default:
        return Icons.remove;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppTheme.spacingM),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.primaryColor.withValues(alpha: 0.1),
            AppTheme.secondaryColor.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusXXL),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusXXL),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.all(AppTheme.spacingL),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.87),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            gradient: AppTheme.headerGradient,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.auto_awesome,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingM),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Today\'s Study Plan',
                              style:
                                  ResponsiveTypography.title2(context).copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (_lastGenerated != null)
                              Text(
                                'Updated ${_formatTime(_lastGenerated!)}',
                                style: ResponsiveTypography.caption1(context)
                                    .copyWith(
                                  color: Colors.grey.shade600,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.refresh,
                        color: AppTheme.primaryColor,
                      ),
                      onPressed: _isLoading ? null : _refreshPlan,
                      tooltip: 'Regenerate plan',
                    ),
                  ],
                ),

                const SizedBox(height: AppTheme.spacingL),

                // Content
                if (_isLoading)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppTheme.spacingXL),
                      child: Column(
                        children: [
                          CircularProgressIndicator(
                            color: AppTheme.primaryColor,
                          ),
                          const SizedBox(height: AppTheme.spacingM),
                          Text(
                            'Generating your personalized plan...',
                            style: ResponsiveTypography.body2(context).copyWith(
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (_error != null)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppTheme.spacingL),
                      child: Column(
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 48,
                            color: Colors.red.shade300,
                          ),
                          const SizedBox(height: AppTheme.spacingM),
                          Text(
                            _error!,
                            style: ResponsiveTypography.body2(context).copyWith(
                              color: Colors.red.shade600,
                            ),
                          ),
                          const SizedBox(height: AppTheme.spacingM),
                          ElevatedButton(
                            onPressed: _refreshPlan,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusXL,
                                ),
                              ),
                            ),
                            child: const Text('Try Again'),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (_planItems.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppTheme.spacingL),
                      child: Column(
                        children: [
                          Icon(
                            Icons.lightbulb_outline,
                            size: 48,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: AppTheme.spacingM),
                          Text(
                            'No study plan yet',
                            style: ResponsiveTypography.body2(context).copyWith(
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: AppTheme.spacingM),
                          ElevatedButton(
                            onPressed: _refreshPlan,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusXL,
                                ),
                              ),
                            ),
                            child: const Text('Generate Plan'),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _planItems.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: AppTheme.spacingM),
                    itemBuilder: (context, index) {
                      final item = _planItems[index];
                      return _buildPlanItem(item);
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPlanItem(StudyPlanItem item) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _getPriorityColor(item.priority).withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Priority indicator
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: _getPriorityColor(item.priority).withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              _getPriorityIcon(item.priority),
              size: 16,
              color: _getPriorityColor(item.priority),
            ),
          ),

          const SizedBox(width: AppTheme.spacingM),

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        item.topic,
                        style: ResponsiveTypography.body1(context).copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.access_time,
                            size: 12,
                            color: AppTheme.primaryColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${item.estimatedMinutes}m',
                            style:
                                ResponsiveTypography.caption1(context).copyWith(
                              color: AppTheme.primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item.subject,
                  style: ResponsiveTypography.caption1(context).copyWith(
                    color: AppTheme.secondaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.description,
                  style: ResponsiveTypography.body2(context).copyWith(
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) {
      return 'just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return 'today';
    }
  }
}

/// Model for a single study plan item
class StudyPlanItem {
  final String topic;
  final String subject;
  final int estimatedMinutes;
  final String priority;
  final String description;

  StudyPlanItem({
    required this.topic,
    required this.subject,
    required this.estimatedMinutes,
    required this.priority,
    required this.description,
  });

  factory StudyPlanItem.fromMap(Map<String, dynamic> map) {
    return StudyPlanItem(
      topic: map['topic'] ?? '',
      subject: map['subject'] ?? '',
      estimatedMinutes: map['estimatedMinutes'] ?? 0,
      priority: map['priority'] ?? 'Medium',
      description: map['description'] ?? '',
    );
  }

  factory StudyPlanItem.fromJson(String jsonString) {
    // Simple JSON parsing (simplified for demo)
    // Extract fields using regex patterns
    final topicMatch =
        RegExp(r'"topic"\s*:\s*"([^"]*)"').firstMatch(jsonString);
    final subjectMatch =
        RegExp(r'"subject"\s*:\s*"([^"]*)"').firstMatch(jsonString);
    final minutesMatch =
        RegExp(r'"estimatedMinutes"\s*:\s*(\d+)').firstMatch(jsonString);
    final priorityMatch =
        RegExp(r'"priority"\s*:\s*"([^"]*)"').firstMatch(jsonString);
    final descMatch =
        RegExp(r'"description"\s*:\s*"([^"]*)"').firstMatch(jsonString);

    return StudyPlanItem(
      topic: topicMatch?.group(1) ?? 'Study task',
      subject: subjectMatch?.group(1) ?? 'General',
      estimatedMinutes: int.tryParse(minutesMatch?.group(1) ?? '15') ?? 15,
      priority: priorityMatch?.group(1) ?? 'Medium',
      description: descMatch?.group(1) ?? 'Complete this task',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'topic': topic,
      'subject': subject,
      'estimatedMinutes': estimatedMinutes,
      'priority': priority,
      'description': description,
    };
  }
}
