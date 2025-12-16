# 🏗️ YouTube Implementation Architecture

## 📐 System Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────────┐
│                         FLAIRE Application                          │
└─────────────────────────────────────────────────────────────────────┘
                                  │
        ┌─────────────────────────┼─────────────────────────┐
        │                         │                         │
        ▼                         ▼                         ▼
┌──────────────┐         ┌──────────────┐         ┌──────────────┐
│  AI Tutor    │         │ Group Chat   │         │ Premium AI   │
│   Screen     │         │   Widget     │         │   Service    │
│              │         │              │         │              │
│  (NOT        │         │  (USES       │         │ (HAS         │
│   CONNECTED) │         │   PREVIEW)   │         │  SEARCH)     │
└──────────────┘         └──────┬───────┘         └──────┬───────┘
                                │                         │
                                │                         │
                                ▼                         ▼
                        ┌──────────────┐         ┌──────────────┐
                        │ YouTube Link │         │  YouTube     │
                        │   Preview    │         │  Data API    │
                        │   Widget     │         │     v3       │
                        └──────────────┘         └──────────────┘
                                │                         │
                                └────────┬────────────────┘
                                         │
                                         ▼
                                ┌──────────────┐
                                │   YouTube    │
                                │   Platform   │
                                └──────────────┘
```

---

## 🔄 Data Flow: YouTube Search

### Current Flow (Available but not used in AI Tutor)

```
User Action
    │
    ├─→ [Option A: Direct API Call]
    │       │
    │       ├─→ PremiumAIService.searchYouTube()
    │       │       │
    │       │       ├─→ Dio HTTP Client
    │       │       │       │
    │       │       │       └─→ GET https://www.googleapis.com/youtube/v3/search
    │       │       │               ├─ Parameters: q, part, type, maxResults, key
    │       │       │               └─→ YouTube Data API v3
    │       │       │
    │       │       └─→ Parse JSON Response
    │       │               │
    │       │               └─→ List<YouTubeVideo> Objects
    │       │
    │       └─→ Return video data to caller
    │
    └─→ [Option B: Via Group Chat]
            │
            └─→ User posts YouTube URL in group
                    │
                    └─→ Message parser detects YouTube URL
                            │
                            └─→ YouTubeLinkPreview renders thumbnail
                                    │
                                    └─→ User taps → Opens in browser/app
```

---

## 🎬 Component Relationships

### 1. PremiumAIService (Backend)
```
┌─────────────────────────────────────┐
│      PremiumAIService Class         │
├─────────────────────────────────────┤
│ + searchYouTube(query, maxResults)  │
│ + _youtubeDio: Dio client          │
│ + AIConfig.youtubeAPIKey            │
│ + AIConfig.youtubeBaseUrl           │
└─────────────────────────────────────┘
            │
            ├─→ Returns: List<YouTubeVideo>
            │
            └─→ Throws: Exception on error
```

### 2. YouTubeVideo Model (Data)
```
┌─────────────────────────────────────┐
│       YouTubeVideo Class            │
├─────────────────────────────────────┤
│ + id: String                        │
│ + title: String                     │
│ + description: String               │
│ + thumbnailUrl: String              │
│ + channelTitle: String              │
│ + publishedAt: DateTime             │
│                                     │
│ + youtubeUrl: String (computed)     │
│ + fromJson(json): YouTubeVideo      │
│ + toMap(): Map<String, dynamic>     │
│ + fromMap(map): YouTubeVideo        │
└─────────────────────────────────────┘
```

### 3. YouTubeLinkPreview Widget (UI)
```
┌─────────────────────────────────────┐
│   YouTubeLinkPreview Widget         │
├─────────────────────────────────────┤
│ + url: String (required)            │
│ + title: String? (optional)         │
│ + channelName: String? (optional)   │
│ + thumbnailUrl: String? (optional)  │
│ + duration: String? (optional)      │
│ + viewCount: String? (optional)     │
│ + onTap: VoidCallback? (optional)   │
│ + onPlayTap: VoidCallback?          │
│                                     │
│ - _extractVideoId(url): String?     │
└─────────────────────────────────────┘
            │
            ├─→ Extracts video ID from URL
            ├─→ Generates thumbnail if not provided
            └─→ Renders 16:9 preview with play button
