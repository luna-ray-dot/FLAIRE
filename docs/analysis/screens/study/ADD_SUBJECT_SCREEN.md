## Add Subject screen

- Location: `lib/screens/study/add_subject_screen.dart`
- Widget: `AddSubjectScreen` (StatefulWidget)
- Purpose: Form to create a new subject with name and color selection.

### key dependencies
- Providers: `AuthProvider` (user id), `StudyProvider` (refresh list via `loadSubjects()`), `GradientThemeProvider` (background)
- Models: `Subject` (id, userId, name, color, createdAt, documentCount, totalCards, masteryLevel)
- UI: `glassTextStyle`, `ResponsiveTypography`

### form fields
- Subject Name (TextFormField)
- Color (grid of preset hex colors, stored as a string e.g., `#2563EB`)

### validation
- Name required, min length 2

### actions
- Create Subject → builds `Subject` and currently simulates persistence, then calls `studyProvider.loadSubjects()` and pops with success SnackBar.

### navigation
- AppBar close (leading) pops; submit pops on success

### edge cases and errors
- No user → returns early
- Errors show SnackBar with error text; loading state disables button

### gaps / TODO
- Implement real persistence to Firestore or `StudyProvider.addSubject()` API
- De-dupe subjects by name per user or enforce uniqueness
- Replace magic color strings with typed value object and central palette
