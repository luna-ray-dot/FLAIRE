# 📋 PODCAST FEATURE DEEP ANALYSIS & GOOGLE PODCAST API MIGRATION GUIDE

**Date:** January 11, 2026  
**Purpose:** Complete analysis of the podcast feature for migration from ElevenLabs to Google NotebookLM Podcast API

---

## 📁 COMPLETE FILE STRUCTURE

### 1. Services Layer (`lib/services/podcast/`) - 30 Files

| File | Lines | Purpose | Migration Impact |
|------|-------|---------|------------------|
| `podcast_generation_service.dart` | 3,455 | **Main orchestrator** - handles entire podcast generation pipeline | 🔴 MAJOR REWRITE |
| `podcast_service.dart` | 343 | High-level service interface, triggers generation | 🟡 MINOR CHANGES |
| `voice_library.dart` | 519 | ElevenLabs voice definitions and selection | 🔴 REMOVE/REPLACE |
| `google_tts_service.dart` | 236 | Google Cloud TTS fallback | 🔴 REPLACE with Podcast API |
| `enhanced_tts_service.dart` | 678 | SSML/prosody enhancement for TTS | 🔴 MAY REMOVE (Google handles) |
| `rag_service.dart` | 514 | RAG pipeline for semantic search | 🟢 KEEP (context preparation) |
| `transcript_service.dart` | ~200 | Transcript export (TXT, SRT, PDF) | 🟢 KEEP |
| `show_notes_service.dart` | ~300 | AI-generated show notes | 🟢 KEEP (post-processing) |
| `audio_mixing_service.dart` | ~400 | FFmpeg audio mixing/enhancement | 🟡 KEEP (optional enhancement) |
| `chapter_generation_service.dart` | ~300 | AI chapter detection | 🟢 KEEP (post-processing) |
| `podcast_notification_service.dart` | ~200 | Push notifications for progress | 🟢 KEEP |
| `podcast_download_service.dart` | ~150 | Download handling | 🟢 KEEP |
| `podcast_analytics_service.dart` | ~200 | Usage analytics | 🟢 KEEP |
| `podcast_audio_handler.dart` | ~300 | Audio playback handler | 🟢 KEEP |
| `content_analysis_service.dart` | ~250 | Document theme analysis | 🟢 KEEP |
| `document_synthesis_service.dart` | ~300 | Multi-doc synthesis | 🟢 KEEP |
| `vector_store_service.dart` | ~400 | Pinecone vector storage | 🟢 KEEP |
| `enhanced_chunking_service.dart` | ~300 | Semantic text chunking | 🟢 KEEP |
| `knowledge_extraction_service.dart` | ~350 | Entity/fact extraction | 🟢 KEEP |
| `reranking_service.dart` | ~250 | Search result reranking | 🟢 KEEP |
| `rag_script_generation_service.dart` | ~400 | RAG-enhanced script gen | 🟡 MODIFY (simpler focus) |
| `ocr_service.dart` | ~300 | OCR for images/scanned PDFs | 🟢 KEEP |
| `transcription_service.dart` | ~400 | YouTube/audio transcription | 🟢 KEEP |
| `web_scraping_service.dart` | ~250 | Web page content extraction | 🟢 KEEP |
| `embedding_cache_service.dart` | ~200 | Embedding caching | 🟢 KEEP |
| `script_humanization_service.dart` | ~300 | Natural speech patterns | 🟡 MAY REMOVE (Google handles) |
| `favorite_service.dart` | ~100 | Podcast favorites | 🟢 KEEP |
| `playlist_service.dart` | ~200 | Playlist management | 🟢 KEEP |
| `sleep_timer_service.dart` | ~100 | Sleep timer | 🟢 KEEP |

### 2. Models (`lib/models/podcast/`) - 5 Files

| File | Purpose | Migration Impact |
|------|---------|------------------|
| `podcast.dart` | Main Podcast model, enums | 🟡 MODIFY enums |
| `podcast_enhanced.dart` | VoiceProfile, PodcastChapter, ShowNotes, etc. | 🟡 MODIFY/SIMPLIFY |
| `podcast_analytics.dart` | Analytics data model | 🟢 KEEP |
| `podcast_error.dart` | Error types/exceptions | 🟡 UPDATE error types |
| `podcast_playlist.dart` | Playlist model | 🟢 KEEP |

