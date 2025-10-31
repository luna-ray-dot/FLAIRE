# 📱 OFFLINE STORAGE - QUICK REFERENCE GUIDE

## 🎯 WHAT'S AVAILABLE OFFLINE?

```
┌─────────────────────────────────────────────────────────────────┐
│                    FLAIRE OFFLINE FEATURES                      │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  📚 STUDY FEATURES                                              │
│  ├─ ✅ Flashcards & Spaced Repetition (SM-2 Algorithm)         │
│  ├─ ✅ Study Sessions History (Last 30 days)                   │
│  ├─ ✅ Study Notes & Documents (All notes)                     │
│  ├─ ✅ Exam Results & History (50 exams)                       │
│  └─ ✅ Voice Notes (Transcribed text)                          │
│                                                                 │
│  🎓 LEARNING FEATURES                                           │
│  ├─ ✅ Learning Paths & Progress                               │
│  ├─ ✅ Timetable & Schedule (Current week)                     │
│  └─ ✅ AI Tutoring History (Full conversations)                │
│                                                                 │
│  🎮 GAMIFICATION                                                │
│  ├─ ✅ Achievements (All unlocked)                             │
│  ├─ ✅ XP Progress & Levels                                    │
│  ├─ ✅ Battle History (Last 10)                                │
│  └─ ✅ Tournament History (Last 10)                            │
│                                                                 │
│  📊 ANALYTICS & SOCIAL                                          │
│  ├─ ✅ Analytics Dashboard (Latest snapshot)                   │
│  └─ ✅ Social Feed (Last 50 posts, read-only)                  │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

## ⚡ QUICK START

### For Flashcards:
```dart
import 'package:flaire/services/flashcards_service.dart';

final service = FlashcardsService(); // Auto-loads from cache

// Create deck (auto-saves)
final deckId = await service.createDeck(title: 'Physics 101');

// Add card (auto-saves)
await service.addCard(
  deckId: deckId,
  front: 'What is F=ma?',
  back: 'Newton\'s Second Law',
);

// Review card (auto-saves with SM-2)
await service.recordReview(cardId: cardId, difficulty: 4, timeSpent: 15);

// Works 100% offline!
```

### For Other Features:
```dart
import 'package:flaire/services/offline_storage_manager.dart';

final manager = OfflineStorageManager();

// Save notes
await manager.saveNotes([{...}]);

// Load notes (instantly!)
final notes = await manager.loadNotes();

// Save timetable
await manager.saveTimetable([{...}]);

// Get cache stats
final stats = await manager.getCacheStats();
print('Total size: ${stats['total']['size_mb']} MB');
```

## 📊 STORAGE LIMITS

```
Feature              Limit        Size/Item    Total Size
─────────────────────────────────────────────────────────
Flashcards          Unlimited     0.5 KB       ~50 KB/100
Study Sessions      30 days       10 KB        300 KB
Exams              50 latest      50 KB        2.5 MB
Notes              Unlimited      4 KB         ~200 KB/50
Learning Paths     Unlimited      20 KB        ~20 KB/path
Timetable          1 week         1 KB         5 KB
Achievements       Unlimited      0.1 KB       ~10 KB
XP Progress        Current        1 KB         1 KB
Voice Notes        Unlimited      5 KB         ~5 KB/note
Battles            10 latest      30 KB        300 KB
Tournaments        10 latest      30 KB        300 KB
Social Feed        50 posts       2 KB         100 KB
Analytics          Latest         15 KB        15 KB
AI Tutoring        All history    ~2 KB/msg    Varies

TOTAL EXPECTED: 3-4 MB
```

## 🔄 AUTO-SAVE FEATURES

```
✅ Flashcards:      Create, Add, Review, Delete
✅ Study Sessions:  End Session
✅ Exams:          Load, Add Question, Update
✅ AI Tutoring:    Ask Question, Load History
```

Others require manual save via `OfflineStorageManager`.

## 🛠️ MANAGEMENT COMMANDS

```dart
final manager = OfflineStorageManager();

// Check cache
await manager.hasCacheFor('offline_flashcards');

// Get last sync
final lastSync = await manager.getLastSyncTime('achievements');

// Clear specific cache
await manager.clearFeatureCache('offline_battles', 'battles_last_sync');

// Clear ALL caches
await manager.clearAllCaches();

// Export data (backup)
final backup = await manager.exportAllData();

// Cache statistics
final stats = await manager.getCacheStats();
/*
{
  "achievements": {"size_kb": "2.00", "has_cache": true},
  "flashcards": {"size_kb": "45.30", "has_cache": true},
  "total": {"size_mb": "3.42"}
}
*/
```

## 📱 UI INTEGRATION

### Show Offline Indicator:
```dart
FutureBuilder<DateTime?>(
  future: manager.getLastSyncTime('flashcards'),
  builder: (context, snapshot) {
    if (snapshot.hasData) {
      final age = DateTime.now().difference(snapshot.data!);
      if (age.inHours > 24) {
        return Chip(
          label: Text('Offline - ${age.inHours}h ago'),
          backgroundColor: Colors.orange,
        );
      }
    }
    return SizedBox.shrink();
  },
)
```

### Cache Management Screen:
```dart
ListTile(
  title: Text('Total Cache Size'),
  trailing: FutureBuilder(
    future: manager.getCacheStats(),
    builder: (context, snapshot) {
      if (!snapshot.hasData) return Text('...');
      return Text('${snapshot.data!['total']['size_mb']} MB');
    },
  ),
)

ElevatedButton(
  onPressed: () => manager.clearAllCaches(),
  child: Text('Clear All Caches'),
)
```

## ⚠️ IMPORTANT NOTES

**✅ DO:**
- Load cache first, then sync
- Save after every mutation
- Show sync status to users
- Handle errors gracefully

**❌ DON'T:**
- Block UI waiting for network
- Forget to save after changes
- Crash on network errors
- Assume server is always available

## 🧪 TESTING OFFLINE MODE

```bash
# 1. Enable Airplane Mode on device/emulator

# 2. Test each feature:
# - Create flashcard deck ✓
# - Review cards ✓
# - View study history ✓
# - Check timetable ✓
# - View achievements ✓

# 3. Restart app

# 4. Verify all data persists ✓

# 5. Re-enable network

# 6. Verify sync works ✓
```

## 📞 SUPPORT

**Issues?** Check troubleshooting in main documentation:
`COMPREHENSIVE_OFFLINE_STORAGE_COMPLETE.md`

**Want more features?** See "Future Enhancements" section.

---

**TL;DR:** Everything works offline. Data auto-saves. ~3-4 MB storage. Fast loads (<100ms).