```

---

## 🔌 Integration Points

### Current Integration Status

| Component | Location | Status | Used In |
|-----------|----------|--------|---------|
| `searchYouTube()` | `premium_ai_service.dart:437` | ✅ Implemented | ❌ Not used |
| `YouTubeVideo` | `premium_ai_service.dart:582` | ✅ Implemented | ✅ By search API |
| `YouTubeLinkPreview` | `link_preview_widget.dart:643` | ✅ Implemented | ✅ Group chats only |
| `EnhancedVideoPlayer` | `unified_ai_chat_screen.dart:1343` | ✅ Implemented | ✅ Local videos only |
| AI Tutor Integration | `unified_ai_chat_screen.dart` | ❌ Not integrated | - |

---

## 🚀 Proposed Integration Flow

### AI Tutor with YouTube Search

```
┌─────────────────────────────────────────────────────────────────┐
│                      AI Tutor Chat Screen                       │
└─────────────────────────────────────────────────────────────────┘
                              │
        User types: "show me flutter tutorials"
                              │
                              ▼
                    ┌─────────────────┐
                    │  AI processes   │
                    │  user message   │
                    └────────┬────────┘
                             │
                ┌────────────┴─────────────┐
                │                          │
                ▼                          ▼
        ┌──────────────┐          ┌──────────────┐
        │ Text Response│          │YouTube Search│
        │    "Here     │          │   Trigger    │
        │  are some    │          │              │
        │  videos..."  │          │  (Detected   │
        └──────────────┘          │   keyword)   │
                                  └──────┬───────┘
                                         │
                                         ▼
                              ┌──────────────────┐
                              │ Call searchYouTube│
                              │ ("flutter        │
                              │  tutorials")     │
                              └────────┬─────────┘
                                       │
                                       ▼
                            ┌──────────────────────┐
                            │ YouTube Data API v3  │
                            │ Returns 5 videos     │
                            └──────────┬───────────┘
                                       │
                                       ▼
                            ┌──────────────────────┐
                            │ Create chat messages │
                            │ with video previews  │
                            └──────────┬───────────┘
                                       │
                                       ▼
                        ┌──────────────────────────────┐
                        │ Render in chat with          │
                        │ YouTubeLinkPreview widgets   │
                        └──────────────────────────────┘
                                       │
                                       ▼
                        User taps → Opens in YouTube app
```

---

## 🔐 Authentication Flow

### YouTube API Key Configuration

```
1. Google Cloud Console
        │
        ├─→ Create Project
        │
        ├─→ Enable YouTube Data API v3
        │
        └─→ Create API Key
                │
                └─→ Copy API Key
                        │
                        ▼
2. Add to .env file
        YOUTUBE_API_KEY=AIza...
                │
                └─→ dotenv package reads at runtime
                        │
                        ▼
3. AIConfig class
        static String get youtubeAPIKey =>
            dotenv.env['YOUTUBE_API_KEY'] ?? '';
                │
                └─→ Used by PremiumAIService
                        │
                        ▼
4. API Request
        GET /search?key=${AIConfig.youtubeAPIKey}
                │
                └─→ YouTube validates key
                        │
                        ├─→ Valid: Returns videos
                        └─→ Invalid: Returns 403 Forbidden
```

---

## 📊 Message Flow in Group Chat

### Current Implementation (Group Chat Only)

```
User posts message: "Check this out https://youtu.be/dQw4w9WgXcQ"
        │
        └─→ Message saved to database
                │
                └─→ GroupChatBubble widget renders message
                        │
                        └─→ LinkPreviewWidget detects URL
                                │
                                ├─→ Is YouTube URL? → Yes
                                │       │
                                │       └─→ YouTubeLinkPreview
                                │               │
                                │               ├─→ Extract video ID: "dQw4w9WgXcQ"
                                │               ├─→ Generate thumbnail URL
                                │               └─→ Render preview
                                │
                                └─→ Is regular URL? → No
                                        │
                                        └─→ GenericLinkPreview
```

---

## 🔄 Proposed AI Tutor Integration

### Option 1: Command-Based

```
User: "/youtube flutter animations"
    │
    └─→ Parse command prefix
            │
            └─→ Extract query: "flutter animations"
                    │
                    └─→ searchYouTube("flutter animations")
                            │
                            └─→ Display results in chat
```

### Option 2: AI-Detected

```
User: "Can you show me some Flutter tutorials?"
    │
    └─→ Send to Gemini AI
            │
            └─→ AI Response: "I'll search YouTube for Flutter tutorials"
                    │
                    └─→ AI triggers function call: searchYouTube()
                            │
                            └─→ Results returned to AI
                                    │
                                    └─→ AI formats and presents videos
```

### Option 3: Button-Based

```
User clicks YouTube search button
    │
    └─→ Show search dialog
            │
            └─→ User enters query
                    │
                    └─→ searchYouTube(query)
                            │
                            └─→ Display results as chat messages
```

---

## 🎯 Video Playback Flow

### External Playback (Current)

```
User taps YouTube preview
    │
    └─→ onTap callback triggered
            │
            └─→ url_launcher.launch(youtubeUrl)
                    │
                    ├─→ Android: Opens YouTube app or browser
                    ├─→ iOS: Opens YouTube app or Safari
                    └─→ Web: Opens in new tab
```

### Inline Playback (Future Enhancement)

```
User taps YouTube preview
    │
    └─→ Show dialog with youtube_player_flutter
            │
            └─→ Streams video directly in app
                    │
                    ├─→ Requires youtube_player_flutter package
                    └─→ Requires YouTube IFrame API
```

---

## 📦 Dependencies

### Current Dependencies
```yaml
dependencies:
  dio: ^5.x.x                  # HTTP client for API calls
  flutter_dotenv: ^5.x.x       # Environment variable loading
  cached_network_image: ^3.x.x # Image caching for thumbnails
  url_launcher: ^6.x.x         # Open YouTube links externally
```

### Future Dependencies (for inline playback)
```yaml
dependencies:
  youtube_player_flutter: ^9.x.x  # YouTube player widget
  # OR
  flutter_inappwebview: ^6.x.x    # WebView for YouTube embed
```

---

## 🔍 Video ID Extraction Logic

### Supported URL Formats

```
Format 1: Standard Watch URL
    https://www.youtube.com/watch?v=dQw4w9WgXcQ
    Regex: youtube\.com\/watch\?v=([a-zA-Z0-9_-]{11})
    Extracted: dQw4w9WgXcQ

Format 2: Short URL
    https://youtu.be/dQw4w9WgXcQ
    Regex: youtu\.be\/([a-zA-Z0-9_-]{11})
    Extracted: dQw4w9WgXcQ

Format 3: Embed URL
    https://www.youtube.com/embed/dQw4w9WgXcQ
    Regex: youtube\.com\/embed\/([a-zA-Z0-9_-]{11})
    Extracted: dQw4w9WgXcQ

Video ID: Always 11 characters [a-zA-Z0-9_-]
```

---

## 📈 Performance Considerations

### API Call Optimization

```
┌─────────────────────────────────────┐
│     Search Request Lifecycle        │
└─────────────────────────────────────┘
        │
        ├─→ 1. User triggers search (~0ms)
        │
        ├─→ 2. HTTP request to YouTube API (~200-500ms)
        │       │
        │       └─→ Network latency varies by location
        │
        ├─→ 3. YouTube processes query (~100-300ms)
        │
        ├─→ 4. Parse JSON response (~10ms)
        │
        ├─→ 5. Create YouTubeVideo objects (~5ms)
        │
        └─→ 6. Render in UI (~16ms per frame)

Total Time: ~300-800ms (typical)
```

### Caching Strategy (Recommended)

```
Search Query: "flutter tutorials"
    │
    ├─→ Check local cache
    │       │
    │       ├─→ Found + Fresh (< 1 hour old)
    │       │       │
    │       │       └─→ Return cached results (~0ms)
    │       │
    │       └─→ Not found or Stale
    │               │
    │               └─→ Fetch from API (~500ms)
    │                       │
    │                       └─→ Store in cache for 1 hour
    │
    └─→ Display results
```

---

## 🎨 UI Component Hierarchy

### YouTubeLinkPreview Widget Tree

```
GestureDetector (onTap → open video)
    │
    └─→ Container (rounded, dark themed)
            │
            └─→ ClipRRect (rounded corners)
                    │
                    └─→ Column
                            │
                            ├─→ Stack (thumbnail + play button)
                            │       │
                            │       ├─→ AspectRatio (16:9)
                            │       │       │
                            │       │       └─→ CachedNetworkImage
                            │       │               │
                            │       │               ├─→ Image loaded
                            │       │               ├─→ Placeholder (grey)
                            │       │               └─→ Error icon
                            │       │
                            │       └─→ Play Button Overlay
                            │               │
                            │               └─→ Red rounded square
                            │                       │
                            │                       └─→ Play icon
                            │
                            └─→ Padding (video info)
                                    │
                                    ├─→ Text (title)
                                    ├─→ Text (channel)
                                    ├─→ Row (duration + views)
                                    └─→ Divider
```

---

## 🔧 Configuration Files

### AIConfig Structure

```dart
class AIConfig {
  // YouTube Configuration
  static String get youtubeAPIKey =>
      dotenv.env['YOUTUBE_API_KEY'] ??
      Platform.environment['YOUTUBE_API_KEY'] ??
      '';

  static const String youtubeBaseUrl = 
      'https://www.googleapis.com/youtube/v3';

  // Other API configs...
}
```

### Environment Variables (.env)

```bash
# Google Gemini AI
GOOGLE_API_KEY=AIza...

# YouTube Data API v3
YOUTUBE_API_KEY=AIza...

# OpenAI (for voice)
OPENAI_API_KEY=sk-...

# DuckDuckGo (no key needed)
```

---

## 📊 Quota Management

### YouTube API Quota System

```
Daily Quota: 10,000 units
    │
    ├─→ Search: 100 units per request
    │       │
    │       └─→ Max 100 searches/day
    │
    ├─→ Video Details: 1 unit per request
    │       │
    │       └─→ Max 10,000 requests/day
    │
    └─→ Quota resets at midnight Pacific Time

Example Daily Usage:
    - 50 searches = 5,000 units
    - 1,000 video details = 1,000 units
    - Total: 6,000 / 10,000 units (60% used)
```

---

## 🎯 Summary

### Current Architecture
- ✅ YouTube Search API implemented
- ✅ Video model complete
- ✅ Preview widget beautiful
- ✅ Configuration ready
- ❌ **NOT integrated into AI Tutor**

### Integration Points
1. **Backend**: `PremiumAIService.searchYouTube()`
2. **Model**: `YouTubeVideo` class
3. **Widget**: `YouTubeLinkPreview`
4. **Config**: `AIConfig.youtubeAPIKey`

### To Complete Integration
1. Add search UI to AI Tutor
2. Connect search to chat messages
3. Use YouTubeLinkPreview in chat
4. Test with API key
5. Add error handling
6. Implement caching (optional)

---

**Created**: 2024
**Purpose**: Document YouTube implementation architecture
**Status**: Feature ready, needs UI integration
