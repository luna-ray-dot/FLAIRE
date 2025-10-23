import 'package:cloud_firestore/cloud_firestore.dart';

class StudyPlanScheduleEntry {
  StudyPlanScheduleEntry({
    required this.id,
    required this.planId,
    required this.dayOfWeek, // 1 (Mon) .. 7 (Sun)
    required this.startTimeMinutes, // minutes since midnight
    required this.durationMinutes,
    required this.subjectName, // consider subjectId later
    this.topic,
    required this.createdAt,
  });

  factory StudyPlanScheduleEntry.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StudyPlanScheduleEntry(
      id: doc.id,
      planId: data['planId'] ?? '',
      dayOfWeek: (data['dayOfWeek'] ?? 1) as int,
      startTimeMinutes: (data['startTimeMinutes'] ?? 0) as int,
      durationMinutes: (data['durationMinutes'] ?? 0) as int,
      subjectName: data['subjectName'] ?? '',
      topic: data['topic'],
      createdAt: (data['createdAt'] is Timestamp)
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  final String id;
  final String planId;
  final int dayOfWeek;
  final int startTimeMinutes;
  final int durationMinutes;
  final String subjectName;
  final String? topic;
  final DateTime createdAt;

  Map<String, dynamic> toFirestore() {
    return {
      'planId': planId,
      'dayOfWeek': dayOfWeek,
      'startTimeMinutes': startTimeMinutes,
      'durationMinutes': durationMinutes,
      'subjectName': subjectName,
      'topic': topic,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