### 3. Screens (`lib/screens/podcast/`) - 8 Files

| File | Lines | Purpose | Migration Impact |
|------|-------|---------|------------------|
| `enhanced_podcast_generator_screen.dart` | 854 | Main generation UI with options | 🟡 SIMPLIFY voice/options |
| `podcast_generator_screen.dart` | 0 | Empty (deprecated?) | 🔴 REMOVE |
| `podcast_library_screen.dart` | 1,139 | Library with search/filter | 🟢 KEEP |
| `enhanced_podcast_player_screen.dart` | 738 | Full player with chapters | 🟢 KEEP |
| `podcast_player_screen.dart` | ~400 | Basic player | 🟢 KEEP |
| `podcast_analytics_screen.dart` | ~300 | Analytics dashboard | 🟢 KEEP |
| `podcast_generation_progress_screen.dart` | ~500 | Progress with stages | 🟡 UPDATE stages |
| `podcast_playlist_screen.dart` | ~400 | Playlist view | 🟢 KEEP |

### 4. Config Files

| File | Purpose | Migration Impact |
|------|---------|------------------|
| `lib/config/ai_config.dart` | AI model configuration | 🟡 ADD Google Podcast API |
| `lib/config/environment_config.dart` | Env variables | 🟡 UPDATE keys |
| `lib/config/rate_limiting_config.dart` | Rate limits | 🟡 UPDATE for Google API |
| `.env` | API keys | 🔴 REMOVE ElevenLabs, ADD Google |

### 5. Widgets

| File | Purpose | Migration Impact |
|------|---------|------------------|
| `lib/widgets/v3_alpha_voice_selector.dart` | ElevenLabs voice preview | 🔴 REMOVE |
| `lib/widgets/ai_tutor/voice_selector_widget.dart` | Voice selection for AI tutor | 🟡 UPDATE |

---

## 🔄 CURRENT PODCAST GENERATION FLOW

```
┌─────────────────────────────────────────────────────────────────────┐
│                        CURRENT ARCHITECTURE                          │
├─────────────────────────────────────────────────────────────────────┤
│                                                                       │
│  ┌─────────────────┐                                                 │
│  │ Document Input  │ PDF, DOCX, TXT, YouTube, Audio, Web, Images    │
│  └────────┬────────┘                                                 │
│           │                                                          │
│           ▼                                                          │
│  ┌─────────────────┐                                                 │
│  │ Text Extraction │ OCR, Transcription, Web Scraping               │
│  └────────┬────────┘                                                 │
│           │                                                          │
│           ▼                                                          │
│  ┌─────────────────┐                                                 │
│  │  RAG Pipeline   │ Chunking → Embeddings → Vector Store           │
│  └────────┬────────┘                                                 │
│           │                                                          │
│           ▼                                                          │
│  ┌─────────────────┐                                                 │
│  │ Content Analysis│ Theme detection, Entity extraction             │
│  └────────┬────────┘                                                 │
│           │                                                          │
│           ▼                                                          │
│  ┌─────────────────┐                                                 │
│  │ Script Generation│ Gemini 2.0 Flash → Conversational script      │
│  └────────┬────────┘                                                 │
│           │                                                          │
│           ▼                                                          │
│  ┌─────────────────┐                                                 │
│  │ Script Humanize │ Add "um", "uh", emotions, cross-talk           │
│  └────────┬────────┘                                                 │
│           │                                                          │
│           ▼                                                          │
│  ┌─────────────────┐     ┌─────────────────┐                        │
│  │ ElevenLabs TTS  │────▶│ Google TTS      │ (Fallback)             │
│  │ (Primary)       │     │ (Secondary)     │                        │
│  └────────┬────────┘     └────────┬────────┘                        │
│           │                       │                                  │
│           └───────────┬───────────┘                                  │
│                       ▼                                              │
│  ┌─────────────────────────────────────────┐                        │
│  │ Audio Processing (FFmpeg)               │                        │
│  │ - Segment combining with crossfades     │                        │
│  │ - Overlap mixing for natural dialogue   │                        │
│  │ - Background music mixing               │                        │
│  │ - Audio quality enhancement             │                        │
│  └────────┬────────────────────────────────┘                        │
│           │                                                          │
│           ▼                                                          │
│  ┌─────────────────┐                                                 │
│  │ Post-Processing │ Chapters, Show Notes, Transcript               │
│  └────────┬────────┘                                                 │
│           │                                                          │
│           ▼                                                          │
│  ┌─────────────────┐                                                 │
│  │ Firebase Upload │ Storage → Firestore metadata                   │
│  └─────────────────┘                                                 │
│                                                                       │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 🆕 GOOGLE NOTEBOOKLM PODCAST API

### API Overview

**Base URL:** `https://discoveryengine.googleapis.com/v1`

