// Script to add fromMap methods to models
// This will be used to generate the missing fromMap methods

import 'dart:io';

void main() {
  final models = [
    'lib/models/exam.dart',
    'lib/models/failed_question.dart',
    'lib/models/flashcard.dart',
    'lib/models/subject.dart',
    'lib/models/achievement.dart',
    'lib/models/battle_question.dart',
    'lib/models/document.dart',
    'lib/models/study_session.dart',
    'lib/models/learning_goal.dart',
    'lib/models/voice_note.dart',
    'lib/models/study_buddy.dart',
    'lib/models/learning_style.dart',
    'lib/models/group_message.dart',
    'lib/models/study_room.dart',
    'lib/models/friend.dart',
    'lib/models/student_profile.dart',
    'lib/models/leaderboard_entry.dart',
    'lib/models/file_metadata.dart',
    'lib/models/user_session.dart',
    'lib/models/security_event.dart',
    'lib/models/exam_question.dart',
  ];

  for (final modelPath in models) {
    final file = File(modelPath);
    if (file.existsSync()) {
      print('Processing: $modelPath');
      // Add fromMap method logic here
    }
  }
}

