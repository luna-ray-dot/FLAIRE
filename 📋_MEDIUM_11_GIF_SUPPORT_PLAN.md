# 📋 Medium Priority #11: GIF Support - Implementation Plan

**Date**: December 18, 2025  
**Status**: 🔄 Planning Phase  
**Priority**: Medium (11/24)

---

## 🎯 OBJECTIVE

Add comprehensive GIF support to group chat, including:
- 🎬 GIF picker with search (Giphy API)
- 🖼️ GIF preview and playback in chat messages
- 📤 GIF upload and sharing
- 💾 GIF caching for performance
- 🎨 Animation controls

---

## 🔍 CURRENT STATE ANALYSIS

### Existing Infrastructure ✅

1. **Message Type Support**:
   - `MessageType.image` enum exists in `/lib/models/groups/group_message.dart`
   - GIF MIME type (`image/gif`) already handled in `group_chat_screen.dart` line 1869-1870
   - GIF detection in `group_info_screen.dart` (lines 746, 763, 2288)

2. **Image Handling**:
   - `CachedNetworkImage` package for image caching
   - `image_picker` package for photo selection
   - Firebase Storage for media uploads
   - Existing image upload/display logic in `message_input.dart`

3. **Attachment System**:
   - `AttachmentPicker` widget supports multiple file types
   - `AttachmentType` enum (photo, video, document, audio, camera, location, contact)
   - Modal bottom sheet for attachment selection

4. **File Extensions**:
   - GIF already in allowed extensions list (from upload_screen.dart):
     ```dart
     allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'jpg', 'jpeg', 'png', 'gif']
     ```

### What's Missing ❌

1. **No GIF Picker Widget** - Need to create
2. **No Giphy API Integration** - Need API key and service
3. **No GIF Search** - Need search functionality
4. **No GIF-specific UI** - Currently treated as static images
5. **No Animation Controls** - Play/pause not implemented
6. **No Trending/Category Browse** - Just search

---

## 📦 REQUIRED PACKAGES

### New Package to Add:
```yaml
dependencies:
  giphy_get: ^4.0.0  # Official Giphy SDK for Flutter
  # OR
  giphy_picker: ^3.0.1  # Alternative GIF picker
```

### Alternative: Manual HTTP Implementation
```yaml
dependencies:
  http: ^1.2.2  # Already in pubspec
  # Use Giphy REST API directly
```

---

## 🔑 API CONFIGURATION

### Giphy API Key Setup

1. **Get API Key**:
   - Go to: https://developers.giphy.com/
   - Create app → Get API Key
   - Free tier: 1000 requests/day

2. **Add to `.env`**:
   ```env
   GIPHY_API_KEY=your_giphy_api_key_here
   ```

3. **Add to `ai_config.dart`**:
   ```dart
   static String get giphyAPIKey =>
       const String.fromEnvironment('GIPHY_API_KEY').isNotEmpty
           ? const String.fromEnvironment('GIPHY_API_KEY')
           : dotenv.env['GIPHY_API_KEY'] ?? '';
   ```

---

## 🏗️ IMPLEMENTATION PLAN

### Phase 1: API Service (Est: 30 min)

**File**: `/lib/services/giphy_service.dart` (NEW)

```dart
class GiphyService {
  final String apiKey = AIConfig.giphyAPIKey;
  final String baseUrl = 'https://api.giphy.com/v1/gifs';
  
  // Search GIFs
  Future<List<GifModel>> searchGifs(String query, {int limit = 20});
  
  // Get trending GIFs
  Future<List<GifModel>> getTrendingGifs({int limit = 20});
  
  // Get GIF by ID
  Future<GifModel?> getGifById(String id);
}
```

### Phase 2: GIF Model (Est: 15 min)

**File**: `/lib/models/gif_model.dart` (NEW)

```dart
class GifModel {
  final String id;
  final String title;
  final String previewUrl;     // Low-res preview (gif)
  final String originalUrl;    // High-res original (gif)
  final String stillUrl;       // Static preview image
  final int width;
  final int height;
  final int size;              // File size in bytes
  final String username;       // Giphy uploader
  
  GifModel({...});
  
  factory GifModel.fromGiphyJson(Map<String, dynamic> json);
  Map<String, dynamic> toJson();
}
```

### Phase 3: GIF Picker Widget (Est: 2 hours)

**File**: `/lib/widgets/groups/gif_picker.dart` (NEW)

```dart
class GifPicker extends StatefulWidget {
  final Function(GifModel) onGifSelected;
  final VoidCallback? onDismiss;
  
  // Features:
  // - Search bar with debounce
  // - Trending tab
  // - Search results grid
  // - GIF preview on tap
  // - Loading states
  // - Error handling
  // - Glassmorphic design
}
```

