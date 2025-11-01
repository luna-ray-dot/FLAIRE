part of 'chatgpt_service_v2.dart';

/// Extension class containing all ChatGPT service functions
/// This keeps the main service file manageable while providing all functionality
extension ChatGPTFunctions on ChatGPTServiceV2 {
  // ============================================================================
  // FLASHCARD GENERATION: Create daily flashcards based on current progress
  // ============================================================================

  /// Generate daily flashcards for a specific topic
  Future<Result<Map<String, dynamic>>> generateDailyFlashcards({
    required String subject,
    required String topic,
    required String sourceMaterial,
    required Map<String, dynamic> studentProfile,
    required Map<String, dynamic> performanceHistory,
    required List<Map<String, dynamic>> pendingReviews,
  }) async {
    try {
      // Validate input
      if (subject.isEmpty || topic.isEmpty) {
        return Result.error('Subject and topic are required');
      }

      if (sourceMaterial.isEmpty) {
        return Result.error('Source material is required');
      }

      final prompt = '''
Create 15-20 flashcards for today's study session based on the following information:

Subject: $subject
Topic: $topic
Source Material: $sourceMaterial
Student Profile: ${jsonEncode(studentProfile)}
Performance History: ${jsonEncode(performanceHistory)}
Pending Reviews: ${jsonEncode(pendingReviews)}

Return ONLY valid JSON with this structure:
{
  "sessionId": "session_${DateTime.now().millisecondsSinceEpoch}",
  "subject": "$subject",
  "topic": "$topic",
  "estimatedDuration": 30,
  "flashcards": [
    {
      "id": "card_1",
      "question": "What is the definition of...?",
      "answer": "The definition is...",
      "type": "definition|concept|example|problem",
      "difficulty": "easy|medium|hard",
      "isReview": false,
      "originalCardId": null,
      "hints": ["hint1", "hint2"],
      "explanation": "Detailed explanation...",
      "tags": ["tag1", "tag2"]
    }
  ],
  "reviewCards": [
    {
      "id": "review_1",
      "question": "Different wording of original question",
      "answer": "Same answer as original",
      "type": "review",
      "difficulty": "medium",
      "isReview": true,
      "originalCardId": "original_card_id",
      "hints": ["hint1", "hint2"],
      "explanation": "Review explanation...",
      "tags": ["review", "tag1"]
    }
  ],
  "sessionGoals": ["goal1", "goal2"],
  "successCriteria": {
    "minCorrectAnswers": 12,
    "targetAccuracy": 0.8
  }
}''';

      final requestResult = await _makeRequest({
        'model':
            'gpt-4o', // Fixed: Using gpt-4o instead of non-existent gpt-4-turbo
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an educational AI that creates flashcards for adaptive learning. Return only valid JSON, no markdown formatting.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.6,
        'max_tokens': 3000
      });

      if (requestResult.isError) {
        return Result.error(requestResult.errorMessage!);
      }

      return _extractJson(requestResult.data!);
    } catch (e) {
      _errorHandler.handleAIError(e, service: 'ChatGPT', model: 'gpt-4o');
      return Result.error('Failed to generate flashcards: $e');
    }
  }

  // ============================================================================
  // EXAM GENERATION: Create weekly exams based on covered topics
  // ============================================================================

