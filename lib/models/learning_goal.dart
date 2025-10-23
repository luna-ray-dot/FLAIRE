enum LearningGoal {
  examPreparation,
  skillDevelopment,
  knowledgeRetention,
  certification,
  personalInterest,
  careerAdvancement,
}

extension LearningGoalExtension on LearningGoal {
  String get displayName {
    switch (this) {
      case LearningGoal.examPreparation:
        return 'Exam Preparation';
      case LearningGoal.skillDevelopment:
        return 'Skill Development';
      case LearningGoal.knowledgeRetention:
        return 'Knowledge Retention';
      case LearningGoal.certification:
        return 'Certification';
      case LearningGoal.personalInterest:
        return 'Personal Interest';
      case LearningGoal.careerAdvancement:
        return 'Career Advancement';
    }
  }

  String get description {
    switch (this) {
      case LearningGoal.examPreparation:
        return 'Focus on passing specific exams or tests';
      case LearningGoal.skillDevelopment:
        return 'Develop practical skills and abilities';
      case LearningGoal.knowledgeRetention:
        return 'Retain information for long-term use';
      case LearningGoal.certification:
        return 'Obtain professional certifications';
      case LearningGoal.personalInterest:
        return 'Learn for personal enrichment';
      case LearningGoal.careerAdvancement:
        return 'Advance career prospects';
    }
  }

  Duration get recommendedStudyDuration {
    switch (this) {
      case LearningGoal.examPreparation:
        return const Duration(hours: 2);
      case LearningGoal.skillDevelopment:
        return const Duration(hours: 1, minutes: 30);
      case LearningGoal.knowledgeRetention:
        return const Duration(hours: 1);
      case LearningGoal.certification:
        return const Duration(hours: 3);
      case LearningGoal.personalInterest:
        return const Duration(minutes: 45);
      case LearningGoal.careerAdvancement:
        return const Duration(hours: 2, minutes: 30);
    }
  }

  int get priority {
    switch (this) {
      case LearningGoal.examPreparation:
        return 5;
      case LearningGoal.certification:
        return 4;
      case LearningGoal.careerAdvancement:
        return 3;
      case LearningGoal.skillDevelopment:
        return 2;
      case LearningGoal.knowledgeRetention:
        return 1;
      case LearningGoal.personalInterest:
        return 0;
    }
  }
}