**Endpoint:** `POST /projects/{PROJECT_ID}/locations/global/podcasts`

### Request Format

```json
{
  "podcastConfig": {
    "focus": "Explain the key concepts in simple terms for a general audience",
    "length": "STANDARD",  // "SHORT" (4-5 min) or "STANDARD" (~10 min)
    "languageCode": "en-US"  // BCP47 language tag
  },
  "contexts": [
    {
      "text": "Plain text content from documents..."
    },
    {
      "blob": {
        "mimeType": "application/pdf",
        "data": "base64_encoded_content..."
      }
    }
  ],
  "title": "My Podcast Episode",
  "description": "A description of what this podcast covers"
}
```

### Response (Long-Running Operation)

```json
{
  "name": "projects/123456/locations/global/operations/create-podcast-54321",
  "metadata": {
    "@type": "type.googleapis.com/google.cloud.discoveryengine.v1.CreatePodcastMetadata"
  },
  "done": false
}
```

### Polling Operation Status

```bash
curl -X GET \
  -H "Authorization: Bearer $(gcloud auth print-access-token)" \
  "https://discoveryengine.googleapis.com/v1/{OPERATION_NAME}"
```

### Downloading Completed Podcast

```bash
curl -v \
  -H "Authorization: Bearer $(gcloud auth print-access-token)" \
  "https://discoveryengine.googleapis.com/v1/{OPERATION_NAME}:download?alt=media" \
  --output podcast.mp3 -L
```

### Key Specifications

| Feature | Specification |
|---------|---------------|
| **Input Types** | Text, Images, Audio, Video |
| **Max Context** | 100,000 tokens |
| **Output Format** | MP3 |
| **Length Options** | SHORT (4-5 min), STANDARD (~10 min) |
| **Languages** | BCP47 language codes (default: English) |
| **Processing** | Long-running operation (few minutes) |

### Prerequisites

1. **Google Cloud Project** with Discovery Engine API enabled
2. **IAM Role:** `roles/discoveryengine.podcastApiUser` (Podcast API User)
3. **Access:** Currently available to select Google Cloud customers (contact sales)

---

## 🎯 PROPOSED NEW ARCHITECTURE