  /// Generate weekly exam based on covered topics and performance
  Future<Result<Map<String, dynamic>>> generateWeeklyExam({
    required List<Map<String, dynamic>> topicsCovered,
    required Map<String, dynamic> performanceData,
    required List<Map<String, dynamic>> failedQuestions,
    required String subject,
  }) async {
    try {
      // Validate input
      if (topicsCovered.isEmpty) {
        return Result.error('Topics covered list cannot be empty');
      }

      if (subject.isEmpty) {
        return Result.error('Subject is required');
      }

      final prompt = '''
Create a comprehensive weekly exam based on the following information:

Subject: $subject
Topics Covered: ${jsonEncode(topicsCovered)}
Performance Data: ${jsonEncode(performanceData)}
Failed Questions: ${jsonEncode(failedQuestions)}

Return ONLY valid JSON with this structure:
{
  "examId": "exam_${DateTime.now().millisecondsSinceEpoch}",
  "title": "Weekly Exam - $subject",
  "subject": "$subject",
  "totalPoints": 100,
  "timeLimit": 60,
  "questions": [
    {
      "id": "q1",
      "type": "multiple_choice|short_answer|problem_solving",
      "question": "What is the main concept of...?",
      "options": ["A) Option 1", "B) Option 2", "C) Option 3", "D) Option 4"],
      "correctAnswer": "B",
      "points": 5,
      "difficulty": "easy|medium|hard",
      "topic": "Topic Name",
      "explanation": "Explanation of the answer...",
      "hints": ["hint1", "hint2"]
    }
  ],
  "topics": ["topic1", "topic2"],
  "difficultyDistribution": {
    "easy": 30,
    "medium": 50,
    "hard": 20
  },
  "instructions": "Read each question carefully and select the best answer.",
  "passingScore": 70
}''';

      final requestResult = await _makeRequest({
        'model':
            'gpt-4o', // Fixed: Using gpt-4o instead of non-existent gpt-4-turbo
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an educational AI that creates comprehensive exams. Return only valid JSON, no markdown formatting.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.4,
        'max_tokens': 4000
      });

      if (requestResult.isError) {
        return Result.error(requestResult.errorMessage!);
      }

      return _extractJson(requestResult.data!);
    } catch (e) {
      _errorHandler.handleAIError(e, service: 'ChatGPT', model: 'gpt-4o');
      return Result.error('Failed to generate exam: $e');
    }
  }

  // ============================================================================
  // EXAM ANALYSIS: Analyze exam results and identify failed questions
  // ============================================================================

  /// Analyze exam results and provide detailed feedback
  Future<Result<Map<String, dynamic>>> analyzeExamResults({
    required Map<String, dynamic> examData,
    required List<Map<String, dynamic>> studentAnswers,
    required String studentId,
  }) async {
    try {
      // Validate input
      if (examData.isEmpty) {
        return Result.error('Exam data cannot be empty');
      }

      if (studentAnswers.isEmpty) {
        return Result.error('Student answers cannot be empty');
      }

      final prompt = '''
Analyze the exam results and provide detailed feedback:

Exam Data: ${jsonEncode(examData)}
Student Answers: ${jsonEncode(studentAnswers)}
Student ID: $studentId

Return ONLY valid JSON with this structure:
{
  "examId": "${examData['examId']}",
  "studentId": "$studentId",
  "score": 85,
  "totalPoints": 100,
  "percentage": 85.0,
  "passed": true,
  "timeSpent": 45,
  "topicMastery": {
    "topic1": {
      "correct": 3,
      "total": 4,
      "percentage": 75.0,
      "mastery": "partial"
    }
  },
  "failedQuestions": [
    {
      "questionId": "q1",
      "question": "Original question text",
      "correctAnswer": "Correct answer",
      "studentAnswer": "Student's answer",
      "topic": "Topic name",
      "difficulty": "medium",
      "points": 5,
      "explanation": "Why the answer is correct",
      "remediationNeeded": true
    }
  ],
  "strengths": ["strength1", "strength2"],
  "weaknesses": ["weakness1", "weakness2"],
  "recommendations": [
    "Focus on topic1 for next week",
    "Review concept2 before next exam"
  ],
  "nextSteps": {
    "immediate": ["Review failed questions"],
    "thisWeek": ["Practice topic1"],
    "nextWeek": ["Focus on weakness2"]
  }
}''';

      final requestResult = await _makeRequest({
        'model': 'gpt-4o',
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an educational AI that analyzes exam results. Return only valid JSON, no markdown formatting.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.3,
        'max_tokens': 3000
      });

      if (requestResult.isError) {
        return Result.error(requestResult.errorMessage!);
      }

      return _extractJson(requestResult.data!);
    } catch (e) {
      _errorHandler.handleAIError(e, service: 'ChatGPT', model: 'gpt-4o');
      return Result.error('Failed to analyze exam results: $e');
    }
  }

  // ============================================================================
  // FAILED QUESTIONS REVIEW: Create review session for failed questions
  // ============================================================================

