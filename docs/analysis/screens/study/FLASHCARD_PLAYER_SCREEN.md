## Flashcard Player screen(s)

There are two player implementations:
- `lib/screens/study/flashcard_player_screen.dart` → `FlashcardPlayerScreen` (subject typed as `Subject`, persists ratings via `StudyProvider.submitFlashcardRating`)
- `lib/screens/study/flashcard_player.dart` → `FlashcardPlayer` (subjectName string, updates cards locally and shows a glassmorphic session-complete dialog)

### shared purpose
- Present a deck of flashcards with flip animation, navigation, and rating buttons (Again/Hard/Good/Easy) for spaced repetition.

### key dependencies
- Providers: `GradientThemeProvider`; `FlashcardPlayerScreen` also uses `StudyProvider` for rating persistence
- Models: `Flashcard`, `Subject` (only in `FlashcardPlayerScreen`)
- UI/Animations: PageView, AnimatedBuilder with 3D rotateY, `ResponsiveTypography`, glass/neumorphic widgets in the older player

### state and behavior
- Index and flip state (`_currentIndex`, `_isFlipped`/`_showAnswer`)
- `AnimationController` + `Tween<double>` for flip
- Rating flow:
  - `FlashcardPlayerScreen`: records rating via provider, advances, shows completion dialog with counts
  - `FlashcardPlayer`: calls `updateWithRating` on model, tracks local stats, shows glassmorphic completion dialog

### navigation and inputs
- Inputs:
  - `FlashcardPlayerScreen({ required Subject subject, required List<Flashcard> flashcards })`
  - `FlashcardPlayer({ required String subjectName, required List<Flashcard> flashcards, VoidCallback? onComplete })`
- Both show progress bar and card index, allow previous/next

### edge cases
- Empty flashcards → simple placeholder view or early SnackBar upstream

### gaps / TODO
- Consolidate into a single player component with a thin wrapper for subject typing differences
- Ensure rating persistence and session logging is consistent
- Smooth out duplicate UI dependencies (glass/neumorphic) or standardize on Material 3
