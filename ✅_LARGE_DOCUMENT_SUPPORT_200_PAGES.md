# ✅ Large Document Support (200+ Pages) + AI Anti-Hallucination

## Summary
Enhanced course generation pipeline to handle massive documents (200+ pages / 50,000+ words) with intelligent model routing, chunked processing, **and comprehensive AI validation to prevent hallucinations**.

## 🛡️ Anti-Hallucination & Quality Assurance

### New: AIValidation Utility (`lib/utils/ai_validation.dart`)

#### Safe JSON Parsing
- Handles markdown code blocks (```json...```)
- Cleans extra text before/after JSON
- Fixes trailing commas and malformed JSON
- Validates expected types (array vs object)

#### Flashcard Validation
- **Required fields check**: concept, conceptNotes, question, options, correctAnswer
- **Options validation**: Must be 4 unique, plausible choices
- **correctAnswer validation**: Must be 0-3 index
- **Duplicate detection**: Flags identical options
- **Quality scoring** (0-100 points):
  - Concept name quality (10 pts)
  - ConceptNotes length & depth (25 pts)
  - Example quality (15 pts)
  - Question quality (15 pts)
  - Options quality & variety (20 pts)
  - Explanation quality (15 pts)

#### Hallucination Detection
- Detects AI self-references ("As an AI...", "I cannot access...")
- Flags unverifiable date claims
- Compares generated terms against source content
- Warns if 30%+ of key terms not found in source

#### Quality Enforcement
- Minimum quality score threshold (default: 50/100)
- Low-quality flashcards filtered out
- Detailed logging of rejected cards

### Integration Points
```dart
// Safe JSON parsing
final parsed = AIValidation.safeJsonParse(response, isArray: true);

// Validate flashcards
final validated = AIValidation.validateFlashcards(parsed);

// Enforce quality threshold
final quality = AIValidation.enforceQualityThreshold(validated, minScore: 50);

// Check for hallucinations
final warnings = AIValidation.checkForHallucinations(content, sourceContent: source);
```

## AI Model Configuration

### For Large Documents (200+ pages):
- **Gemini 2.5 Flash** - 1 Million token context window
  - Used for chunked content analysis
  - Extracts key concepts from each 25K word chunk
  - Synthesizes unified course structure
  - Fast and cost-effective

### For Standard Documents (< 200 pages):
- **GPT-4 Turbo** - 128K context window
  - Quick single-pass analysis
  - Efficient for normal-sized content

### For Flashcard Generation:
- **Claude Sonnet 4.5** - 200K context window
  - High-quality educational content
  - Batch processing (15 cards per batch)
  - Dynamic count based on content length (40-150 cards)

## Processing Strategy for Large Documents

### Step 1: Document Chunking
```
200 pages → ~50,000 words → 2 chunks of 25K words each
```

### Step 2: Per-Chunk Analysis (Gemini 2.5 Flash)
For each chunk, extracts:
- Main topics
- Key concepts with definitions
- Formulas and key facts
- Chapter suggestions
- Difficulty assessment

### Step 3: Hierarchical Synthesis (Gemini 2.5 Flash)
Combines all chunk analyses into:
- 5-15 logical chapters
- 2-5 units per chapter
- Clear learning objectives
- Prerequisite ordering
- Realistic time estimates

### Step 4: Flashcard Generation (Claude Sonnet 4.5)
- 80 flashcards per lesson
- Batched generation (15 per batch)
- 30% include AI-generated diagrams
- LEARN-THEN-TEST format

## Configuration Constants

```dart
// Large document thresholds
static const int _largeDocumentThreshold = 50000;  // 50K words = ~200 pages
static const int _chunkSize = 25000;               // 25K words per chunk
static const int _maxTokensPerRequest = 16000;     // Safe output limit

// Flashcard generation
static const int _flashcardsPerLesson = 80;        // Per lesson
const batchSize = 15;                               // Per AI request
```

## Model Context Windows

| Model | Context Window | Use Case |
|-------|---------------|----------|
| Gemini 2.5 Flash | 1,000,000 tokens | Large document analysis |
| Claude Sonnet 4.5 | 200,000 tokens | Flashcard generation |
| GPT-4 Turbo | 128,000 tokens | Standard documents |

## Files Modified

1. **`lib/services/adaptive_learning_service.dart`**
   - Added `_analyzeLargeDocuments()` for chunked processing
   - Added `_analyzeStandardDocuments()` for normal documents
   - Added `_extractChunkConcepts()` for per-chunk analysis
   - Added `_synthesizeChunkSummaries()` for combining results
   - Added `_splitIntoChunks()` utility

2. **`lib/services/gemini_service.dart`**
   - Added `generateText()` method for large text processing
   - Optimized for educational content analysis
   - Uses Gemini 2.5 Flash (1M context)

3. **`lib/services/ai/claude_service.dart`**
   - `_generateFlashcardsInBatches()` for large counts
   - `_calculateContentBasedCount()` dynamic flashcard scaling
   - `_extractKeyPointsFromContent()` for batch preparation

## Example: 200-Page Textbook Processing

```
Input: 200-page Biology Textbook (~50,000 words)

Processing Flow:
1. Detect large document (50K > 50K threshold) ✓
2. Split into 2 chunks (25K words each)
3. Chunk 1: Extract key concepts (cell biology, genetics)
4. Chunk 2: Extract key concepts (evolution, ecology)
5. Synthesize: Create unified course structure
   - 8 chapters
   - 32 units
   - 120 topics
6. Generate timetable (30 lessons)
7. Generate flashcards (30 × 80 = 2,400 flashcards)
8. Generate diagrams (30% = 720 diagrams)

Output: Complete study plan ready in ~15-20 minutes
```

## Fallback Strategy

If Gemini fails:
1. Fallback to truncated content (first 50K words)
2. Use GPT-4 Turbo for analysis
3. Continue with standard pipeline

## Testing Recommendations

1. Test with 50-page document (should use GPT-4)
2. Test with 200-page document (should use Gemini + chunking)
3. Test with 500-page document (should handle 20+ chunks)
4. Monitor API costs and response times

---
*Updated: December 15, 2025*
*Status: ✅ Complete - Zero compilation errors*
