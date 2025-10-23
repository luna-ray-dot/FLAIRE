## Study Plan Builder screen

- Location: `lib/screens/study/study_plan_builder_screen.dart`
- Widget: `StudyPlanBuilderScreen` (StatefulWidget, TickerProvider)
- Purpose: Wizard to configure and create a study plan with goals, time settings, learning preferences, and selected subjects.

### key dependencies
- Providers: `AuthProvider` (user id), `GradientThemeProvider`
- Services: `IntegrationService` (constructed locally), `ChatGPTServiceV2`, `DatabaseService`, `PDFProcessingService` (constructed but not used in current flow), `StudyProvider` (local instance used to load subjects)
- Firebase: Direct `FirebaseFirestore.instance.collection('study_plans').add(...)`
- Models: `Subject` (for selection chips)
- UI: `AnimatedListCard`, `glassTextStyle`, `ResponsiveTypography`

### tabs and sections
- Basic Info: name, description
- Settings: daily duration (30-300), session length (15-90), break length (2-30), include weekends
- Learning: difficulty (easy/medium/hard), learning style (visual/auditory/kinesthetic/mixed)
- Subjects: multi-select from `StudyProvider.subjects` converted to temporary `Subject` objects
- Preview: readonly summary and static schedule preview

### data collected
- Strings: name, description, difficulty, learningStyle
- Ints: studyDuration, sessionLength, breakLength
- Bools: includeWeekends, adaptiveDifficulty, spacedRepetition
- Lists: selectedSubjects (List<String> names), studyGoals (List<String>)

### create action
- Validates name and at least one subject
- Persists a `studyPlan` map to `study_plans` collection with isActive, createdAt, and userId
- Shows success SnackBar and pops

### navigation
- AppBar TabBar with 4 tabs; action button "Create Plan"

### edge cases and errors
- No user → error
- Missing name/subjects → SnackBar and block
- Firestore add failure → SnackBar error

### gaps / TODO
- Replace locally constructed `StudyProvider` with app-level provider and use context
- Extract a `StudyPlan` model with from/toMap and validations
- Use IntegrationService/ChatGPT to generate schedule preview dynamically
- Persist schedule entries (not only plan meta)
- Respect Subject model (ids and colors) instead of name strings
