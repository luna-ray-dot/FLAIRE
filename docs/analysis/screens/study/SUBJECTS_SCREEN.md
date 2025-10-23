## Subjects screen

- Location: `lib/screens/study/subjects_screen.dart`
- Widget: `SubjectsScreen` (StatefulWidget)
- Purpose: Entry to the Study area showing user subjects, quick actions, and a revision queue. Launch points for adding subjects, uploading materials, starting a quiz, and playing flashcards.

### key dependencies
- Providers: `AuthProvider` (auth gate), `StudyProvider` (subjects list, isLoading), `GradientThemeProvider` (gradient background)
- Widgets/Utils: `AnimatedListCard`, `MicroInteractions`, `NeumorphicButton`, `LoadingWidgets`, `glassTextStyle`, `ResponsiveTypography`
- Screens linked: `AddSubjectScreen`, `UploadScreen`, `FlashcardPlayer`

### state and data
- Loads once on first frame via `_loadSubjects()` if user exists
- `StudyProvider.subjects: List<String>` drives the grid (string names; not instances of `Subject` model)
- `StudyProvider.isLoading: bool` toggles loader
- Local search dialog, quick actions, and revision queue are present (placeholders for now)

### user flows
- Empty state → CTA “Add Subject” → pushes `AddSubjectScreen`
- Subjects grid → card “Study” button → attempts `FlashcardPlayer` with cards (currently placeholder empty list)
- AppBar actions → Search dialog; Add (+) → `AddSubjectScreen`
- Quick actions → Upload (`UploadScreen`), Quiz (placeholder), Stats (placeholder)
- “Revision Queue” card → placeholder flow to `FlashcardPlayer`

### data shapes
- Subject item in this screen is a `String` name; icon derived heuristically from name
- Flashcards passed to player: `List<Flashcard>` (currently empty here)

### navigation
- Uses `Navigator.push(MaterialPageRoute(...))` for transitions; no named routes referenced in this file

### edge cases and errors
- No user → returns without loading
- No subjects → animated empty state with CTA
- No flashcards for study/revision/quiz → SnackBars
- Generic errors → SnackBar with error message

### gaps / TODO
- Wire subjects to Firestore-backed `Subject` model instead of `List<String>`
- Implement real flashcard loading per subject and revision queue (spaced repetition)
- Consider named routes for consistency with central router
- Add basic stats in subject cards (mastery, total cards) when available
