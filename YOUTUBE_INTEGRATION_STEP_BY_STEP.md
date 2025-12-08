# 🎯 YouTube Integration Guide for AI Tutor

## 📋 Complete Step-by-Step Integration

This guide shows **exactly how** to integrate YouTube search into the AI Tutor chat screen.

---

## ⚡ Prerequisites

Before starting:
- ✅ YouTube API key from Google Cloud Console
- ✅ API key added to `.env` file
- ✅ `searchYouTube()` method exists in `PremiumAIService`
- ✅ `YouTubeLinkPreview` widget exists

---

## 🚀 Integration Option 1: Simple Button-Based (Recommended)

### Step 1: Add YouTube Search Button (5 minutes)

Add to `unified_ai_chat_screen.dart` app bar actions:

```dart
// Around line 400, in AppBar actions array:
AppBar(
  title: const Text('AI Tutor'),
  actions: [
    // ... existing buttons ...
    
    // ✅ ADD THIS: YouTube search button
    IconButton(
      icon: const Icon(Icons.video_library),
      tooltip: 'Search YouTube Videos',
      onPressed: _showYouTubeSearchDialog,
    ),
    
    // ... rest of actions ...
  ],
)
```

### Step 2: Add Search Dialog Method (10 minutes)

Add this method to the `_UnifiedAIChatScreenState` class:

```dart
/// Shows dialog to search YouTube for educational videos
Future<void> _showYouTubeSearchDialog() async {
  final TextEditingController searchController = TextEditingController();
  
  final query = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: Colors.grey[900],
      title: Row(
        children: [
          Icon(Icons.video_library, color: Colors.red[400]),
          const SizedBox(width: 12),
          const Text(
            'Search YouTube',
            style: TextStyle(color: Colors.white),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: searchController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'e.g. "Flutter animations tutorial"',
              hintStyle: TextStyle(color: Colors.grey[600]),
              prefixIcon: Icon(Icons.search, color: Colors.grey[500]),
              filled: true,
              fillColor: Colors.grey[800],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            autofocus: true,
            onSubmitted: (value) {
              if (value.trim().isNotEmpty) {
                Navigator.pop(context, value.trim());
              }
            },
          ),
          const SizedBox(height: 12),
          Text(
            'I\'ll search YouTube and show you the top educational videos',
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final text = searchController.text.trim();
            if (text.isNotEmpty) {
              Navigator.pop(context, text);
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red[700],
          ),
          child: const Text('Search'),
        ),
      ],
    ),
  );

  if (query != null && query.isNotEmpty) {
    await _searchAndDisplayYouTubeVideos(query);
  }
}
```

### Step 3: Add Search and Display Method (15 minutes)

Add this method to handle the YouTube search:

```dart
/// Searches YouTube and displays results in chat
Future<void> _searchAndDisplayYouTubeVideos(String query) async {
  try {
    // Show user's search request
    _addMessage('Search YouTube for: "$query"', isUser: true);
    
    // Show loading state
    setState(() => _isLoading = true);

    // Search YouTube using PremiumAIService
    final videos = await widget.premiumService.searchYouTube(
      query,
      maxResults: 5, // Get top 5 videos
    );

    // Hide loading state
    setState(() => _isLoading = false);

    if (videos.isEmpty) {
      _addMessage(
        '❌ No videos found for "$query". Try a different search term!',
        isUser: false,
      );
      return;
    }

    // Add AI response with video count
    _addMessage(
      '📺 I found ${videos.length} educational videos about "$query":\n\n'
      'Tap any video to watch it on YouTube!',
      isUser: false,
    );

    // Add each video as a separate message with clickable link
    for (var i = 0; i < videos.length; i++) {
      final video = videos[i];
      final message = '''
${i + 1}. **${video.title}**
   📺 Channel: ${video.channelTitle}
   🔗 ${video.youtubeUrl}
   📅 Published: ${_formatDate(video.publishedAt)}
''';

      _addMessage(message, isUser: false);
      
      // Small delay between messages for better UX
      await Future.delayed(const Duration(milliseconds: 100));
    }

    // Add helpful tip
    _addMessage(
      '💡 Tip: Click the links above to open videos in YouTube!',
      isUser: false,
    );

  } catch (e) {
    setState(() => _isLoading = false);
    
    Logger.error('Failed to search YouTube: $e');
    
    _addMessage(
      '❌ Sorry, I couldn\'t search YouTube right now.\n\n'
      'Error: $e\n\n'
      '💡 Make sure your YouTube API key is configured in the .env file.',
      isUser: false,
    );
  }
}

/// Helper: Format date for display
String _formatDate(DateTime date) {
  final now = DateTime.now();
  final difference = now.difference(date);
  
  if (difference.inDays < 1) {
    return 'Today';
  } else if (difference.inDays < 7) {
    return '${difference.inDays} days ago';
  } else if (difference.inDays < 30) {
    return '${(difference.inDays / 7).floor()} weeks ago';
  } else if (difference.inDays < 365) {
    return '${(difference.inDays / 30).floor()} months ago';
  } else {
    return '${(difference.inDays / 365).floor()} years ago';
  }
}
```