```
┌─────────────────────────────────────────────────────────────────────┐
│                     NEW ARCHITECTURE (Google Podcast API)            │
├─────────────────────────────────────────────────────────────────────┤
│                                                                       │
│  ┌─────────────────┐                                                 │
│  │ Document Input  │ PDF, DOCX, TXT, YouTube, Audio, Web, Images    │
│  └────────┬────────┘                                                 │
│           │                                                          │
│           ▼                                                          │
│  ┌─────────────────┐                                                 │
│  │ Text Extraction │ OCR, Transcription, Web Scraping  [KEEP]       │
│  └────────┬────────┘                                                 │
│           │                                                          │
│           ▼                                                          │
│  ┌─────────────────┐                                                 │
│  │ Context Prep    │ Summarize if > 100K tokens        [SIMPLIFIED] │
│  └────────┬────────┘                                                 │
│           │                                                          │
│           ▼                                                          │
│  ┌─────────────────────────────────────────────────────────────────┐│
│  │                    GOOGLE PODCAST API                            ││
│  │  ┌───────────────────────────────────────────────────────────┐  ││
│  │  │  POST /projects/{id}/locations/global/podcasts            │  ││
│  │  │  - podcastConfig: focus, length, languageCode             │  ││
│  │  │  - contexts: text and/or blob data                        │  ││
│  │  │  - title, description                                     │  ││
│  │  └───────────────────────────────────────────────────────────┘  ││
│  │                          │                                       ││
│  │                          ▼                                       ││
│  │  ┌───────────────────────────────────────────────────────────┐  ││
│  │  │  Long-Running Operation                                   │  ││
│  │  │  - Poll for status                                        │  ││
│  │  │  - Typically completes in 2-5 minutes                     │  ││
│  │  └───────────────────────────────────────────────────────────┘  ││
│  │                          │                                       ││
│  │                          ▼                                       ││
│  │  ┌───────────────────────────────────────────────────────────┐  ││
│  │  │  Download MP3                                             │  ││
│  │  │  GET /{OPERATION_NAME}:download?alt=media                 │  ││
│  │  └───────────────────────────────────────────────────────────┘  ││
│  └─────────────────────────────────────────────────────────────────┘│
│           │                                                          │
│           ▼                                                          │
│  ┌─────────────────┐                                                 │
│  │ Post-Processing │ (Optional)                         [KEEP]      │
│  │ - Background Music                                                │
│  │ - Audio Enhancement                                               │
│  └────────┬────────┘                                                 │
│           │                                                          │
│           ▼                                                          │
│  ┌─────────────────┐                                                 │
│  │ AI Post-Process │ Gemini-based                       [KEEP]      │
│  │ - Chapter Detection (from audio/transcript)                      │
│  │ - Show Notes Generation                                           │
│  │ - Transcript Generation                                           │
│  └────────┬────────┘                                                 │
│           │                                                          │
│           ▼                                                          │
│  ┌─────────────────┐                                                 │
│  │ Firebase Upload │ Storage → Firestore metadata       [KEEP]      │
│  └─────────────────┘                                                 │
│                                                                       │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 📝 DETAILED MIGRATION PLAN

### Phase 1: Create Google Podcast API Service

**New File:** `lib/services/podcast/google_podcast_api_service.dart`

```dart
/// Google NotebookLM Podcast API Service
/// 
/// Generates podcasts using Google's Discovery Engine Podcast API
/// Similar quality to NotebookLM audio overviews
class GooglePodcastApiService {
  // API Configuration
  static const String _baseUrl = 'https://discoveryengine.googleapis.com/v1';
  
  // Project configuration (from .env)
  final String _projectId;
  final String _accessToken; // OAuth2 or service account
  
  // Methods:
  // - generatePodcast(contexts, config) → operationName
  // - pollOperation(operationName) → status
  // - downloadPodcast(operationName) → audioBytes
  // - cancelOperation(operationName)
}
```

### Phase 2: Update Podcast Generation Service

**File:** `lib/services/podcast/podcast_generation_service.dart`

Changes required:
1. Replace ElevenLabs TTS calls with Google Podcast API
2. Remove script generation (Google handles internally)
3. Remove humanization (Google handles internally)
4. Simplify to: Extract → Prepare Context → Call API → Post-process

### Phase 3: Update Models

**File:** `lib/models/podcast/podcast.dart`

```dart
// Update PodcastQuality enum
enum PodcastQuality {
  standard;  // Only one option now (Google Podcast API)
  
  String get displayName => 'NotebookLM Quality';
  String get description => 'Google AI-generated podcast';
  String get provider => 'Google Podcast API';
}

// Update PodcastLength enum  
enum PodcastLength {
  short,    // 4-5 minutes (Google SHORT)
  standard; // ~10 minutes (Google STANDARD)
  
