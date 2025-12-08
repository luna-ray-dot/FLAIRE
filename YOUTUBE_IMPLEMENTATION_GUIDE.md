# 🎥 YouTube Implementation Guide for FLAIRE AI Tutor

## 📋 Overview

FLAIRE has **TWO separate YouTube features**:

1. **YouTube Search API** (in `PremiumAIService`) - Search for videos
2. **YouTube Link Preview Widget** (in Groups) - Display and play YouTube videos

**Important**: These are NOT currently integrated into the AI Tutor chat. They're separate features.

---

## 🔍 Feature 1: YouTube Search API

### 📍 Location
`lib/services/premium_ai_service.dart` (lines 437-465)

### 🎯 What It Does
Searches YouTube for videos using the YouTube Data API v3 and returns structured video data.

### 📝 Code Implementation

```dart
Future<List<YouTubeVideo>> searchYouTube(String query, {int maxResults = 5}) async {
  try {
    Logger.info('Searching YouTube: $query');

    final response = await _youtubeDio.get(
      '/search',
      queryParameters: {
        'part': 'snippet',
        'q': query,
        'type': 'video',
        'maxResults': maxResults,
        'key': AIConfig.youtubeAPIKey,
        'relevanceLanguage': 'en',
        'videoEmbeddable': 'true',
      },
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to search YouTube: ${response.statusCode}');
    }

    final items = response.data['items'] as List;
    final videos = items.map((item) => YouTubeVideo.fromJson(item)).toList();

    Logger.info('Found ${videos.length} YouTube videos');
    return videos;
  } catch (e) {
    Logger.error('Error searching YouTube: $e');
    rethrow;
  }
}
```

### 🎬 YouTubeVideo Model

```dart
class YouTubeVideo {
  final String id;              // Video ID (e.g., "dQw4w9WgXcQ")
  final String title;           // Video title
  final String description;     // Video description
  final String thumbnailUrl;    // High quality thumbnail URL
  final String channelTitle;    // Channel name
  final DateTime publishedAt;   // Publish date

  // Computed property
  String get youtubeUrl => 'https://www.youtube.com/watch?v=$id';

  // Constructor, fromJson, toMap, fromMap methods...
}
```

### 🔑 Configuration Required

#### Step 1: Get YouTube API Key
1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create a new project or select existing
3. Enable "YouTube Data API v3"
4. Go to "Credentials" → "Create Credentials" → "API Key"
5. Copy your API key

#### Step 2: Add to Environment
Add to your `.env` file:
```bash
YOUTUBE_API_KEY=AIzaSyXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
```

#### Step 3: Verify Configuration
Check `lib/config/ai_config.dart`:
```dart
static String get youtubeAPIKey =>
    dotenv.env['YOUTUBE_API_KEY'] ?? 
    Platform.environment['YOUTUBE_API_KEY'] ?? 
    '';

static const String youtubeBaseUrl = 'https://www.googleapis.com/youtube/v3';
```

### 📊 API Usage & Quotas
- **Free Tier**: 10,000 units/day
- **Search Cost**: 100 units per request
- **Max Free Searches**: ~100 searches/day
- **Beyond Quota**: Requests will fail with 403 error

### 🧪 How to Use in Code

```dart
// Get the service
final premiumService = Provider.of<PremiumAIService>(context, listen: false);

// Search for videos
try {
  final videos = await premiumService.searchYouTube(
    'Flutter tutorials',
    maxResults: 5,
  );

  for (var video in videos) {
    print('Title: ${video.title}');
    print('URL: ${video.youtubeUrl}');
    print('Thumbnail: ${video.thumbnailUrl}');
    print('Channel: ${video.channelTitle}');
    print('---');
  }
} catch (e) {
  print('Error searching YouTube: $e');
}
```

### ❓ Why It's Not in AI Tutor Yet
**Currently NOT integrated** into `unified_ai_chat_screen.dart`. To add it:

1. Add YouTube search button in chat UI
2. Call `searchYouTube()` when user requests videos
3. Display results using YouTubeLinkPreview widget
4. Add YouTube URLs to chat messages

---

## 🎬 Feature 2: YouTube Link Preview Widget

### 📍 Location
`lib/widgets/groups/link_preview_widget.dart` (lines 643-750+)

### 🎯 What It Does
Displays beautiful YouTube video previews with thumbnails, titles, and play buttons in group chats.

### 📝 Widget Implementation

```dart
YouTubeLinkPreview(
  url: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
  title: 'Video Title',
  channelName: 'Channel Name',
  thumbnailUrl: 'https://img.youtube.com/vi/dQw4w9WgXcQ/hqdefault.jpg',
  duration: '3:52',
  viewCount: '1.2M views',
  onTap: () {
    // Open video in browser or YouTube app
  },
  onPlayTap: () {
    // Handle play button press
  },
)
```