### Step 4: Make YouTube Links Clickable (Already Done! ✅)

Your AI Tutor already has clickable links from the recent "real-time web browsing" feature, so YouTube URLs will automatically be clickable!

### Step 5: Test It! (5 minutes)

1. Restart your app
2. Open AI Tutor
3. Click the YouTube search button (video library icon)
4. Search for something like "Flutter animations"
5. Click the YouTube links in the results
6. Videos should open in YouTube app/browser!

**Total Time**: ~35 minutes ⚡

---

## 🎨 Integration Option 2: AI-Triggered (Advanced)

### Make AI Automatically Search YouTube

Let the AI decide when to search YouTube based on conversation context.

### Step 1: Update AI System Prompt

Modify your system prompt to include YouTube search capability:

```dart
// In your AI system message setup:
String _buildSystemPrompt() {
  return '''
You are an expert AI tutor helping students learn effectively.

**Special Abilities:**
- When students ask about video tutorials, demonstrations, or visual examples, you can search YouTube
- To search YouTube, include this in your response: [YOUTUBE_SEARCH: query]
- The system will automatically search and display results

**Examples:**
User: "Can you show me a Flutter animation tutorial?"
You: "I'll find some great video tutorials for you! [YOUTUBE_SEARCH: Flutter animation tutorial]"

User: "I need to see how dependency injection works in practice"
You: "Let me find visual examples! [YOUTUBE_SEARCH: dependency injection tutorial programming]"

Always explain what you're searching for before the [YOUTUBE_SEARCH: ] tag.
''';
}
```

### Step 2: Parse AI Responses for YouTube Triggers

Add a method to detect and handle YouTube search triggers:

```dart
/// Processes AI response and handles YouTube search triggers
Future<void> _processAIResponse(String response) async {
  // Check if AI triggered YouTube search
  final youtubePattern = RegExp(r'\[YOUTUBE_SEARCH:\s*(.+?)\]');
  final match = youtubePattern.firstMatch(response);
  
  if (match != null) {
    final query = match.group(1)!.trim();
    
    // Show AI's explanation (without the trigger tag)
    final explanation = response.replaceAll(youtubePattern, '').trim();
    if (explanation.isNotEmpty) {
      _addMessage(explanation, isUser: false);
    }
    
    // Execute YouTube search
    await _searchAndDisplayYouTubeVideos(query);
  } else {
    // Normal text response
    _addMessage(response, isUser: false);
  }
}
```

### Step 3: Use in AI Response Handler

Update your AI response handling:

```dart
Future<void> _sendMessage() async {
  // ... existing code to send message to AI ...
  
  try {
    final response = await _getAIResponse(userMessage);
    
    // ✅ Process response (handles YouTube triggers automatically)
    await _processAIResponse(response);
    
  } catch (e) {
    // ... error handling ...
  }
}
```

Now the AI can automatically search YouTube when appropriate! 🎉

---

## 🎬 Integration Option 3: With Video Previews (Pro)

### Add Beautiful YouTube Previews in Chat

Instead of just text links, show video thumbnails and info.

### Step 1: Import YouTubeLinkPreview Widget

Add import at top of `unified_ai_chat_screen.dart`:

```dart
import 'package:flaire/widgets/groups/link_preview_widget.dart';
```

### Step 2: Extend Message Model

Add YouTube video data to your message model:

```dart
class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final MessageType type; // Add if not exists
  final YouTubeVideo? youtubeVideo; // ✅ ADD THIS
  
  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.type = MessageType.text,
    this.youtubeVideo, // ✅ ADD THIS
  });
}

// Add MessageType enum if not exists
enum MessageType {
  text,
  youtube,
  image,
  // ... other types ...
}
```

### Step 3: Add YouTube Video Messages

Modify the search display method to include video data:

```dart
Future<void> _searchAndDisplayYouTubeVideos(String query) async {
  try {
    _addMessage('Search YouTube for: "$query"', isUser: true);
    setState(() => _isLoading = true);

    final videos = await widget.premiumService.searchYouTube(query, maxResults: 5);
    setState(() => _isLoading = false);

    if (videos.isEmpty) {
      _addMessage('❌ No videos found for "$query".', isUser: false);
      return;
    }

    _addMessage(
      '📺 Found ${videos.length} videos about "$query":',
      isUser: false,
    );

    // ✅ Add each video with full data
    for (var video in videos) {
      _addYouTubeMessage(video);
      await Future.delayed(const Duration(milliseconds: 100));
    }

  } catch (e) {
    setState(() => _isLoading = false);
    _addMessage('❌ Failed to search YouTube: $e', isUser: false);
  }
}

/// Adds a YouTube video message with preview
void _addYouTubeMessage(YouTubeVideo video) {
  setState(() {
    _messages.add(ChatMessage(
      text: video.title, // Title as main text
      isUser: false,
      timestamp: DateTime.now(),
      type: MessageType.youtube, // ✅ Mark as YouTube
      youtubeVideo: video, // ✅ Include full video data
    ));
  });
  _scrollToBottom();
}
```

### Step 4: Render YouTube Previews in Chat Bubbles

Update your chat bubble builder to show YouTube previews:

```dart
Widget _buildMessageBubble(ChatMessage message) {
  // For YouTube messages, show preview
  if (message.type == MessageType.youtube && message.youtubeVideo != null) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        child: YouTubeLinkPreview(
          url: message.youtubeVideo!.youtubeUrl,
          title: message.youtubeVideo!.title,
          channelName: message.youtubeVideo!.channelTitle,
          thumbnailUrl: message.youtubeVideo!.thumbnailUrl,
          onTap: () => _launchURL(message.youtubeVideo!.youtubeUrl),
        ),
      ),
    );
  }
  
  // For regular messages, existing bubble code
  return _buildTextBubble(message);
}

/// Helper: Launch YouTube URL
Future<void> _launchURL(String url) async {
  final uri = Uri.parse(url);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } else {
    _showError('Could not open $url');
  }
}
```

Now you have beautiful video previews in chat! 🎨

---

## 📊 Testing Checklist

### Basic Functionality
- [ ] YouTube search button appears in app bar
- [ ] Search dialog opens when button pressed
- [ ] Can enter search query
- [ ] Search executes without errors
- [ ] Results display in chat
- [ ] YouTube links are clickable
- [ ] Links open in YouTube app/browser

### Error Handling
- [ ] Shows error if API key not configured
- [ ] Shows error if network fails
- [ ] Shows "no results" if search returns empty
- [ ] Shows error if quota exceeded

### User Experience
- [ ] Loading indicator shows during search
- [ ] Results appear smoothly
- [ ] Videos are well-formatted
- [ ] Links are clearly visible
- [ ] Can search multiple times
- [ ] Results scroll properly

---

## 🐛 Troubleshooting

### "YouTube API Key not configured"
**Fix**: Add to `.env` file:
```bash
YOUTUBE_API_KEY=AIzaSyXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX
```

### Search button not appearing
**Fix**: Check you added it to the correct `actions` array in AppBar

### Links not clickable
**Fix**: Your recent "real-time web browsing" feature should already handle this. Check `_buildClickableText()` method.

### Videos open in wrong app
**Fix**: Use `LaunchMode.externalApplication` in `launchUrl()`

### Too many API calls
**Fix**: Add caching:
```dart
final Map<String, List<YouTubeVideo>> _searchCache = {};

Future<List<YouTubeVideo>> _getCachedSearch(String query) async {
  if (_searchCache.containsKey(query)) {
    return _searchCache[query]!;
  }
  
  final videos = await widget.premiumService.searchYouTube(query);
  _searchCache[query] = videos;
  return videos;
}
```

---

## 🎯 What You Get

### After Basic Integration (Option 1):
- ✅ YouTube search button in AI Tutor
- ✅ Search dialog with text input
- ✅ Top 5 video results in chat
- ✅ Clickable YouTube links
- ✅ Opens videos externally

**Time**: 35 minutes
**Complexity**: Easy

### After AI-Triggered Integration (Option 2):
- ✅ Everything from Option 1
- ✅ AI automatically searches when appropriate
- ✅ More natural conversation flow
- ✅ AI explains before searching

**Time**: +30 minutes (1 hour total)
**Complexity**: Medium