  /// Generate review session for failed questions
  Future<Result<Map<String, dynamic>>> generateFailedQuestionsReview({
    required List<Map<String, dynamic>> failedQuestions,
    required Map<String, dynamic> studentProfile,
  }) async {
    try {
      // Validate input
      if (failedQuestions.isEmpty) {
        return Result.error('No failed questions to review');
      }

      final prompt = '''
Create a review session for failed questions to help the student learn from their mistakes:

Failed Questions: ${jsonEncode(failedQuestions)}
Student Profile: ${jsonEncode(studentProfile)}

Return ONLY valid JSON with this structure:
{
  "reviewSessionId": "review_${DateTime.now().millisecondsSinceEpoch}",
  "totalQuestions": ${failedQuestions.length},
  "estimatedDuration": 30,
  "reviewCards": [
    {
      "id": "review_1",
      "originalQuestionId": "q1",
      "question": "Rephrased question with different wording",
      "answer": "Correct answer",
      "type": "review",
      "difficulty": "medium",
      "topic": "Topic name",
      "explanation": "Detailed explanation of why this is correct",
      "commonMistakes": ["mistake1", "mistake2"],
      "learningTips": ["tip1", "tip2"],
      "relatedConcepts": ["concept1", "concept2"]
    }
  ],
  "sessionGoals": [
    "Understand the correct answers",
    "Identify common mistake patterns",
    "Build confidence for future exams"
  ],
  "successCriteria": {
    "minCorrectAnswers": ${(failedQuestions.length * 0.8).round()},
    "targetAccuracy": 0.9
  }
}''';

      final requestResult = await _makeRequest({
        'model': 'gpt-4o',
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an educational AI that creates review sessions for failed questions. Return only valid JSON, no markdown formatting.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.5,
        'max_tokens': 3000
      });

      if (requestResult.isError) {
        return Result.error(requestResult.errorMessage!);
      }

      return _extractJson(requestResult.data!);
    } catch (e) {
      _errorHandler.handleAIError(e, service: 'ChatGPT', model: 'gpt-4o');
      return Result.error('Failed to generate review session: $e');
    }
  }

  // ============================================================================
  // QUESTION PRIORITIZATION: Prioritize failed questions for review
  // ============================================================================

  /// Prioritize failed questions based on importance and urgency
  Future<Result<Map<String, dynamic>>> prioritizeFailedQuestions({
    required List<Map<String, dynamic>> allFailedQuestions,
    required Map<String, dynamic> studentProfile,
    required List<Map<String, dynamic>> upcomingExams,
  }) async {
    try {
      // Validate input
      if (allFailedQuestions.isEmpty) {
        return Result.error('No failed questions to prioritize');
      }

      final prompt = '''
Prioritize these failed questions based on importance, urgency, and student needs:

Failed Questions: ${jsonEncode(allFailedQuestions)}
Student Profile: ${jsonEncode(studentProfile)}
Upcoming Exams: ${jsonEncode(upcomingExams)}

Return ONLY valid JSON with this structure:
{
  "prioritizedQuestions": [
    {
      "questionId": "q1",
      "priority": 1,
      "urgency": "high|medium|low",
      "importance": "critical|important|moderate",
      "reason": "Appears in upcoming exam",
      "estimatedTimeToMaster": 15,
      "topic": "Topic name",
      "difficulty": "medium",
      "lastAttempted": "2024-01-01",
      "attemptCount": 3
    }
  ],
  "recommendations": {
    "immediate": ["Focus on high priority questions first"],
    "thisWeek": ["Complete medium priority questions"],
    "nextWeek": ["Review low priority questions"]
  },
  "studyPlan": {
    "daily": 5,
    "weekly": 20,
    "estimatedCompletion": "2024-01-15"
  }
}''';

      final requestResult = await _makeRequest({
        'model': 'gpt-4o',
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an educational AI that prioritizes learning content. Return only valid JSON, no markdown formatting.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.4,
        'max_tokens': 2500
      });

      if (requestResult.isError) {
        return Result.error(requestResult.errorMessage!);
      }

      return _extractJson(requestResult.data!);
    } catch (e) {
      _errorHandler.handleAIError(e, service: 'ChatGPT', model: 'gpt-4o');
      return Result.error('Failed to prioritize questions: $e');
    }
  }