### 🔍 Video ID Extraction
The widget automatically extracts video IDs from various YouTube URL formats:

```dart
String? _extractVideoId(String url) {
  final patterns = [
    RegExp(r'youtube\.com\/watch\?v=([a-zA-Z0-9_-]{11})'),
    RegExp(r'youtu\.be\/([a-zA-Z0-9_-]{11})'),
    RegExp(r'youtube\.com\/embed\/([a-zA-Z0-9_-]{11})'),
  ];

  for (final pattern in patterns) {
    final match = pattern.firstMatch(url);
    if (match != null) {
      return match.group(1);
    }
  }
  return null;
}
```

**Supported URL Formats**:
- `https://www.youtube.com/watch?v=dQw4w9WgXcQ`
- `https://youtu.be/dQw4w9WgXcQ`
- `https://www.youtube.com/embed/dQw4w9WgXcQ`

### 🖼️ Automatic Thumbnail Generation
If no thumbnail URL is provided, it automatically generates one:

```dart
final thumbnail = thumbnailUrl ??
    (videoId != null
        ? 'https://img.youtube.com/vi/$videoId/hqdefault.jpg'
        : null);
```

**Thumbnail Quality Options**:
- `default.jpg` - 120x90px
- `mqdefault.jpg` - 320x180px (medium quality)
- `hqdefault.jpg` - 480x360px (high quality) ✅ **Currently used**
- `sddefault.jpg` - 640x480px (standard definition)
- `maxresdefault.jpg` - 1280x720px (max resolution)

### 🎨 Visual Features
- **16:9 aspect ratio** thumbnail
- **Red play button** overlay (YouTube branding)
- **Dark themed** container with rounded corners
- **Cached images** for performance
- **Error handling** with fallback icon

### 📱 Where It's Used
Currently only in **Group Chat Messages** (`link_preview_widget.dart`), not in AI Tutor.

---

## 🎥 Feature 3: Local Video Player

### 📍 Location
`unified_ai_chat_screen.dart` (lines 1343-1380)

### 🎯 What It Does
Plays **LOCAL video files** (not YouTube videos) using `EnhancedVideoPlayer`.

### 📝 Code Implementation

```dart
void _showVideoPlayerDialog(String videoPath, String prompt) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => Dialog(
      backgroundColor: Colors.black,
      child: EnhancedVideoPlayer(
        videoPath: videoPath,
        prompt: prompt,
        onClose: () => Navigator.of(context).pop(),
      ),
    ),
  );
}
```

### ⚠️ Important Distinction
- **EnhancedVideoPlayer** → Local files only (`.mp4`, `.mov`, etc.)
- **YouTubeLinkPreview** → YouTube videos (opens in browser/app)
- **No built-in YouTube streaming** → Videos open externally

---

## 🔗 How YouTube Integration Works (Currently)

### Current Flow:
```
User posts YouTube link in Group Chat
    ↓
Group Message Widget detects YouTube URL
    ↓
YouTubeLinkPreview widget displays thumbnail + play button
    ↓
User taps play button
    ↓
YouTube URL opens in external browser/YouTube app
```

### What's NOT Integrated:
- ❌ YouTube search in AI Tutor chat
- ❌ Inline YouTube video playback
- ❌ AI-recommended videos based on conversation
- ❌ Video transcripts in chat

---

## 🚀 How to Integrate YouTube Search into AI Tutor

### Option 1: Quick Integration (Search Only)

Add to `unified_ai_chat_screen.dart`:

```dart
// 1. Add YouTube search button in chat controls
IconButton(
  icon: const Icon(Icons.video_library),
  tooltip: 'Search YouTube',
  onPressed: _showYouTubeSearchDialog,
),

// 2. Add search dialog
Future<void> _showYouTubeSearchDialog() async {
  final query = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Search YouTube'),
      content: TextField(
        decoration: const InputDecoration(
          hintText: 'Enter search query...',
        ),
        onSubmitted: (value) => Navigator.pop(context, value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );

  if (query != null && query.isNotEmpty) {
    await _searchYouTube(query);
  }
}

// 3. Search and display results
Future<void> _searchYouTube(String query) async {
  try {
    setState(() => _isLoading = true);

    final videos = await widget.premiumService.searchYouTube(query, maxResults: 5);

    // Add AI message with video links
    final videoLinks = videos.map((v) => '📺 ${v.title}\n${v.youtubeUrl}').join('\n\n');
    
    _addMessage(
      'Here are the top YouTube videos for "$query":\n\n$videoLinks',
      isUser: false,
    );

  } catch (e) {
    _showError('Failed to search YouTube: $e');
  } finally {
    setState(() => _isLoading = false);
  }
}
```