### After Preview Integration (Option 3):
- ✅ Everything from Options 1 & 2
- ✅ Beautiful video thumbnails
- ✅ Video metadata display
- ✅ Professional appearance
- ✅ Better engagement

**Time**: +45 minutes (1.75 hours total)
**Complexity**: Medium-Hard

---

## 🚀 Recommended Approach

### For Quick Testing (Today):
1. Do **Option 1** - Button-based search (35 min)
2. Test with a few searches
3. Verify API key works
4. Check quota usage

### For Production (This Week):
1. Start with Option 1
2. Add Option 2 for AI-triggered search
3. Consider Option 3 for better UX
4. Add error handling
5. Implement caching
6. Monitor quota usage

### For Best Experience (This Month):
1. Complete all 3 options
2. Add inline video playback (requires `youtube_player_flutter`)
3. Add video bookmarking
4. Add transcript integration
5. Add related video suggestions
6. Add video notes/timestamps

---

## 📈 Expected User Experience

### Before Integration:
```
User: "Can you show me a Flutter animation tutorial?"
AI: "I recommend searching YouTube for Flutter animations tutorials."
User: [Has to manually search YouTube]
```

### After Integration:
```
User: "Can you show me a Flutter animation tutorial?"
AI: "I'll find some great video tutorials for you!"
[Automatically searches YouTube]
AI: "📺 I found 5 educational videos about Flutter animations:

1. **Flutter Animations Tutorial - The Basics**
   📺 Channel: Flutter
   🔗 https://www.youtube.com/watch?v=...
   📅 Published: 2 weeks ago

2. **Advanced Flutter Animations**
   📺 Channel: Reso Coder
   🔗 https://www.youtube.com/watch?v=...
   📅 Published: 1 month ago

[... 3 more videos ...]"

[User clicks link → Opens YouTube → Watches video → Learns! 🎉]
```

**Much better experience!** 🚀

---

## 📚 Files You'll Modify

1. **unified_ai_chat_screen.dart** (~100 lines added)
   - Add search button to AppBar
   - Add search dialog method
   - Add search and display method
   - Add date formatting helper
   - Optionally: Add AI trigger parsing
   - Optionally: Add preview rendering

2. **No other files needed!**
   - Everything else is already implemented
   - YouTubeLinkPreview exists
   - searchYouTube() exists
   - YouTubeVideo model exists
   - Configuration exists

**Total Code Added**: ~100-150 lines

---

## 🎓 Learning Resources

### YouTube Data API v3
- [Official Docs](https://developers.google.com/youtube/v3)
- [Search API Reference](https://developers.google.com/youtube/v3/docs/search/list)
- [Quota Calculator](https://developers.google.com/youtube/v3/determine_quota_cost)

### Flutter URL Launcher
- [Package Docs](https://pub.dev/packages/url_launcher)
- [Launch Modes](https://pub.dev/documentation/url_launcher/latest/url_launcher/LaunchMode.html)

### YouTube Player (Optional)
- [youtube_player_flutter](https://pub.dev/packages/youtube_player_flutter)

---

## ✅ Final Checklist

Before considering YouTube integration complete:

- [ ] YouTube API key obtained from Google Cloud Console
- [ ] API key added to `.env` file
- [ ] YouTube Data API v3 enabled in Google Cloud
- [ ] Search button added to AI Tutor app bar
- [ ] Search dialog implemented and working
- [ ] Search method calls `premiumService.searchYouTube()`
- [ ] Results display nicely in chat
- [ ] YouTube links are clickable
- [ ] Links open in YouTube app/browser
- [ ] Error handling for no API key
- [ ] Error handling for no results
- [ ] Error handling for network errors
- [ ] Loading indicator shows during search
- [ ] Tested with multiple search queries
- [ ] Verified API quota usage in Google Cloud Console
- [ ] User-friendly error messages
- [ ] Date formatting looks good
- [ ] Chat scrolls to new messages
- [ ] Can perform multiple searches
- [ ] Documentation updated (optional)

---

## 🎉 Success!

After completing this integration, your AI Tutor will have:
- 🔍 YouTube search capability
- 📺 Educational video recommendations
- 🔗 Clickable video links
- 🎨 Beautiful video previews (if Option 3)
- 🤖 AI-triggered search (if Option 2)
- ⚡ Fast, responsive UX

**Students can now discover relevant educational videos directly in the AI Tutor chat!** 🚀

---

**Created**: 2024
**Purpose**: Step-by-step YouTube integration for AI Tutor
**Estimated Time**: 35 minutes (basic) to 2 hours (full)
**Difficulty**: Easy to Medium