  // ============================================================================
  // REMEDIATION PLAN: Create step-by-step learning plan for failed concepts
  // ============================================================================

  /// Generate remediation plan for specific failed concepts
  Future<Result<Map<String, dynamic>>> generateRemediationPlan({
    required String concept,
    required Map<String, dynamic> failureHistory,
    required Map<String, dynamic> studentProfile,
  }) async {
    try {
      // Validate input
      if (concept.isEmpty) {
        return Result.error('Concept cannot be empty');
      }

      final prompt = '''
Create a step-by-step remediation plan for this failed concept:

Concept: $concept
Failure History: ${jsonEncode(failureHistory)}
Student Profile: ${jsonEncode(studentProfile)}

Return ONLY valid JSON with this structure:
{
  "concept": "$concept",
  "planId": "plan_${DateTime.now().millisecondsSinceEpoch}",
  "estimatedDuration": 120,
  "steps": [
    {
      "stepNumber": 1,
      "title": "Understand the basics",
      "description": "Start with fundamental concepts",
      "activities": [
        {
          "type": "reading",
          "title": "Read basic definition",
          "duration": 10,
          "resources": ["resource1", "resource2"]
        }
      ],
      "checkpoint": {
        "question": "Can you explain the basic concept?",
        "successCriteria": "Student can explain in their own words"
      }
    }
  ],
  "learningObjectives": [
    "Understand the core concept",
    "Apply the concept in practice",
    "Identify common mistakes"
  ],
  "assessment": {
    "formative": ["Checkpoint questions"],
    "summative": ["Final practice problems"]
  },
  "resources": {
    "videos": ["video1", "video2"],
    "articles": ["article1", "article2"],
    "practice": ["problem1", "problem2"]
  }
}''';

      final requestResult = await _makeRequest({
        'model': 'gpt-4o',
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an educational AI that creates remediation plans. Return only valid JSON, no markdown formatting.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.4,
        'max_tokens': 3000
      });

      if (requestResult.isError) {
        return Result.error(requestResult.errorMessage!);
      }

      return _extractJson(requestResult.data!);
    } catch (e) {
      _errorHandler.handleAIError(e, service: 'ChatGPT', model: 'gpt-4o');
      return Result.error('Failed to generate remediation plan: $e');
    }
  }

  // ============================================================================
  // BATTLE QUESTIONS: Generate questions for real-time battles
  // ============================================================================

  /// Generate battle questions for real-time competition
  Future<Result<Map<String, dynamic>>> generateBattleQuestions({
    required String documentText,
    required String subject,
    required String difficulty,
  }) async {
    try {
      // Validate input
      if (documentText.isEmpty) {
        return Result.error('Document text cannot be empty');
      }

      if (subject.isEmpty) {
        return Result.error('Subject is required');
      }

      // Truncate document text if too long
      if (documentText.length > 15000) {
        documentText = '${documentText.substring(0, 15000)}... [truncated]';
      }

      final prompt = '''
Create battle questions for real-time competition based on this document:

Subject: $subject
Difficulty: $difficulty
Document: $documentText

Return ONLY valid JSON with this structure:
{
  "battleId": "battle_${DateTime.now().millisecondsSinceEpoch}",
  "subject": "$subject",
  "difficulty": "$difficulty",
  "totalQuestions": 10,
  "timePerQuestion": 15,
  "questions": [
    {
      "id": "bq1",
      "question": "Quick question for battle",
      "options": ["A) Option 1", "B) Option 2", "C) Option 3", "D) Option 4"],
      "correctAnswer": "B",
      "timeLimit": 15,
      "difficulty": "medium",
      "points": 10,
      "explanation": "Quick explanation"
    }
  ],
  "battleSettings": {
    "maxParticipants": 4,
    "showCorrectAnswers": true,
    "allowLateJoin": false
  }
}''';

      final requestResult = await _makeRequest({
        'model': 'gpt-4o',
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an educational AI that creates battle questions for real-time competition. Return only valid JSON, no markdown formatting.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.6,
        'max_tokens': 2500
      });

      if (requestResult.isError) {
        return Result.error(requestResult.errorMessage!);
      }

      return _extractJson(requestResult.data!);
    } catch (e) {
      _errorHandler.handleAIError(e, service: 'ChatGPT', model: 'gpt-4o');
      return Result.error('Failed to generate battle questions: $e');
    }
  }