### Option 2: AI-Powered Video Recommendations

Let the AI decide when to search YouTube:

```dart
// In your AI prompt system message:
"""
You are an AI tutor assistant. You have access to YouTube search.

When a user asks about video tutorials, demonstrations, or examples, 
you can search YouTube by responding with:

YOUTUBE_SEARCH: [query]

Example:
User: "Can you show me a Flutter animation tutorial?"
You: "YOUTUBE_SEARCH: Flutter animation tutorial"
"""

// Then parse AI responses:
Future<void> _handleAIResponse(String response) async {
  if (response.startsWith('YOUTUBE_SEARCH:')) {
    final query = response.replaceFirst('YOUTUBE_SEARCH:', '').trim();
    await _searchYouTube(query);
  } else {
    // Normal text response
    _addMessage(response, isUser: false);
  }
}
```

### Option 3: Full Integration with Link Previews

1. Search YouTube when user requests
2. Store video data in chat messages
3. Use `YouTubeLinkPreview` widget to display
4. Open videos in external player

```dart
// Add to message model
class ChatMessage {
  final String text;
  final bool isUser;
  final MessageType type; // text, youtube, image, etc.
  final YouTubeVideo? youtubeVideo; // Add this field
  
  // ... rest of model
}

// Display in chat bubble
if (message.type == MessageType.youtube && message.youtubeVideo != null) {
  YouTubeLinkPreview(
    url: message.youtubeVideo!.youtubeUrl,
    title: message.youtubeVideo!.title,
    channelName: message.youtubeVideo!.channelTitle,
    thumbnailUrl: message.youtubeVideo!.thumbnailUrl,
    onTap: () => _launchURL(message.youtubeVideo!.youtubeUrl),
  )
}
```

---

## 🐛 Troubleshooting

### Issue: "YouTube API Key not configured"
**Solution**: Add `YOUTUBE_API_KEY` to your `.env` file

### Issue: 403 Forbidden Error
**Causes**:
1. Invalid API key
2. YouTube Data API v3 not enabled in Google Cloud Console
3. API key restrictions (check IP/app restrictions)
4. Daily quota exceeded (10,000 units/day)

**Solution**: Check Google Cloud Console quotas and restrictions

### Issue: "No videos found"
**Causes**:
1. Query too specific
2. Regional restrictions
3. API parameters incorrect

**Solution**: Try broader search terms or check API response

### Issue: Thumbnails not loading
**Causes**:
1. Invalid video ID
2. Video is private/deleted
3. Network issues

**Solution**: Check video ID format (11 characters, alphanumeric + `-_`)

---

## 📊 Cost Analysis

### YouTube Data API v3 Pricing
- **Quota**: 10,000 units/day (FREE)
- **Search**: 100 units per request
- **Video Details**: 1 unit per request

### Daily Limits (Free Tier)
- **100 searches** per day (100 × 100 units)
- OR **10,000 video detail requests** per day

### Upgrade Options
Request quota increase in Google Cloud Console (typically approved for production apps)

---

## 🎯 Summary

### ✅ What Works Now
1. **YouTube Search API** is implemented and ready to use
2. **YouTubeLinkPreview** widget displays videos beautifully
3. **Configuration** is set up (just needs API key)
4. **Models** are complete (YouTubeVideo class)

### ❌ What's Missing
1. **Not integrated** into AI Tutor chat UI
2. **No inline video playback** (opens externally)
3. **No AI-triggered** video recommendations
4. **No video transcripts** or metadata in chat

### 🚀 Next Steps to Complete Integration

1. **Add YouTube search to AI Tutor UI** (10 minutes)
2. **Connect search to chat messages** (15 minutes)
3. **Add YouTubeLinkPreview to chat bubbles** (20 minutes)
4. **Test with real API key** (5 minutes)
5. **Add AI video recommendations** (30 minutes)

**Total Time**: ~1.5 hours to fully integrate

---

## 📚 Additional Resources

- [YouTube Data API v3 Documentation](https://developers.google.com/youtube/v3)
- [API Console](https://console.cloud.google.com/)
- [Quota Calculator](https://developers.google.com/youtube/v3/determine_quota_cost)
- [API Reference](https://developers.google.com/youtube/v3/docs)

---

**Created**: 2024
**Status**: YouTube API implemented, not yet integrated into AI Tutor
**Priority**: Medium (feature exists, just needs UI integration)
