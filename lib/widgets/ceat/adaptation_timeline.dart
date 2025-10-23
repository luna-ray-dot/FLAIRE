import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Timeline showing CEAT adaptation history
class AdaptationTimeline extends StatefulWidget {
  final String userId;

  const AdaptationTimeline({
    super.key,
    required this.userId,
  });

  @override
  State<AdaptationTimeline> createState() => _AdaptationTimelineState();
}

class _AdaptationTimelineState extends State<AdaptationTimeline> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _adaptations = [];

  @override
  void initState() {
    super.initState();
    _loadAdaptationHistory();
  }

  Future<void> _loadAdaptationHistory() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('ceat_adaptations')
          .where('userId', isEqualTo: widget.userId)
          .orderBy('timestamp', descending: true)
          .limit(20)
          .get();

      setState(() {
        _adaptations = snapshot.docs.map((doc) => doc.data()).toList();
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading adaptation history: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40.0),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_adaptations.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.timeline, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'No adaptations yet',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
              SizedBox(height: 8),
              Text(
                'Start learning to see your adaptive history',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _adaptations.length,
      itemBuilder: (context, index) {
        final adaptation = _adaptations[index];
        final isLast = index == _adaptations.length - 1;
        return _buildTimelineItem(adaptation, isLast);
      },
    );
  }

  Widget _buildTimelineItem(Map<String, dynamic> adaptation, bool isLast) {
    final timestamp = (adaptation['timestamp'] as Timestamp).toDate();
    final timeAgo = _formatTimeAgo(timestamp);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline indicator
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: _getAdaptationColor(adaptation),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: Colors.grey.shade300,
                  ),
                ),
            ],
          ),

          const SizedBox(width: 16),

          // Content
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _getAdaptationType(adaptation),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: _getAdaptationColor(adaptation),
                            ),
                          ),
                          Text(
                            timeAgo,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Pedagogy Style
                      if (adaptation['pedagogyStyle'] != null) ...[
                        _buildInfoChip(
                          icon: Icons.school,
                          label: 'Complexity',
                          value: adaptation['pedagogyStyle']['complexity'] ??
                              'Unknown',
                        ),
                        const SizedBox(height: 4),
                        _buildInfoChip(
                          icon: Icons.music_note,
                          label: 'Tone',
                          value:
                              adaptation['pedagogyStyle']['tone'] ?? 'Unknown',
                        ),
                        const SizedBox(height: 4),
                        _buildInfoChip(
                          icon: Icons.build,
                          label: 'Approach',
                          value: adaptation['pedagogyStyle']['approach'] ??
                              'Unknown',
                        ),
                      ],

                      // Emotional State
                      if (adaptation['emotionalState'] != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.sentiment_satisfied,
                                size: 16, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              'Emotion: ${adaptation['emotionalState']['emotion'] ?? 'Unknown'}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ],

                      // Recommendations
                      if (adaptation['recommendations'] != null &&
                          adaptation['recommendations'] is List &&
                          (adaptation['recommendations'] as List)
                              .isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Recommendation: ${(adaptation['recommendations'] as List).first}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey),
        const SizedBox(width: 4),
        Text(
          '$label: ',
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Color _getAdaptationColor(Map<String, dynamic> adaptation) {
    if (adaptation['emotionalState'] != null) {
      final emotion = adaptation['emotionalState']['emotion'] as String?;
      switch (emotion) {
        case 'confident':
        case 'engaged':
          return Colors.green;
        case 'frustrated':
        case 'overwhelmed':
        case 'anxious':
          return Colors.red;
        case 'confused':
        case 'tired':
          return Colors.orange;
        default:
          return Colors.blue;
      }
    }
    return Colors.blue;
  }

  String _getAdaptationType(Map<String, dynamic> adaptation) {
    if (adaptation['interventionType'] != null) {
      return 'Intervention: ${adaptation['interventionType']}';
    }
    if (adaptation['emotionalState'] != null) {
      return 'Emotional Adaptation';
    }
    if (adaptation['pedagogyStyle'] != null) {
      return 'Pedagogy Adjustment';
    }
    return 'CEAT Adaptation';
  }

  String _formatTimeAgo(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 365) {
      final years = (difference.inDays / 365).floor();
      return '$years ${years == 1 ? 'year' : 'years'} ago';
    } else if (difference.inDays > 30) {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? 'month' : 'months'} ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} ${difference.inDays == 1 ? 'day' : 'days'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} ${difference.inHours == 1 ? 'hour' : 'hours'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} ${difference.inMinutes == 1 ? 'minute' : 'minutes'} ago';
    } else {
      return 'Just now';
    }
  }
}