**UI Design**:
```
┌──────────────────────────────────┐
│  🔍 Search GIFs...           [X] │
├──────────────────────────────────┤
│ [Trending] [Recent]              │
├──────────────────────────────────┤
│  ┌────┐ ┌────┐ ┌────┐            │
│  │GIF1│ │GIF2│ │GIF3│            │
│  └────┘ └────┘ └────┘            │
│  ┌────┐ ┌────┐ ┌────┐            │
│  │GIF4│ │GIF5│ │GIF6│            │
│  └────┘ └────┘ └────┘            │
└──────────────────────────────────┘
```

### Phase 4: Integration with Message Input (Est: 30 min)

**File**: `/lib/widgets/groups/message_input.dart` (MODIFY)

**Add GIF button to attachment options**:
```dart
_buildAttachmentOption(
  icon: Icons.gif,
  label: 'GIF',
  color: Colors.orange,
  onTap: () {
    Navigator.pop(context);
    _showGifPicker();
  },
),
```

**Add GIF picker method**:
```dart
void _showGifPicker() {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => GifPicker(
      onGifSelected: (gif) {
        _sendGifMessage(gif);
        Navigator.pop(context);
      },
      onDismiss: () => Navigator.pop(context),
    ),
  );
}
```

**Add send GIF method**:
```dart
Future<void> _sendGifMessage(GifModel gif) async {
  final authProvider = context.read<AuthProvider>();
  
  await groupChatService.sendMessage(
    groupId: widget.groupId,
    channelId: widget.channelId,
    senderId: authProvider.user?.id ?? '',
    senderName: authProvider.user?.displayName ?? 'Anonymous',
    content: gif.title,
    type: MessageType.image,
    media: [
      MessageMedia(
        url: gif.originalUrl,
        type: 'image/gif',
        thumbnailUrl: gif.stillUrl,
        width: gif.width.toDouble(),
        height: gif.height.toDouble(),
        size: gif.size,
      )
    ],
  );
}
```

### Phase 5: GIF Display in Chat (Est: 1 hour)

**File**: `/lib/screens/groups/group_chat_screen.dart` (MODIFY)

**Enhance image display to handle GIFs**:

Current code (around line 1100):
```dart
if (message.type == MessageType.image && message.media.isNotEmpty)
  _buildImageMessage(message.media.first)
```

**Add GIF-specific rendering**:
```dart
Widget _buildImageMessage(MessageMedia media) {
  final isGif = media.type?.toLowerCase().contains('gif') ?? false;
  
  if (isGif) {
    return _buildGifMessage(media);
  }
  
  return CachedNetworkImage(...);
}

Widget _buildGifMessage(MessageMedia media) {
  return GestureDetector(
    onTap: () => _showFullScreenGif(media),
    child: ClipRRectRect(
      borderRadius: BorderRadius.circular(12),
      child: CachedNetworkImage(
        imageUrl: media.url,
        width: 250,
        height: 200,
        fit: BoxFit.cover,
        placeholder: (context, url) => Image.network(
          media.thumbnailUrl ?? media.url,
          fit: BoxFit.cover,
        ),
        errorWidget: (context, url, error) => const Icon(Icons.error),
      ),
    ),
  );
}
```

### Phase 6: Full Screen GIF Viewer (Est: 45 min)

**File**: `/lib/widgets/groups/gif_viewer.dart` (NEW)

```dart
class FullScreenGifViewer extends StatelessWidget {
  final MessageMedia media;
  
  // Features:
  // - Full screen display
  // - Pinch to zoom
  // - Swipe to dismiss
  // - Share button
  // - Download button (optional)
}
```

---

## 🎨 UI/UX SPECIFICATIONS

### GIF Picker Design:
- **Background**: Glassmorphic with backdrop blur
- **Search Bar**: Real-time search with 500ms debounce
- **Grid**: 3 columns, 2:1 aspect ratio
- **Loading**: Shimmer placeholders
- **Error**: Retry button with error message
- **Animation**: Fade in + slide up (300ms)

### Chat Integration:
- **Size**: Max width 250px, max height 200px
- **Corner Radius**: 12px (matches other media)
- **Placeholder**: Static still image while loading
- **Tap Action**: Full screen viewer
- **Long Press**: Standard message actions (react, reply, delete)

### Performance:
- **Caching**: Use `CachedNetworkImage` for all GIF URLs
- **Preview**: Load still image first, then GIF on viewport
- **Lazy Loading**: Only load GIFs in visible viewport
- **Memory**: Limit concurrent GIF animations to 3

---

## 📁 FILE STRUCTURE

```
lib/
├── models/
│   └── gif_model.dart                    ← NEW (80 lines)
├── services/
│   └── giphy_service.dart                ← NEW (200 lines)
├── widgets/
│   └── groups/
│       ├── gif_picker.dart               ← NEW (500 lines)
│       └── gif_viewer.dart               ← NEW (200 lines)
├── screens/
│   └── groups/
│       └── group_chat_screen.dart        ← MODIFY (+100 lines)
└── config/
    └── ai_config.dart                    ← MODIFY (+10 lines)
```

**Total New Code**: ~980 lines  
**Modified Code**: ~110 lines  
**Total Impact**: ~1,090 lines

---

## ✅ ACCEPTANCE CRITERIA

