# Model: Course (+ Chapter, Unit, Topic)

File: `lib/models/course.dart`

Summary
- Hierarchical course structure generated from uploaded content and AI extraction; drives Study and Exams features.

Course
- id: String (doc id)
- userId: String
- title: String
- description: String
- estimatedHours: int
- difficulty: String (beginner/intermediate/advanced)
- chapters: List<Chapter>
- learningObjectives: List<String>
- prerequisites: List<String>
- sourceFile: String?
- createdAt: DateTime
- updatedAt: DateTime

Chapter
- title: String
- description: String
- estimatedHours: int
- units: List<Unit>

Unit
- title: String
- description: String
- topics: List<Topic>

Topic
- title: String
- description: String
- keyPoints: List<String>
- estimatedMinutes: int

Serialization
- Course.fromFirestore(Map): converts nested lists to typed models; Timestamp → DateTime.
- Course.toFirestore(): flattens nested models to maps.

Relationships/Usage
- User 1:N Course via `userId`.
- Course → Chapter → Unit → Topic hierarchy used by Study UI (subject selection) and exam generation.
- Estimated minutes/hours support planning and progress analytics.

Edge cases
- Some getters provide default values for UI compatibility; real progress should be computed from session history.
- `sourceFile` links back to uploaded material(s); in multi-file courses, keep cross-references.