  // Note: No "long" option - Google API limitation
}
```

### Phase 4: Simplify Generator Screen

**File:** `lib/screens/podcast/enhanced_podcast_generator_screen.dart`

Changes:
1. Remove voice selection (Google uses its own voices)
2. Simplify to: length selection + focus/topic input
3. Keep document picker functionality

### Phase 5: Update Environment/Config

**File:** `.env`

```bash
# REMOVE
# ELEVENLABS_API_KEY=...

# ADD
GOOGLE_CLOUD_PROJECT_ID=your-project-id
GOOGLE_CLOUD_SERVICE_ACCOUNT_JSON=path/to/service-account.json
# OR
GOOGLE_CLOUD_ACCESS_TOKEN=your-access-token
```

### Phase 6: Clean Up

Remove/deprecate:
- `voice_library.dart` (ElevenLabs voices)
- `v3_alpha_voice_selector.dart` widget
- ElevenLabs-specific code in generation service
- `enhanced_tts_service.dart` (may keep for other features)

---

## ⚠️ CRITICAL CONSIDERATIONS

### 1. API Access Requirement

> **Important:** Access to the Podcast API is available to select Google Cloud customers. To find out more or sign up to use this feature, contact your Google Cloud sales representative.

**Action Required:** Before implementing, you must:
1. Contact Google Cloud sales to request access
2. Get the Discovery Engine API enabled for your project
3. Obtain the Podcast API User role

### 2. Feature Differences

| Feature | Current (ElevenLabs) | Google Podcast API |
|---------|---------------------|-------------------|
| Voice Selection | 16+ custom voices | No control (Google chooses) |
| Podcast Length | Short/Average/Long (3-20 min) | Short/Standard (4-10 min) |
| Tone Control | 7 tones (casual, professional, etc.) | Focus prompt only |
| Voice Style | Narrator/Conversation/Panel/Interview | Conversation only (2 hosts) |
| Script Access | Full script visible | No script access |
| Processing | Client-side (real-time progress) | Server-side (async polling) |
| Cost | ~$2.64 per 10-min podcast | TBD (Enterprise pricing) |

### 3. What You Lose

- ❌ Custom voice selection
- ❌ Long podcasts (15-20 min)
- ❌ Tone/style customization
- ❌ Real-time progress updates
- ❌ Script access for customization
- ❌ Emotion/prosody control

### 4. What You Gain

- ✅ NotebookLM-quality audio (proven best-in-class)
- ✅ Simpler implementation (Google handles TTS)
- ✅ No ElevenLabs API costs
- ✅ Multi-modal input support (images, video, audio)
- ✅ Enterprise support from Google
- ✅ Reduced client-side processing

---

## 🔧 IMPLEMENTATION PRIORITY

### HIGH PRIORITY (Must Do)
1. Get API access from Google Cloud
2. Create `GooglePodcastApiService`
3. Update `PodcastGenerationService` core flow
4. Update models (enums, preferences)
5. Update generator screen UI

### MEDIUM PRIORITY (Should Do)
1. Add operation polling with proper progress UI
2. Implement error handling for API failures
3. Update progress screen for async flow
4. Add fallback mechanism (if API fails)

### LOW PRIORITY (Nice to Have)
1. Keep background music as post-processing option
2. Maintain chapter detection from generated audio
3. Preserve show notes generation
4. Keep transcript export functionality

---

## 📊 ESTIMATED EFFORT

| Component | Effort | Complexity |
|-----------|--------|------------|
| Google Podcast API Service | 2-3 days | Medium |
| Generation Service Rewrite | 3-4 days | High |
| Model Updates | 1 day | Low |
| Screen Updates | 2 days | Medium |
| Testing & Debugging | 3-4 days | High |
| Documentation | 1 day | Low |
| **Total** | **12-15 days** | - |

---

## 📋 NEXT STEPS

1. **Contact Google Cloud Sales** to request Podcast API access
2. **Set up GCP Project** with Discovery Engine API
3. **Create service account** with Podcast API User role
4. **Begin implementation** with new API service
5. **Test with sample documents** to validate quality
6. **Migrate incrementally** (keep ElevenLabs as fallback initially)
7. **Remove ElevenLabs** once Google API is stable

---

---

## 🔒 FIRESTORE & STORAGE RULES

### Firestore Collections

**`/podcasts/{podcastId}`** - Main podcast storage
```javascript
// Read: Authenticated users can read their own podcasts
allow read: if isAuthenticated() && resource.data.userId == request.auth.uid;