### Must Have:
- [ ] GIF picker opens from attachment menu
- [ ] Search GIFs by keyword (Giphy API)
- [ ] Display trending GIFs
- [ ] Select and send GIF in chat
- [ ] GIF displays in message bubble
- [ ] GIF animates automatically
- [ ] Tap GIF for full screen view
- [ ] GIFs cached for performance
- [ ] Error handling for API failures
- [ ] Loading states for search

### Nice to Have:
- [ ] Recent GIFs tab (local storage)
- [ ] Favorite GIFs (save to Firestore)
- [ ] GIF categories (reactions, animals, etc.)
- [ ] Animation controls (play/pause)
- [ ] GIF download button
- [ ] Share GIF to other apps
- [ ] GIF file size indicator
- [ ] Sticker support (separate from GIFs)

---

## 🚨 POTENTIAL ISSUES

### Issue 1: API Rate Limits
- **Problem**: Giphy free tier = 1000 requests/day
- **Solution**: Implement aggressive caching, show trending first
- **Fallback**: Show cached/recent GIFs if API limit reached

### Issue 2: Large File Sizes
- **Problem**: GIFs can be 5-10MB+
- **Solution**: Use preview URLs, warn users on slow connections
- **Fallback**: Option to send as link instead of upload

### Issue 3: Memory Usage
- **Problem**: Multiple animated GIFs = high RAM usage
- **Solution**: Limit concurrent animations to 3, pause off-screen GIFs
- **Fallback**: Option to disable auto-play

### Issue 4: Firebase Storage Costs
- **Problem**: Storing GIF files in Firebase = expensive
- **Solution**: Store Giphy URLs directly, not files
- **Note**: This means GIFs depend on Giphy staying online

---

## 🔄 IMPLEMENTATION STRATEGY

### Approach: Direct URL Reference (RECOMMENDED)

**Pros**:
- ✅ No storage costs
- ✅ Fast implementation
- ✅ Always latest GIF
- ✅ No upload time

**Cons**:
- ❌ Depends on Giphy service
- ❌ URLs may expire

**Implementation**:
```dart
// Store Giphy URL in message
media: [
  MessageMedia(
    url: gif.originalUrl,           // Giphy CDN URL
    type: 'image/gif',
    thumbnailUrl: gif.stillUrl,
    externalId: gif.id,             // Giphy ID for re-fetching
  )
]
```

### Alternative: Upload to Firebase Storage

**Pros**:
- ✅ Full control
- ✅ Permanent storage
- ✅ No external dependencies

**Cons**:
- ❌ Storage costs ($0.026/GB)
- ❌ Upload time delay
- ❌ Bandwidth costs

**Not recommended for GIFs due to file sizes**

---

## 📊 ESTIMATED EFFORT

| Task | Time | Difficulty |
|------|------|------------|
| GiphyService | 30 min | Easy |
| GifModel | 15 min | Easy |
| GifPicker Widget | 2 hours | Medium |
| Message Input Integration | 30 min | Easy |
| Chat Display | 1 hour | Medium |
| Full Screen Viewer | 45 min | Easy |
| Testing & Polish | 1 hour | Easy |
| **TOTAL** | **~6 hours** | **Medium** |

---

## 🎯 SUCCESS METRICS

### Functionality:
- ✅ User can search and send GIFs (core feature)
- ✅ GIFs display and animate in chat
- ✅ No performance degradation with multiple GIFs
- ✅ API errors handled gracefully

### Quality:
- ✅ Zero compilation errors
- ✅ Zero warnings
- ✅ Matches existing UI design language
- ✅ Smooth animations (60fps)

### User Experience:
- ✅ Picker opens in <300ms
- ✅ Search results in <1s
- ✅ GIF sends in <2s
- ✅ Intuitive interface

---

## 🚀 NEXT STEPS

1. **Get Giphy API Key** (5 min)
   - Sign up at https://developers.giphy.com/
   - Create app → Copy API key
   - Add to `.env` and `ai_config.dart`

2. **Add giphy_get Package** (2 min)
   - Add to `pubspec.yaml`
   - Run `flutter pub get`

3. **Create GiphyService** (30 min)
   - Implement search
   - Implement trending
   - Add error handling

4. **Build GifPicker Widget** (2 hours)
   - Search UI
   - Grid display
   - Selection logic

5. **Integrate with Chat** (1 hour)
   - Add GIF button to attachments
   - Connect picker to message send
   - Update message display

6. **Test & Polish** (1 hour)
   - Test search functionality
   - Test message sending
   - Test display in chat
   - Fix any issues

---

## 📝 NOTES

- Similar to voice notes, some infrastructure already exists (image handling, caching)
- Main work is GIF picker UI and Giphy API integration
- Can leverage existing `CachedNetworkImage` for performance
- GIF = special case of image, so MessageType.image works
- Future enhancement: Separate `MessageType.gif` for better analytics

---

**Ready to start implementation!** 🚀

Type "continue" to begin Phase 1 (Giphy Service)
