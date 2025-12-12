# 🎴 Flashcard Count Configuration Update

## Overview
Updated flashcard generation from **15-20 cards per day** to **60-70 cards per day** per user request.

## Changes Made

### 1. Document Pipeline Service
**File:** `lib/services/document_to_study_pipeline_service.dart`

```dart
// NEW: Configurable constant at class level
static const int _flashcardsPerLesson = 12;

// Changed from: count: 5
// Changed to: count: _flashcardsPerLesson (12)
```

**Impact:** Each lesson now generates **12 flashcards** (up from 5)
- With 5-6 lessons per day → **60-72 cards daily** ✅

### 2. ChatGPT Functions
**File:** `lib/services/chatgpt_functions.dart`

```dart
// Changed from: "Create 15-20 flashcards..."
// Changed to: "Create 60-70 flashcards..."

// Updated success criteria:
// Changed from: "minCorrectAnswers": 12
// Changed to: "minCorrectAnswers": 50
```

### 3. Adaptive Learning Service
**File:** `lib/services/adaptive_learning_service.dart`

```dart
// Changed prompt from:
// "1. 15-20 flashcards for today's lesson"
// Changed to:
// "1. 60-70 flashcards for today's lesson"

// Updated breakdown:
// - Definitions: 10-12 cards (was 3-4)
// - Concept explanations: 18-20 cards (was 5-6)
// - Simple examples: 15-18 cards (was 4-5)
// - Practice problems: 12-15 cards (was 3-4)
// - Application scenarios: 5-7 cards (NEW)
```

### 4. Claude Service (Batch Size)
**File:** `lib/services/ai/claude_service.dart`

```dart
// Changed from: const batchSize = 20;
// Changed to: const batchSize = 15;
```

**Rationale:** Smaller batches = better quality for larger total counts

### 5. Offline Storage Service
**File:** `lib/services/offline/offline_storage_service.dart`

```dart
// Changed from: getDueFlashcards({int limit = 20})
// Changed to: getDueFlashcards({int limit = 70})
```

## Configuration Summary

| Setting | Old Value | New Value | Location |
|---------|-----------|-----------|----------|
| Cards per lesson | 5 | 12 | `document_to_study_pipeline_service.dart` |
| Daily target (AI prompt) | 15-20 | 60-70 | `chatgpt_functions.dart` |
| Daily target (AI prompt) | 15-20 | 60-70 | `adaptive_learning_service.dart` |
| Batch size | 20 | 15 | `claude_service.dart` |
| Due cards limit | 20 | 70 | `offline_storage_service.dart` |
| Min correct answers | 12 | 50 | `chatgpt_functions.dart` |

## Daily Card Calculation

```
Total Daily Cards = (Lessons per Day) × (Cards per Lesson)
                  = 5-6 lessons × 12 cards
                  = 60-72 cards ✅
```

## Benefits

1. **Deeper Learning:** More cards per topic means better coverage
2. **Better Retention:** More repetitions improve memory consolidation
3. **Comprehensive Testing:** Covers edge cases and variations
4. **Flexible Study:** Users can stop when tired without missing content

## Date
Updated: $(date +%Y-%m-%d)