// Create: Requires userId, title, status fields
allow create: if isAuthenticated() && 
  request.resource.data.userId == request.auth.uid &&
  request.resource.data.keys().hasAll(['userId', 'title', 'status']);

// Update/Delete: Owner only
allow update, delete: if isAuthenticated() && resource.data.userId == request.auth.uid;
```

**`/podcast_analytics/{analyticsId}`** - Listening analytics
```javascript
// Owner-only read/write/delete
allow read, create, update, delete: if isAuthenticated() && 
  resource.data.userId == request.auth.uid;
```

**`/podcast_generations/{generationId}`** - Generation progress tracking
```javascript
// Owner-only read/write/delete for tracking generation status
allow read, create, update, delete: if isAuthenticated() && 
  resource.data.userId == request.auth.uid;
```

**`/user_podcasts/{podcastId}`** - Alternative user podcasts collection
```javascript
// Similar rules with createdAt requirement
allow create: if isAuthenticated() && 
  request.resource.data.userId == request.auth.uid &&
  request.resource.data.keys().hasAll(['title', 'userId', 'status', 'createdAt']);
```

### Firebase Storage Rules

**`/podcasts/{userId}/{podcastId}/{fileName}`** - Audio file storage
```javascript
// Read: Owner only
allow read: if request.auth != null && request.auth.uid == userId;

// Write: Owner + audio file + max 100MB
allow write: if request.auth != null && 
  request.auth.uid == userId &&
  request.resource.size < 100 * 1024 * 1024 &&
  request.resource.contentType.matches('audio/.*');

// Delete: Owner only
allow delete: if request.auth != null && request.auth.uid == userId;
```

---

## 📱 NAVIGATION ROUTES

| Route Constant | Path | Screen |
|----------------|------|--------|
| `podcastGeneratorRoute` | `/podcast` | `EnhancedPodcastGeneratorScreen` |
| `podcastPlayerRoute` | `/podcast/player` | `PodcastPlayerScreen` |
| `podcastLibraryRoute` | `/podcast/library` | `PodcastLibraryScreen` |
| `podcastGenerationProgressRoute` | `/podcast/progress` | `PodcastGenerationProgressScreen` |
| `enhancedPodcastGeneratorRoute` | `/podcast/enhanced-generator` | `EnhancedPodcastGeneratorScreen` |
| `enhancedPodcastPlayerRoute` | `/podcast/enhanced-player` | `EnhancedPodcastPlayerScreen` |
| `podcastAnalyticsRoute` | `/podcast/analytics` | `PodcastAnalyticsScreen` |

---

## 📊 COMPLETE FILE INVENTORY

### By Category

**🔴 MAJOR CHANGES REQUIRED (5 files)**
1. `lib/services/podcast/podcast_generation_service.dart` (3,455 lines)
2. `lib/services/podcast/voice_library.dart` (519 lines)
3. `lib/services/podcast/google_tts_service.dart` (236 lines)
4. `lib/services/podcast/enhanced_tts_service.dart` (678 lines)
5. `lib/widgets/v3_alpha_voice_selector.dart`

**🟡 MINOR CHANGES REQUIRED (8 files)**
1. `lib/services/podcast/podcast_service.dart` (343 lines)
2. `lib/models/podcast/podcast.dart` (355 lines)
3. `lib/models/podcast/podcast_enhanced.dart` (709 lines)
4. `lib/models/podcast/podcast_error.dart`
5. `lib/screens/podcast/enhanced_podcast_generator_screen.dart` (854 lines)
6. `lib/screens/podcast/podcast_generation_progress_screen.dart`
7. `lib/config/ai_config.dart`
8. `.env`

**🟢 KEEP AS-IS (20+ files)**
1. `lib/services/podcast/rag_service.dart` (514 lines)
2. `lib/services/podcast/transcript_service.dart`
3. `lib/services/podcast/show_notes_service.dart`
4. `lib/services/podcast/audio_mixing_service.dart`
5. `lib/services/podcast/chapter_generation_service.dart`
6. `lib/services/podcast/podcast_notification_service.dart`
7. `lib/services/podcast/podcast_download_service.dart`
8. `lib/services/podcast/podcast_analytics_service.dart`
9. `lib/services/podcast/podcast_audio_handler.dart`
10. `lib/services/podcast/content_analysis_service.dart`
11. `lib/services/podcast/document_synthesis_service.dart`
12. `lib/services/podcast/vector_store_service.dart`
13. `lib/services/podcast/enhanced_chunking_service.dart`
14. `lib/services/podcast/knowledge_extraction_service.dart`
15. `lib/services/podcast/reranking_service.dart`
16. `lib/services/podcast/ocr_service.dart`
17. `lib/services/podcast/transcription_service.dart`
18. `lib/services/podcast/web_scraping_service.dart`
19. `lib/services/podcast/embedding_cache_service.dart`
20. `lib/services/podcast/favorite_service.dart`
21. `lib/services/podcast/playlist_service.dart`
22. `lib/services/podcast/sleep_timer_service.dart`
23. `lib/screens/podcast/podcast_library_screen.dart` (1,139 lines)
24. `lib/screens/podcast/enhanced_podcast_player_screen.dart` (738 lines)
25. `lib/screens/podcast/podcast_player_screen.dart`
26. `lib/screens/podcast/podcast_analytics_screen.dart`
27. `lib/screens/podcast/podcast_playlist_screen.dart`
28. `lib/models/podcast/podcast_analytics.dart`
29. `lib/models/podcast/podcast_playlist.dart`

---

## 🔑 ENVIRONMENT VARIABLES

### Current (ElevenLabs-based)
```bash
# Required
GEMINI_API_KEY=your_gemini_api_key
ELEVENLABS_API_KEY=your_elevenlabs_api_key

