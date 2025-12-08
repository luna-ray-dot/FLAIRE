# 🎬 YouTube Quick Reference

## 🔍 TL;DR - What You Need to Know

### Current State
- ✅ YouTube Search API: **IMPLEMENTED** (not used in AI Tutor)
- ✅ YouTube Preview Widget: **IMPLEMENTED** (only in group chats)
- ✅ Video Model: **COMPLETE**
- ❌ AI Tutor Integration: **NOT DONE**

---

## 🚀 Quick Start: Get It Working in 5 Minutes

### Step 1: Get YouTube API Key (2 min)
1. Go to https://console.cloud.google.com/
2. Enable "YouTube Data API v3"
3. Create API Key
4. Copy the key

### Step 2: Add to .env (30 sec)
```bash
YOUTUBE_API_KEY=AIzaSyXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
```

### Step 3: Test It (2 min)
```dart
// In any widget with PremiumAIService access:
final videos = await premiumService.searchYouTube('Flutter tutorials');
print('Found ${videos.length} videos!');
```

Done! 🎉

---

## 📍 Key File Locations

| Feature | File | Line | Status |
|---------|------|------|--------|
| YouTube Search | `lib/services/premium_ai_service.dart` | 437 | ✅ Ready |
| Video Model | `lib/services/premium_ai_service.dart` | 582 | ✅ Ready |
| Preview Widget | `lib/widgets/groups/link_preview_widget.dart` | 643 | ✅ Ready |
| API Config | `lib/config/ai_config.dart` | 90-93 | ✅ Ready |
| AI Tutor Screen | `lib/screens/ai/unified_ai_chat_screen.dart` | - | ❌ Not integrated |

---

## 🎯 The 3 YouTube Features

### 1️⃣ YouTube Search API
```dart
// What: Searches YouTube for videos
// Where: PremiumAIService.searchYouTube()
// Returns: List<YouTubeVideo>
// Cost: 100 quota units per search (100 searches/day free)

final videos = await premiumService.searchYouTube(
  'Flutter animations',
  maxResults: 5,
);
```

### 2️⃣ YouTube Link Preview
```dart
// What: Displays beautiful video thumbnails with play button
// Where: YouTubeLinkPreview widget
// Used in: Group chats only (not in AI Tutor)

YouTubeLinkPreview(
  url: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
  title: 'Never Gonna Give You Up',
  channelName: 'Rick Astley',
  onTap: () => launchURL(url),
)
```

### 3️⃣ Local Video Player
```dart
// What: Plays LOCAL video files (NOT YouTube)
// Where: EnhancedVideoPlayer in AI Tutor
// Note: This is SEPARATE from YouTube

_showVideoPlayerDialog('/path/to/local/video.mp4', prompt);
```

---

## 📦 The YouTubeVideo Model

```dart
class YouTubeVideo {
  final String id;              // "dQw4w9WgXcQ"
  final String title;           // "Never Gonna Give You Up"
  final String description;     // "Official video..."
  final String thumbnailUrl;    // "https://img.youtube.com/vi/..."
  final String channelTitle;    // "Rick Astley"
  final DateTime publishedAt;   // 2009-10-25

  String get youtubeUrl => 'https://www.youtube.com/watch?v=$id';
}
```

---

## 🔑 API Key Configuration

### Where to Put It
```bash
# .env file (root of project)
YOUTUBE_API_KEY=AIzaSyXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
```

### How It's Loaded
```dart
// lib/config/ai_config.dart
static String get youtubeAPIKey =>
    dotenv.env['YOUTUBE_API_KEY'] ??
    Platform.environment['YOUTUBE_API_KEY'] ??
    '';
```

### Where It's Used
```dart
// lib/services/premium_ai_service.dart
await _youtubeDio.get(
  '/search',
  queryParameters: {
    'key': AIConfig.youtubeAPIKey,  // ← Used here
    // ... other params
  },
);
```

---

## 🎨 URL Format Support

