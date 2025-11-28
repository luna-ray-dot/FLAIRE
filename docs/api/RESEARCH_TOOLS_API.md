# FLAIRE Research Tools API Documentation

> Enterprise-Grade Research Management System  
> Version: 1.0.0  
> Last Updated: 2025-01-15

## Table of Contents

1. [Overview](#overview)
2. [Authentication](#authentication)
3. [Services](#services)
   - [AI Research Service](#ai-research-service)
   - [Plagiarism Detection Service](#plagiarism-detection-service)
   - [Research Cloud Service](#research-cloud-service)
   - [Offline Queue Service](#offline-queue-service)
4. [Models](#models)
5. [Error Handling](#error-handling)
6. [Rate Limiting](#rate-limiting)
7. [Security](#security)
8. [Examples](#examples)

---

## Overview

The FLAIRE Research Tools API provides comprehensive research management capabilities including:

- **AI-Powered Research Assistance**: GPT-4o integration for paper summarization, literature reviews, and research question generation
- **Plagiarism Detection**: Multi-layer analysis including phrase matching, semantic analysis, structural patterns, and statistical anomaly detection
- **Citation Management**: Full CRUD operations for citations with automatic formatting
- **Bibliography Generation**: Support for APA, MLA, Chicago, Harvard, and IEEE formats
- **Source Management**: Organize and track research sources with reliability scoring
- **Offline Support**: Queue operations for later synchronization when offline

### Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        FLAIRE Research Tools                     │
├─────────────────────────────────────────────────────────────────┤
│  UI Layer                                                        │
│  ├── ResearchToolsScreen                                         │
│  ├── SourcesTab                                                  │
│  ├── AIResearchTab                                               │
│  ├── BibliographyTab                                             │
│  └── ResearchSettingsTab                                         │
├─────────────────────────────────────────────────────────────────┤
│  Service Layer                                                   │
│  ├── AIResearchService (GPT-4o)                                  │
│  ├── PlagiarismDetectionService                                  │
│  ├── ResearchCloudService (Firestore)                            │
│  ├── OfflineQueueService (Hive)                                  │
│  └── ResearchValidator                                           │
├─────────────────────────────────────────────────────────────────┤
│  Data Layer                                                      │
│  ├── Firebase Firestore (Cloud)                                  │
│  └── Hive (Local/Offline)                                        │
└─────────────────────────────────────────────────────────────────┘
```

---

## Authentication

All API calls require Firebase Authentication. The user's UID is used to scope data access.

```dart
// Get current user
final userId = FirebaseAuth.instance.currentUser?.uid;
if (userId == null) throw AuthException('User not authenticated');
```

### Security Rules

Data is protected with owner-only access rules:

```javascript
// Firestore Security Rules
match /user_citations/{userId}/citations/{citationId} {
  allow read, write: if request.auth != null && request.auth.uid == userId;
}
```

---

## Services

### AI Research Service

Location: `lib/services/ai_research_service.dart`

The AI Research Service provides GPT-4o powered research assistance.

#### Initialize

```dart
final aiResearchService = AIResearchService();
await aiResearchService.initialize();
```

#### Methods

##### `summarizePaper()`

Generates comprehensive academic paper summaries.

```dart
Future<PaperSummary> summarizePaper({
  required String paperContent,
  String? title,
  String? abstract,
  SummaryDepth depth = SummaryDepth.detailed,
})
```

**Parameters:**
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| paperContent | String | Yes | Full text of the paper |
| title | String | No | Paper title |
| abstract | String | No | Paper abstract |
| depth | SummaryDepth | No | `brief`, `standard`, or `detailed` |

**Returns:** `PaperSummary`
```dart
class PaperSummary {
  final String title;
  final String overview;
  final String methodology;
  final List<String> keyFindings;
  final List<String> limitations;
  final String futureWork;
  final Map<String, dynamic> metadata;
}
```

**Example:**
```dart
final summary = await aiResearchService.summarizePaper(
  paperContent: 'Full paper text...',
  title: 'Machine Learning in Education',
  depth: SummaryDepth.detailed,
);

print(summary.keyFindings); // ['Finding 1', 'Finding 2', ...]
```

---

##### `generateLiteratureReview()`

Synthesizes multiple sources into a cohesive literature review.

```dart
Future<LiteratureReview> generateLiteratureReview({
  required List<SourceDocument> sources,
  required String topic,
  LiteratureReviewStyle style = LiteratureReviewStyle.thematic,
})
```

**Parameters:**
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| sources | List<SourceDocument> | Yes | List of source documents |
| topic | String | Yes | Research topic |
| style | LiteratureReviewStyle | No | `chronological`, `thematic`, `methodological` |

**Returns:** `LiteratureReview`
```dart
class LiteratureReview {
  final String introduction;
  final List<ThemeSection> themes;
  final String synthesis;
  final String gaps;
  final String conclusion;
  final List<String> suggestedCitations;
}
```

---

##### `generateResearchQuestions()`

Generates novel research questions from analyzed sources.

```dart
Future<List<ResearchQuestion>> generateResearchQuestions({
  required String topic,
  required String currentKnowledge,
  int count = 5,
  ResearchQuestionType type = ResearchQuestionType.exploratory,
})
```

**Parameters:**
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| topic | String | Yes | Research topic |
| currentKnowledge | String | Yes | Summary of existing knowledge |
| count | int | No | Number of questions to generate |
| type | ResearchQuestionType | No | `exploratory`, `descriptive`, `explanatory`, `evaluative` |

**Returns:** `List<ResearchQuestion>`
```dart
class ResearchQuestion {
  final String question;
  final String rationale;
  final String methodology;
  final List<String> relatedConcepts;
  final double noveltyScore; // 0.0 - 1.0
}
```

---

##### `analyzeSourceCredibility()`

Evaluates the reliability and credibility of a research source.

```dart
Future<CredibilityAnalysis> analyzeSourceCredibility({
  required String sourceContent,
  required String sourceType,
  String? authorInfo,
  String? publicationVenue,
})
```

**Returns:** `CredibilityAnalysis`
```dart
class CredibilityAnalysis {
  final double overallScore; // 0.0 - 1.0
  final Map<String, double> dimensionScores; // authority, accuracy, objectivity, etc.
  final List<String> strengths;
  final List<String> concerns;
  final String recommendation;
}
```

---

##### `compareSources()`

Performs cross-source comparative analysis.

```dart
Future<SourceComparison> compareSources({
  required List<SourceDocument> sources,
  List<String>? comparisonDimensions,
})
```

**Returns:** `SourceComparison`
```dart
class SourceComparison {
  final List<String> agreements;
  final List<String> contradictions;
  final List<String> uniqueContributions;
  final Map<String, String> methodologyComparison;
  final String synthesis;
}
```

---

##### `extractKeyInsights()`

Extracts and categorizes key insights from research content.

```dart
Future<KeyInsights> extractKeyInsights({
  required String content,
  InsightCategories categories = InsightCategories.all,
})
```

**Returns:** `KeyInsights`
```dart
class KeyInsights {
  final List<String> mainArguments;
  final List<String> supportingEvidence;
  final List<String> methodologicalInsights;
  final List<String> practicalImplications;
  final List<String> theoreticalContributions;
}
```

---

### Plagiarism Detection Service

Location: `lib/services/plagiarism_detection_service.dart`

Enterprise-grade plagiarism detection with multiple analysis strategies.

#### Initialize

```dart
final plagiarismService = PlagiarismDetectionService();
await plagiarismService.initialize();
```

#### Methods

##### `checkPlagiarism()`

Performs comprehensive multi-layer plagiarism analysis.

```dart
Future<PlagiarismResult> checkPlagiarism({
  required String content,
  required List<SourceDocument> referenceSources,
  PlagiarismCheckOptions? options,
})
```

**Parameters:**
| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| content | String | Yes | Text to check |
| referenceSources | List<SourceDocument> | Yes | Sources to check against |
| options | PlagiarismCheckOptions | No | Configuration options |

**Check Options:**
```dart
class PlagiarismCheckOptions {
  final bool enablePhraseMatching;     // Default: true
  final bool enableSemanticAnalysis;   // Default: true
  final bool enableStructuralAnalysis; // Default: true
  final bool enableStatisticalAnalysis;// Default: true
  final int phraseThresholdWords;      // Default: 5
  final double semanticThreshold;      // Default: 0.85
}
```

**Returns:** `PlagiarismResult`
```dart
class PlagiarismResult {
  final double overallScore;           // 0.0 - 1.0 (1.0 = high plagiarism)
  final bool isPlagiarized;            // true if score > 0.15
  final List<PlagiarismMatch> matches;
  final PhraseAnalysis phraseAnalysis;
  final SemanticAnalysis semanticAnalysis;
  final StructuralAnalysis structuralAnalysis;
  final StatisticalAnalysis statisticalAnalysis;
}
```

**Match Structure:**
```dart
class PlagiarismMatch {
  final String matchedText;
  final String sourceText;
  final String sourceId;
  final double similarity;
  final MatchType type; // phrase, semantic, structural
  final int startIndex;
  final int endIndex;
}
```

---

##### `generateDetailedReport()`

Generates a comprehensive plagiarism report.

```dart
Future<PlagiarismReport> generateDetailedReport({
  required PlagiarismResult result,
  ReportFormat format = ReportFormat.detailed,
})
```

**Returns:** `PlagiarismReport`
```dart
class PlagiarismReport {
  final String summary;
  final String overallAssessment;
  final List<MatchDetail> detailedMatches;
  final Map<String, double> categoryBreakdown;
  final List<String> recommendations;
  final String conclusion;
}
```

---

#### Analysis Types

| Analysis Type | Description | Threshold |
|---------------|-------------|-----------|
| Phrase Matching | N-gram comparison (3-gram, 5-gram) | 5+ consecutive words |
| Semantic Analysis | AI-powered meaning comparison | 85% similarity |
| Structural Analysis | Document structure patterns | Pattern matching |
| Statistical Analysis | Writing style anomalies | Standard deviations |

---

### Research Cloud Service

Location: `lib/services/research_cloud_service.dart`

Manages research data persistence with Firebase Firestore.

#### Initialize

```dart
final researchService = ResearchCloudService();
```

#### Citation Methods

##### `addCitation()`

```dart
Future<String> addCitation({
  required String title,
  required String author,
  required String source,
  required int year,
  String? url,
  String? notes,
})
```

**Validation:**
- Title: Max 500 characters
- Author: Max 200 characters
- URL: Max 2000 characters, must be valid format
- Notes: Max 10,000 characters
- All fields sanitized against XSS/injection

**Returns:** Document ID of created citation

---

##### `getCitations()`

```dart
Stream<List<Citation>> getCitations()
```

**Returns:** Real-time stream of user's citations

---

##### `updateCitation()`

```dart
Future<void> updateCitation(String citationId, Map<String, dynamic> data)
```

---

##### `deleteCitation()`

```dart
Future<void> deleteCitation(String citationId)
```

---

#### Source Methods

##### `addResearchSource()` / `addSource()`

```dart
Future<String> addResearchSource({
  required String title,
  required String sourceType,
  required String url,
  String? description,
  double reliability = 0.5,
  List<String>? tags,
})
```

---

##### `getResearchSources()` / `getSources()`

```dart
Stream<List<ResearchSource>> getResearchSources()
```

---

#### Bibliography Methods

##### `addBibliographyEntry()`

```dart
Future<String> addBibliographyEntry({
  required String title,
  required String author,
  required String source,
  required int year,
  String? url,
})
```

---

##### `getBibliographyEntries()` / `getBibliography()`

```dart
Stream<List<BibliographyEntry>> getBibliographyEntries()
```

---

##### `formatCitation()`

```dart
String formatCitation(Citation citation, CitationFormat format)
```

**Formats:**
- `CitationFormat.apa` - APA 7th Edition
- `CitationFormat.mla` - MLA 9th Edition
- `CitationFormat.chicago` - Chicago Manual of Style
- `CitationFormat.harvard` - Harvard Referencing
- `CitationFormat.ieee` - IEEE Citation Format

**Example:**
```dart
final formatted = researchService.formatCitation(
  citation,
  CitationFormat.apa,
);
// Output: "Smith, J. (2024). Machine Learning. Journal of AI, 15(3), 45-67."
```

---

#### Settings Methods

##### `saveResearchSettings()`

```dart
Future<void> saveResearchSettings(Map<String, dynamic> settings)
```

---

##### `getResearchSettings()`

```dart
Future<ResearchSettings> getResearchSettings()
```

---

### Offline Queue Service

Location: `lib/services/offline_queue_service.dart`

Manages offline operation queuing with automatic synchronization.

#### Initialize

```dart
final offlineQueue = OfflineQueueService();
await offlineQueue.initialize();
```

#### Methods

##### `queueOperation()`

```dart
Future<String> queueOperation({
  required OfflineOperationType type,
  required String collection,
  required Map<String, dynamic> data,
  bool priority = false,
})
```

**Research Operation Types:**
```dart
enum OfflineOperationType {
  // Research Operations
  citationCreate,
  citationUpdate,
  citationDelete,
  sourceCreate,
  sourceUpdate,
  sourceDelete,
  bibliographyCreate,
  bibliographyUpdate,
  bibliographyDelete,
  researchSettingsUpdate,
  // ... other types
}
```

**Example:**
```dart
await offlineQueue.queueOperation(
  type: OfflineOperationType.citationCreate,
  collection: 'user_citations',
  data: {
    'userId': userId,
    'title': 'Paper Title',
    'author': 'Author Name',
    'year': 2024,
  },
  priority: true,
);
```

---

##### `syncPendingOperations()`

```dart
Future<SyncResult> syncPendingOperations()
```

**Returns:** `SyncResult`
```dart
class SyncResult {
  final int totalProcessed;
  final int successful;
  final int failed;
  final List<String> failedIds;
}
```

---

##### `getQueueStatus()`

```dart
QueueStatus getQueueStatus()
```

**Returns:**
```dart
class QueueStatus {
  final int pendingCount;
  final int totalQueued;
  final int successfullySynced;
  final int failedOperations;
  final bool isOnline;
  final bool isSyncing;
}
```

---

##### Event Stream

```dart
Stream<SyncEvent> get syncEvents
```

**Event Types:**
```dart
enum SyncEventType {
  queueAdded,
  syncStarted,
  syncCompleted,
  syncFailed,
  operationSuccess,
  operationFailed,
  connectivityChanged,
}
```

---

## Models

### Citation

```dart
class Citation {
  final String id;
  final String title;
  final String author;
  final String source;
  final int year;
  final String? url;
  final String? notes;
  final DateTime createdAt;
  final DateTime? updatedAt;
}
```

### ResearchSource

```dart
class ResearchSource {
  final String id;
  final String title;
  final String sourceType;  // journal, book, website, etc.
  final String url;
  final String? description;
  final double reliability;  // 0.0 - 1.0
  final List<String> tags;
  final DateTime addedAt;
}
```

### BibliographyEntry

```dart
class BibliographyEntry {
  final String id;
  final String title;
  final String author;
  final String source;
  final int year;
  final String? url;
  final CitationFormat format;
}
```

### ResearchSettings

```dart
class ResearchSettings {
  final CitationFormat preferredFormat;
  final bool autoSave;
  final bool enableAI;
  final int syncFrequency;  // minutes
  final bool offlineMode;
  final Map<String, dynamic> customSettings;
}
```

---

## Error Handling

### Error Types

```dart
class ResearchException implements Exception {
  final String code;
  final String message;
  final dynamic details;
}

// Error Codes
const String ERROR_VALIDATION = 'VALIDATION_ERROR';
const String ERROR_RATE_LIMIT = 'RATE_LIMIT_EXCEEDED';
const String ERROR_AUTH = 'AUTHENTICATION_REQUIRED';
const String ERROR_NOT_FOUND = 'RESOURCE_NOT_FOUND';
const String ERROR_PERMISSION = 'PERMISSION_DENIED';
const String ERROR_AI_FAILED = 'AI_PROCESSING_FAILED';
const String ERROR_NETWORK = 'NETWORK_ERROR';
```

### Handling Errors

```dart
try {
  await researchService.addCitation(...);
} on ResearchException catch (e) {
  switch (e.code) {
    case ERROR_VALIDATION:
      showValidationError(e.message);
      break;
    case ERROR_RATE_LIMIT:
      showRateLimitWarning();
      break;
    default:
      showGenericError(e.message);
  }
}
```

---

## Rate Limiting

| Operation Type | Limit | Window |
|----------------|-------|--------|
| Standard Operations | 60 | 1 minute |
| AI Operations | 20 | 1 minute |
| Plagiarism Checks | 10 | 1 minute |
| Bulk Operations | 5 | 1 minute |

### Rate Limit Response

When rate limited, operations return:
```dart
ValidationResult(
  isValid: false,
  errors: ['Rate limit exceeded (60 operations per minute)'],
)
```

---

## Security

### Input Validation

All inputs are validated for:

1. **Length Limits**
   - Title: 500 characters
   - Author: 200 characters
   - URL: 2000 characters
   - Notes/Content: 10,000 characters

2. **Format Validation**
   - URLs must be valid HTTP/HTTPS
   - Years must be reasonable (1800-2100)
   - Email format validation where applicable

3. **Sanitization**
   - XSS attack prevention
   - Script tag removal
   - HTML entity encoding
   - SQL/NoSQL injection pattern detection

### Firestore Security Rules

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Research Collections - Owner Only
    match /user_citations/{userId}/citations/{citationId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    match /user_research_sources/{userId}/sources/{sourceId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    match /user_bibliography/{userId}/entries/{entryId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    match /user_research_settings/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    match /research_suggestions/{suggestionId} {
      allow read: if request.auth != null;
      allow write: if false; // Admin only
    }
  }
}
```

---

## Examples

### Complete Research Workflow

```dart
// 1. Initialize services
final aiResearch = AIResearchService();
final plagiarism = PlagiarismDetectionService();
final cloudService = ResearchCloudService();
final offlineQueue = OfflineQueueService();

await Future.wait([
  aiResearch.initialize(),
  plagiarism.initialize(),
  offlineQueue.initialize(),
]);

// 2. Add a new source
final sourceId = await cloudService.addResearchSource(
  title: 'Machine Learning in Education',
  sourceType: 'journal',
  url: 'https://example.com/paper.pdf',
  description: 'Comprehensive review of ML applications',
  reliability: 0.9,
  tags: ['machine learning', 'education', 'AI'],
);

// 3. Generate AI summary
final summary = await aiResearch.summarizePaper(
  paperContent: paperText,
  title: 'Machine Learning in Education',
  depth: SummaryDepth.detailed,
);

// 4. Check for plagiarism
final plagiarismResult = await plagiarism.checkPlagiarism(
  content: myWriting,
  referenceSources: sources,
);

if (plagiarismResult.isPlagiarized) {
  final report = await plagiarism.generateDetailedReport(
    result: plagiarismResult,
  );
  print(report.recommendations);
}

// 5. Add citation
final citationId = await cloudService.addCitation(
  title: 'Machine Learning in Education',
  author: 'Smith, J.',
  source: 'Journal of AI',
  year: 2024,
  url: 'https://example.com/paper.pdf',
);

// 6. Generate formatted bibliography
final formatted = cloudService.formatCitation(
  citation,
  CitationFormat.apa,
);

// 7. Handle offline
if (!offlineQueue.isOnline) {
  await offlineQueue.queueOperation(
    type: OfflineOperationType.citationCreate,
    collection: 'user_citations',
    data: citationData,
  );
}
```

### Offline-First Pattern

```dart
class ResearchRepository {
  final ResearchCloudService _cloudService;
  final OfflineQueueService _offlineQueue;
  
  Future<void> addCitation(Citation citation) async {
    if (_offlineQueue.isOnline) {
      try {
        await _cloudService.addCitation(...);
      } catch (e) {
        await _queueForLater(citation);
      }
    } else {
      await _queueForLater(citation);
    }
  }
  
  Future<void> _queueForLater(Citation citation) async {
    await _offlineQueue.queueOperation(
      type: OfflineOperationType.citationCreate,
      collection: 'user_citations',
      data: citation.toJson(),
      priority: true,
    );
  }
}
```

---

## Testing

### Unit Tests

Location: `test/utils/research_validator_test.dart`

```bash
# Run all research tests
flutter test test/utils/research_validator_test.dart

# Run with coverage
flutter test --coverage test/utils/
```

### Test Coverage

| Component | Coverage |
|-----------|----------|
| ResearchValidator | 100% (40 tests) |
| AIResearchService | TBD |
| PlagiarismDetectionService | TBD |
| ResearchCloudService | TBD |

---

## Changelog

### v1.0.0 (2025-01-15)

- Initial release
- AI Research Service with GPT-4o integration
- Multi-layer plagiarism detection
- Full CRUD for citations, sources, bibliography
- Offline queue support
- Enterprise validation (40 unit tests)
- Firestore security rules
- Rate limiting (60 ops/min)

---

## Support

For issues or feature requests, please contact the FLAIRE development team.

**Documentation Version:** 1.0.0  
**API Version:** 1.0.0  
**Last Updated:** January 15, 2025