# Optional (fallback)
GOOGLE_CLOUD_API_KEY=your_google_cloud_api_key
GOOGLE_CLOUD_TTS_API_KEY=your_google_tts_key
```

### After Migration (Google Podcast API)
```bash
# Required
GEMINI_API_KEY=your_gemini_api_key
GOOGLE_CLOUD_PROJECT_ID=your_project_id

# Authentication (choose one)
GOOGLE_CLOUD_SERVICE_ACCOUNT_JSON=/path/to/service-account.json
# OR
GOOGLE_CLOUD_ACCESS_TOKEN=your_oauth_token

# Removed
# ELEVENLABS_API_KEY (no longer needed)
```

---

## 📈 COST COMPARISON

| Provider | Cost per 10-min Podcast | Quality | Control |
|----------|------------------------|---------|---------|
| **ElevenLabs** | ~$2.64 | 98% human-like | Full (voices, emotions, pacing) |
| **Google Cloud TTS** | ~$0.24 | 91% human-like | Good (SSML, prosody) |
| **Google Podcast API** | TBD (Enterprise) | NotebookLM quality | Limited (focus prompt only) |

---

## ✅ QUICK REFERENCE: WHAT TO DO

### If You Want to Keep ElevenLabs (Current Setup)
- No changes needed
- Continue with current architecture
- Best for: Maximum customization, voice variety

### If You Want to Switch to Google Podcast API
1. Contact Google Cloud sales for API access
2. Create new `GooglePodcastApiService`
3. Rewrite generation service core
4. Simplify UI (remove voice selection)
5. Update models and configs
6. Test thoroughly before removing ElevenLabs code

### Hybrid Approach (Recommended)
1. Add Google Podcast API as alternative option
2. Keep ElevenLabs for users who want customization
3. Let users choose: "Quick Generate (Google)" vs "Custom (ElevenLabs)"
4. Gradually migrate based on user feedback

---

*This document serves as the comprehensive guide for migrating from ElevenLabs to Google NotebookLM Podcast API.*