  // ============================================================================
  // AI TUTOR CHAT: Provide conversational AI tutoring
  // ============================================================================

  /// Chat with AI tutor for personalized help
  Future<Result<String>> chatWithTutor({
    required String question,
    required String context,
    required List<Map<String, dynamic>> recentMistakes,
    String? notes,
  }) async {
    try {
      // Validate input
      if (question.isEmpty) {
        return Result.error('Question cannot be empty');
      }

      final prompt = '''
You are an AI tutor helping a student. Provide a helpful, conversational response.

Student Question: $question
Context: $context
Recent Mistakes: ${jsonEncode(recentMistakes)}
Notes: ${notes ?? 'None'}

Provide a helpful response that:
1. Directly answers the question
2. Explains concepts clearly
3. Provides examples if helpful
4. Suggests related topics to study
5. Encourages the student

Keep the response conversational and supportive, but educational.
''';

      final requestResult = await _makeRequest({
        'model': 'gpt-4o',
        'messages': [
          {
            'role': 'system',
            'content':
                'You are a helpful AI tutor. Provide clear, educational responses that help students learn.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.7,
        'max_tokens': 1000
      });

      if (requestResult.isError) {
        return Result.error(requestResult.errorMessage!);
      }

      final content =
          requestResult.data!['choices'][0]['message']['content'] as String;
      return Result.success(content);
    } catch (e) {
      _errorHandler.handleAIError(e, service: 'ChatGPT', model: 'gpt-4o');
      return Result.error('Failed to get tutor response: $e');
    }
  }

  // ============================================================================
  // PERFORMANCE ANALYSIS: Analyze session performance and recommend next steps
  // ============================================================================

  /// Analyze performance and recommend next learning steps
  Future<Result<Map<String, dynamic>>> analyzePerformanceAndRecommend({
    required Map<String, dynamic> sessionData,
    required Map<String, dynamic> studentProfile,
  }) async {
    try {
      // Validate input
      if (sessionData.isEmpty) {
        return Result.error('Session data cannot be empty');
      }

      final prompt = '''
Analyze this study session performance and recommend next steps:

Session Data: ${jsonEncode(sessionData)}
Student Profile: ${jsonEncode(studentProfile)}

Return ONLY valid JSON with this structure:
{
  "sessionId": "${sessionData['sessionId']}",
  "performance": {
    "accuracy": 0.85,
    "speed": "good",
    "engagement": "high",
    "difficulty": "appropriate"
  },
  "insights": [
    "Student shows strong understanding of topic1",
    "Needs more practice with topic2"
  ],
  "recommendations": {
    "tomorrow": [
      "Review topic2 concepts",
      "Practice problem-solving"
    ],
    "thisWeek": [
      "Focus on weak areas",
      "Take practice quiz"
    ],
    "nextWeek": [
      "Move to advanced topics",
      "Prepare for exam"
    ]
  },
  "adaptiveAdjustments": {
    "difficulty": "increase",
    "sessionLength": "maintain",
    "breakFrequency": "increase"
  },
  "nextSession": {
    "topic": "Recommended topic",
    "estimatedDuration": 30,
    "focus": "Practice and review"
  }
}''';

      final requestResult = await _makeRequest({
        'model': 'gpt-4o',
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an educational AI that analyzes performance and provides recommendations. Return only valid JSON, no markdown formatting.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.5,
        'max_tokens': 2000
      });

      if (requestResult.isError) {
        return Result.error(requestResult.errorMessage!);
      }

      return _extractJson(requestResult.data!);
    } catch (e) {
      _errorHandler.handleAIError(e, service: 'ChatGPT', model: 'gpt-4o');
      return Result.error('Failed to analyze performance: $e');
    }
  }
}
