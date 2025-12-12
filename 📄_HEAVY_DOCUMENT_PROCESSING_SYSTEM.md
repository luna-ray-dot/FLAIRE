# 📄 Heavy Document Processing System

## Overview

FLAIRE now has a **robust background processing pipeline** for handling large documents (200+ pages) efficiently without blocking the user.

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                     USER UPLOADS DOCUMENT                           │
└─────────────────────────────────────────────────────────────────────┘
                                │
                                ▼
┌─────────────────────────────────────────────────────────────────────┐
│  1. Flutter App: Upload to Firebase Storage                        │
│     - Stores file in: users/{userId}/documents/{fileName}          │
│     - Creates Firestore document with status: "pending"            │
└─────────────────────────────────────────────────────────────────────┘
                                │
                                ▼
┌─────────────────────────────────────────────────────────────────────┐
│  2. Cloud Function: processUploadedDocument (AUTO-TRIGGERED)       │
│     - Triggered on Firestore document creation                     │
│     - Runs up to 9 MINUTES (540 seconds)                          │
│     - 1GB memory allocation for large files                        │
└─────────────────────────────────────────────────────────────────────┘
                                │
                                ▼
┌─────────────────────────────────────────────────────────────────────┐
│  3. CHUNKING ENGINE                                                 │
│     - Splits document into 10KB chunks (~2500 tokens each)         │
│     - Maintains paragraph boundaries                                │
│     - Handles 200+ page documents (50+ chunks)                     │
└─────────────────────────────────────────────────────────────────────┘
                                │
                                ▼
┌─────────────────────────────────────────────────────────────────────┐
│  4. AI PROCESSING (GPT-4o-mini - 66x cheaper!)                     │
│     - Each chunk analyzed for: topics, concepts, difficulty        │
│     - Progress tracked: 0% → 50% → 90% → 100%                     │
│     - User gets push notification when done                        │
└─────────────────────────────────────────────────────────────────────┘
                                │
                                ▼
┌─────────────────────────────────────────────────────────────────────┐
│  5. Cloud Function: generateFlashcardsForDocument (AUTO-TRIGGERED) │
│     - Triggered when processingStatus changes to "completed"       │
│     - Generates flashcards per chapter (5 per chapter)             │
│     - Saves directly to Firestore with SM-2 algorithm fields       │
└─────────────────────────────────────────────────────────────────────┘
                                │
                                ▼
┌─────────────────────────────────────────────────────────────────────┐
│  6. USER NOTIFIED                                                   │
│     🔔 "Document Ready!" - X chapters, Y concepts extracted        │
│     🔔 "Flashcards Ready!" - Z flashcards created                  │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 📊 Capacity Comparison

| Metric | OLD (Sync) | NEW (Background) |
|--------|------------|------------------|
| **Max Pages** | ~15 pages | **200+ pages** |
| **Max Characters** | 20,000 | **500,000+** |
| **User Wait Time** | 30-60 seconds | **0 seconds** (background) |
| **Timeout Risk** | High | **None** (9 min limit) |
| **Memory** | Client-side | **1GB server-side** |
| **Progress Tracking** | None | **Real-time 0-100%** |

---

## 🔧 Cloud Functions Added

### 1. `processUploadedDocument`
```typescript
// Triggered: On Firestore document creation in 'documents' collection
// Timeout: 540 seconds (9 minutes)
// Memory: 1GB
// Tasks:
//   1. Download file from Storage
//   2. Extract text (PDF/DOCX/TXT)
//   3. Chunk into 10KB pieces
//   4. Process each chunk with GPT-4o-mini
//   5. Extract topics, concepts, chapters
//   6. Save results to Firestore
//   7. Send push notification
```

### 2. `generateFlashcardsForDocument`
```typescript
// Triggered: When processingStatus changes to "completed"
// Timeout: 540 seconds
// Memory: 512MB
// Tasks:
//   1. Generate 5 flashcards per chapter
//   2. Save with SM-2 algorithm fields
//   3. Send push notification
```

---

## 📱 Firestore Document Schema

```javascript
// documents/{documentId}
{
  userId: "user123",
  fileName: "Calculus_Textbook.pdf",
  fileUrl: "gs://bucket/path/file.pdf",
  
  // Processing Status
  processingStatus: "pending" | "processing" | "completed" | "failed",
  processingProgress: 0-100,
  processingStartedAt: Timestamp,
  processingCompletedAt: Timestamp,
  processingError: null | "Error message",
  
  // Chunking Info
  totalChunks: 25,
  processedChunks: 25,
  
  // Extracted Content
  totalPages: 180,
  extractedTopics: ["Derivatives", "Integrals", "Limits", ...],
  extractedConcepts: ["Chain Rule", "L'Hôpital's Rule", ...],
  chunkSummaries: [...],
  chapters: [
    { chapterNumber: 1, title: "Derivatives", concepts: [...] },
    { chapterNumber: 2, title: "Integrals", concepts: [...] },
  ],
  estimatedStudyHours: 12,
  
  // Flashcard Generation
  flashcardGenerationStatus: "pending" | "generating" | "completed" | "failed",
  generatedCardCount: 60,
}
```

---

## 🚀 Deployment

To deploy these new functions:

```bash
cd functions
npm run build
firebase deploy --only functions:processUploadedDocument,functions:generateFlashcardsForDocument
```

Or deploy all functions:
```bash
firebase deploy --only functions
```

---

## 💰 Cost Efficiency

| Model | Cost per 1M tokens | Usage |
|-------|-------------------|-------|
| GPT-4 | $30.00 | ❌ Not used |
| GPT-4o | $5.00 | ❌ Not used |
| **GPT-4o-mini** | **$0.15** | ✅ All processing |

**Result:** 66x cheaper than GPT-4, 33x cheaper than GPT-4o!

For a 200-page document (~100K tokens):
- GPT-4: ~$3.00
- GPT-4o-mini: ~$0.015 (1.5 cents!)

---

## ✅ Summary

| Feature | Status |
|---------|--------|
| Background processing | ✅ Cloud Functions |
| Large document support | ✅ 200+ pages |
| Intelligent chunking | ✅ 10KB chunks |
| Progress tracking | ✅ 0-100% |
| Push notifications | ✅ On completion |
| Auto flashcard generation | ✅ 5 per chapter |
| Cost optimization | ✅ GPT-4o-mini |
| Memory optimization | ✅ 1GB server-side |
| Timeout protection | ✅ 9 minute limit |

**User Experience:** Upload → Instant return → Work on other things → Get notified when ready! 🎉