### All These Work ✅
```
https://www.youtube.com/watch?v=dQw4w9WgXcQ
https://youtu.be/dQw4w9WgXcQ
https://www.youtube.com/embed/dQw4w9WgXcQ
```

### Extracted Video ID
```
dQw4w9WgXcQ (always 11 characters)
```

### Thumbnail URLs
```
Default:    https://img.youtube.com/vi/VIDEO_ID/default.jpg     (120x90)
Medium:     https://img.youtube.com/vi/VIDEO_ID/mqdefault.jpg   (320x180)
High:       https://img.youtube.com/vi/VIDEO_ID/hqdefault.jpg   (480x360) ✅ Used
SD:         https://img.youtube.com/vi/VIDEO_ID/sddefault.jpg   (640x480)
Max:        https://img.youtube.com/vi/VIDEO_ID/maxresdefault.jpg (1280x720)
```

---

## 📊 API Quotas & Costs

### Free Tier
- **Daily Quota**: 10,000 units
- **Search Cost**: 100 units/request
- **Free Searches**: ~100 per day
- **Reset**: Midnight Pacific Time

### Quota Math
```
Search for videos:        100 units
Get video details:          1 unit
Get channel info:           1 unit
Get video statistics:       1 unit

Example:
- 50 searches = 5,000 units (50% of daily quota)
- 1,000 video details = 1,000 units (10% of daily quota)
```

### Beyond Free Tier
Request quota increase in Google Cloud Console (usually approved for production apps)

---

## 🐛 Common Errors & Fixes

### Error: "YouTube API Key not configured"
**Fix**: Add `YOUTUBE_API_KEY` to `.env` file

### Error: 403 Forbidden
**Causes**:
- Invalid API key
- YouTube Data API v3 not enabled
- Daily quota exceeded
- API key restrictions

**Fix**: Check Google Cloud Console

### Error: Thumbnails not loading
**Fix**: Video might be private/deleted, or invalid video ID

### Error: No videos found
**Fix**: Try broader search terms

---

## 🔌 Integration Code Snippets

### Add Search Button to AI Tutor
```dart
// In unified_ai_chat_screen.dart, add to app bar actions:
IconButton(
  icon: const Icon(Icons.video_library),
  tooltip: 'Search YouTube',
  onPressed: () async {
    final query = 'Flutter tutorials'; // Get from dialog
    final videos = await widget.premiumService.searchYouTube(query);
    // Display results in chat
  },
)
```

### Display Search Results
```dart
Future<void> _searchYouTube(String query) async {
  try {
    final videos = await widget.premiumService.searchYouTube(query, maxResults: 5);
    
    for (var video in videos) {
      _addMessage(
        '📺 ${video.title}\n${video.youtubeUrl}',
        isUser: false,
      );
    }
  } catch (e) {
    _showError('Failed to search YouTube: $e');
  }
}
```

### Add Preview Widget to Chat
```dart
// In chat bubble builder:
if (message.text.contains('youtube.com') || message.text.contains('youtu.be')) {
  return YouTubeLinkPreview(
    url: message.text,
    onTap: () => launchURL(message.text),
  );
}
```

---

## 🎯 What Works vs What Doesn't

### ✅ Currently Working
1. YouTube Search API endpoint
2. Video data parsing and modeling
3. YouTube link detection in group chats
4. Beautiful video previews with thumbnails
5. External video playback (opens in YouTube app)

### ❌ Not Yet Implemented
1. YouTube search in AI Tutor chat
2. AI-triggered video recommendations
3. Inline video playback in app
4. Video transcript integration
5. Related video suggestions

### 🚧 Can Be Added Easily
1. Search button in AI Tutor (5 min)
2. Display results as chat messages (10 min)
3. Use preview widget in chat (15 min)
4. AI-triggered search (30 min)

---

## 🎓 Example Usage

### Basic Search
```dart
final videos = await premiumService.searchYouTube('Flutter tutorials');
print('Found ${videos.length} videos');
```

