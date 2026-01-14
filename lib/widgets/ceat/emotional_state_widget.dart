import 'package:flutter/material.dart';
import '../../models/ceat/emotional_state.dart';

/// Widget to display current emotional state with visual indicators
class EmotionalStateWidget extends StatelessWidget {
  final EmotionalState emotionalState;

  const EmotionalStateWidget({
    super.key,
    required this.emotionalState,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      color: _getEmotionColor(emotionalState.emotion).withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  _getEmotionEmoji(emotionalState.emotion),
                  style: const TextStyle(fontSize: 32),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Emotional State',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        _getEmotionLabel(emotionalState.emotion),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: _getEmotionColor(emotionalState.emotion),
                        ),
                      ),
                    ],
                  ),
                ),
                _buildConfidenceBadge(),
              ],
            ),
            const SizedBox(height: 12),

            // Cognitive Load Indicator
            Row(
              children: [
                const Icon(Icons.psychology, size: 20, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  'Cognitive Load: ${emotionalState.cognitiveLoad.name}',
                  style: TextStyle(
                    color: _getCognitiveLoadColor(emotionalState.cognitiveLoad),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Recommended Action
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    _getActionIcon(emotionalState.recommendedAction),
                    color: Colors.blue,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _getActionLabel(emotionalState.recommendedAction),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConfidenceBadge() {
    final confidence = (emotionalState.confidence * 100).toInt();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            confidence > 70 ? Icons.check_circle : Icons.info,
            size: 16,
            color: confidence > 70 ? Colors.green : Colors.orange,
          ),
          const SizedBox(width: 4),
          Text(
            '$confidence%',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
        ],
      ),
    );
  }

  String _getEmotionEmoji(EmotionType emotion) {
    switch (emotion) {
      case EmotionType.confident:
        return '😎';
      case EmotionType.frustrated:
        return '😤';
      case EmotionType.tired:
        return '😴';
      case EmotionType.confused:
        return '🤔';
      case EmotionType.engaged:
        return '🤓';
      case EmotionType.bored:
        return '😑';
      case EmotionType.overwhelmed:
        return '😰';
      case EmotionType.anxious:
        return '😟';
      case EmotionType.excited:
        return '🤩';
    }
  }

  String _getEmotionLabel(EmotionType emotion) {
    return emotion.name.substring(0, 1).toUpperCase() +
        emotion.name.substring(1);
  }

  Color _getEmotionColor(EmotionType emotion) {
    switch (emotion) {
      case EmotionType.confident:
        return Colors.green;
      case EmotionType.frustrated:
        return Colors.red;
      case EmotionType.tired:
        return Colors.grey;
      case EmotionType.confused:
        return Colors.orange;
      case EmotionType.engaged:
        return Colors.blue;
      case EmotionType.bored:
        return Colors.grey;
      case EmotionType.overwhelmed:
        return Colors.deepOrange;
      case EmotionType.anxious:
        return Colors.amber;
      case EmotionType.excited:
        return Colors.purple;
    }
  }

  Color _getCognitiveLoadColor(CognitiveLoad load) {
    switch (load) {
      case CognitiveLoad.low:
        return Colors.green;
      case CognitiveLoad.medium:
        return Colors.orange;
      case CognitiveLoad.high:
        return Colors.red;
    }
  }

  IconData _getActionIcon(RecommendedAction action) {
    switch (action) {
      case RecommendedAction.continue_:
        return Icons.play_arrow;
      case RecommendedAction.simplify:
        return Icons.arrow_downward;
      case RecommendedAction.encourage:
        return Icons.thumb_up;
      case RecommendedAction.takeBreak:
        return Icons.pause_circle;
      case RecommendedAction.increaseChallenge:
        return Icons.arrow_upward;
      case RecommendedAction.provideHint:
        return Icons.lightbulb;
      case RecommendedAction.reviewFundamentals:
        return Icons.replay;
      case RecommendedAction.celebrateProgress:
        return Icons.celebration;
    }
  }

  String _getActionLabel(RecommendedAction action) {
    switch (action) {
      case RecommendedAction.continue_:
        return 'Continue at current pace';
      case RecommendedAction.simplify:
        return 'Simplify content';
      case RecommendedAction.encourage:
        return 'Needs encouragement';
      case RecommendedAction.takeBreak:
        return 'Take a short break';
      case RecommendedAction.increaseChallenge:
        return 'Ready for more challenge';
      case RecommendedAction.provideHint:
        return 'Provide hints';
      case RecommendedAction.reviewFundamentals:
        return 'Review fundamentals';
      case RecommendedAction.celebrateProgress:
        return 'Celebrate your progress!';
    }
  }
}
