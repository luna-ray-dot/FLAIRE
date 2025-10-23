# Model: LearningAnalytics (+ related models)

Summary: Aggregates per-user, per-subject learning signals across sessions, flashcards, battles, and exams; generates recommendations and predictions.

Fields (LearningAnalytics)
- userId: String; subject: String
- period: AnalyticsPeriod {startDate, endDate, duration}
- studyTime: int (minutes), totalSessions: int
- averageSessionDuration: double (minutes)
- flashcardsReviewed: int; flashcardAccuracy: double (0..1)
- battlesParticipated: int; battleWinRate: double (0..1)
- examsTaken: int; averageExamScore: double (0..100)
- learningStreak: int (days)
- weakAreas, strongAreas: List<String>
- learningVelocity, retentionRate, efficiencyScore: double
- recommendations: List<StudyRecommendation>
- performancePrediction: PerformancePrediction
- createdAt, updatedAt: DateTime

Related Models
- AnalyticsPeriod: startDate, endDate (DateTime), duration (int days)
- PerformancePrediction: predictedScore, confidenceLevel, timeToTarget (days), recommendedStudyTime (min/day), riskFactors, improvementAreas, successProbability, generatedAt
- LearningEfficiencyMetrics: breakdown of efficiency facets, timeWasted, optimalStudyTime, focusScore, distractionFactors, improvementSuggestions, calculatedAt
- LearningWeakness: area, type, severity, description, recommendations, lastOccurrence
- StudyRecommendation: type, title, description, priority, estimatedTime, resources, reasoning, expectedImprovement
- LearningProgressEntry: activityType, subject, data (Map), timestamp
- LearningInsights: keyInsights, trends, patterns, achievements, challenges, opportunities, generatedAt
- LearningTrend: metric, values, timestamps, trendDirection, confidence, calculatedAt

Serialization
- Consistent Firestore Timestamp mapping; lists/maps defensively copied
- Enum-like fields are strings (e.g., metric/type/priority)

Relationships/Usage
- User → Subject → LearningAnalytics (periodic aggregation)
- Consumes StudySession, Flashcard, Battle, Exam metrics
- Feeds UI dashboards and recommendation surfaces

Validation/Notes
- Ensure period bounds are valid (startDate <= endDate)
- Consider indexing by (userId, subject, period.startDate)