### Search with Limit
```dart
final videos = await premiumService.searchYouTube(
  'Flutter animations',
  maxResults: 10,
);
```

### Display Video Info
```dart
for (var video in videos) {
  print('Title: ${video.title}');
  print('Channel: ${video.channelTitle}');
  print('URL: ${video.youtubeUrl}');
  print('Thumbnail: ${video.thumbnailUrl}');
  print('Published: ${video.publishedAt}');
  print('---');
}
```

### Open Video in Browser
```dart
import 'package:url_launcher/url_launcher.dart';

Future<void> openVideo(YouTubeVideo video) async {
  final url = Uri.parse(video.youtubeUrl);
  if (await canLaunchUrl(url)) {
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }
}
```

---

## 📚 Dependencies Required

### Already Installed ✅
```yaml
dio: ^5.x.x                    # HTTP client
flutter_dotenv: ^5.x.x         # Environment variables
cached_network_image: ^3.x.x   # Image caching
url_launcher: ^6.x.x           # Open links
```

### For Inline Playback (Optional)
```yaml
youtube_player_flutter: ^9.x.x  # YouTube player widget
```

---

## 🔗 Important URLs

- **API Console**: https://console.cloud.google.com/
- **API Documentation**: https://developers.google.com/youtube/v3
- **Quota Calculator**: https://developers.google.com/youtube/v3/determine_quota_cost
- **API Reference**: https://developers.google.com/youtube/v3/docs

---

## 🎯 Next Steps

### To Integrate into AI Tutor (1-2 hours):
1. ✅ Read this guide (you're doing it!)
2. ⏭️ Get YouTube API key (2 min)
3. ⏭️ Add to `.env` file (30 sec)
4. ⏭️ Add search button to AI Tutor UI (5 min)
5. ⏭️ Connect search to chat messages (15 min)
6. ⏭️ Use YouTubeLinkPreview in chat bubbles (20 min)
7. ⏭️ Test with real searches (5 min)
8. ⏭️ Add AI-triggered search logic (30 min)
9. ⏭️ Error handling and polish (30 min)

**Total Time**: ~1.5 hours

---

## 💡 Pro Tips

1. **Cache search results** to avoid hitting quota limits
2. **Use specific search queries** for better results
3. **Display 3-5 videos max** to avoid overwhelming users
4. **Show thumbnails** - they get 10x more engagement
5. **Open externally** - in-app playback requires extra packages
6. **Check quotas daily** in Google Cloud Console
7. **Request quota increase** if you hit limits frequently
8. **Use `videoEmbeddable: true`** in search params for playable videos

---

## 📋 Checklist: Am I Ready?

Before integrating YouTube into AI Tutor:

- [ ] I have a Google Cloud Console account
- [ ] I have created a project
- [ ] I have enabled YouTube Data API v3
- [ ] I have created an API key
- [ ] I have added the key to `.env` file
- [ ] I have tested `searchYouTube()` works
- [ ] I understand the quota limits (100 searches/day)
- [ ] I have read the integration code snippets
- [ ] I know where to add the search button
- [ ] I understand how YouTubeLinkPreview works

---

## 🎬 Summary

### The Big Picture
YouTube search is **implemented and ready**, but **not connected** to AI Tutor yet. The code exists, the API is configured, the widgets are beautiful - you just need to wire it up!

### What You Have
- ✅ Working YouTube Search API
- ✅ Beautiful preview widgets
- ✅ Complete video data models
- ✅ Configuration system

### What You Need
- 🔑 YouTube API key (get in 2 minutes)
- 🔌 Connect search to AI Tutor UI (1-2 hours)
- 🧪 Test and polish (30 minutes)

### Time Investment
- **Minimum**: 5 minutes to test existing code
- **Basic Integration**: 1 hour
- **Full Integration**: 2 hours
- **Production Polish**: 3 hours

---

**Created**: 2024
**Purpose**: Quick reference for YouTube implementation
**For**: Developers integrating YouTube into FLAIRE AI Tutor
**Status**: YouTube API ready, integration pending
