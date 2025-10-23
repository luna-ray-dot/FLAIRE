# StudyPlan model (proposed)

The screen `StudyPlanBuilderScreen` persists `study_plans` documents as raw maps. This proposes a typed `StudyPlan` model contract to align with code patterns used across the app.

## fields
- id: String
- userId: String
- name: String
- description: String (optional)
- studyDuration: int (minutes/day)
- sessionLength: int (minutes)
- breakLength: int (minutes)
- difficulty: String ('easy'|'medium'|'hard')
- learningStyle: String ('visual'|'auditory'|'kinesthetic'|'mixed')
- subjects: List<String> (subject names; consider migrating to Subject ids)
- goals: List<String>
- includeWeekends: bool
- adaptiveDifficulty: bool
- spacedRepetition: bool
- createdAt: DateTime
- isActive: bool

## serialization
- fromFirestore(DocumentSnapshot): supports Firestore Timestamp
- toMap(): camelCase keys mirroring fields above

## notes
- Prefer referencing `Subject.id` instead of names to avoid rename brittleness
- Down the line, add a child schedule collection (StudyPlanScheduleEntry) or embed a structured weekly plan array
- Consider linking with `LearningAnalytics` to measure plan adherence
