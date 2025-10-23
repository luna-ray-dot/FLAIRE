# 🔧 INTEGRATION GUIDE - Organized AI Chat Screen

## Quick Start (5 Minutes)

### Step 1: Find Your Navigation Code
Look for where you currently navigate to the AI chat screen. It might be in:
- `lib/screens/dashboard/dashboard_screen.dart`
- `lib/screens/home/home_screen.dart`
- `lib/widgets/ai_chat_button.dart`
- Or any screen with an AI chat button

### Step 2: Update the Import
```dart
// OLD (remove or comment out)
import 'package:flaire/screens/ai/premium_ai_chat_screen.dart';

// NEW (add this)
import 'package:flaire/screens/ai/organized_ai_chat_screen.dart';
```

### Step 3: Update the Navigation
```dart
// OLD (find this code)
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => const PremiumAIChatScreen(),
  ),
);

// NEW (replace with this)
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => const OrganizedAIChatScreen(),
  ),
);
```

### Step 4: Test It!
1. Run the app
2. Navigate to AI chat
3. You should see the new organized screen with 5 tabs!

---

## Common Navigation Patterns

### Pattern 1: Direct Button Press
```dart
ElevatedButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const OrganizedAIChatScreen(),
      ),
    );
  },
  child: const Text('AI Chat'),
)
```

### Pattern 2: Named Routes
If you're using named routes, update your route definition:

```dart
// In your main.dart or route file
routes: {
  '/ai-chat': (context) => const OrganizedAIChatScreen(),
  // ... other routes
}

// Navigate using:
Navigator.pushNamed(context, '/ai-chat');
```

### Pattern 3: Bottom Navigation
```dart
// In your BottomNavigationBar onTap handler
void _onTabTapped(int index) {
  if (index == 2) { // Assuming AI is the 3rd tab
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const OrganizedAIChatScreen(),
      ),
    );
  }
}
```

### Pattern 4: Drawer Menu
```dart
ListTile(
  leading: const Icon(Icons.smart_toy),
  title: const Text('AI Assistant'),
  onTap: () {
    Navigator.pop(context); // Close drawer
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const OrganizedAIChatScreen(),
      ),
    );
  },
)
```

---

## Testing Checklist

After integration, test these features:

### ✅ Chat Tab
- [ ] Can send messages
- [ ] AI responds
- [ ] Messages align correctly (user right, AI left)
- [ ] Copy button works
- [ ] Speak button works
- [ ] Auto-scrolls to latest message

### ✅ Voice Tab
- [ ] Shows waveform visualizers
- [ ] "Talk" button initiates voice chat
- [ ] Can hear your voice being processed
- [ ] AI responds with voice
- [ ] "Stop" button ends conversation

### ✅ Create Tab
- [ ] Can switch between Image/Video
- [ ] Can enter prompts
- [ ] Images/videos generate successfully
- [ ] Grid displays content correctly
- [ ] Download buttons appear

### ✅ YouTube Tab
- [ ] Search bar accepts input
- [ ] Results show with thumbnails
- [ ] "Watch" button opens YouTube app
- [ ] Empty state shows when no results

### ✅ Tools Tab - Gmail
- [ ] Can load inbox
- [ ] Emails display correctly
- [ ] Unread indicator shows (blue dot)
- [ ] Timestamps format properly
- [ ] Compose button shows

### ✅ Tools Tab - Maps
- [ ] Can search places
- [ ] Results show with details
- [ ] Ratings display
- [ ] "Open now" indicator works
- [ ] Empty state shows when no results

---

## Troubleshooting

### Issue: "OrganizedAIChatScreen not found"
**Solution**: Make sure you imported the file:
```dart
import 'package:flaire/screens/ai/organized_ai_chat_screen.dart';
```

### Issue: "Services not initialized"
**Solution**: Services initialize automatically. If you see errors, check:
1. API keys in `.env` file
2. Internet connection
3. Console for specific error messages

### Issue: "Voice not working"
**Solution**: Check:
1. Microphone permissions granted
2. Speaker/headphones connected
3. Device volume not muted

### Issue: "Gmail not loading"
**Solution**: 
1. User must sign in with Google account
2. Check Gmail API is enabled in Google Cloud Console
3. Verify OAuth scopes are correct

### Issue: "Maps not showing results"
**Solution**:
1. Verify Google Maps API key in `.env`
2. Check API key has Maps Places API enabled
3. Ensure billing is enabled in Google Cloud

---

## Performance Tips

### Optimize Large Chat Histories
If chat becomes slow with many messages:
```dart
// Add pagination or limit messages
final displayMessages = _chatMessages.length > 50
    ? _chatMessages.sublist(_chatMessages.length - 50)
    : _chatMessages;
```

### Cache Generated Content
For images/videos, consider local caching:
```dart
// Save to device storage instead of just memory
// Use path_provider + image_picker for persistence
```

### Preload Services
For faster tab switching, preload in initState:
```dart
@override
void initState() {
  super.initState();
  _initializeServices();
  _preloadGmailService(); // Add this
  _preloadMapsService(); // Add this
}
```

---

## Customization Examples

### Change Tab Order
In `_buildTabBar()`, reorder the tabs array:
```dart
tabs: const [
  Tab(icon: Icon(Icons.chat), text: 'Chat'),
  Tab(icon: Icon(Icons.build), text: 'Tools'), // Moved Tools to 2nd
  Tab(icon: Icon(Icons.mic), text: 'Voice'),  // Moved Voice to 3rd
  // ... etc
]
```

### Change Theme Colors
In the `build()` method, update gradient colors:
```dart
gradient: LinearGradient(
  colors: [
    const Color(0xFFYOUR_COLOR_1), // Change these
    const Color(0xFFYOUR_COLOR_2),
    const Color(0xFFYOUR_COLOR_3),
  ],
)
```

### Add More Tools
In `_buildToolsTab()`, add a 4th tool option:
```dart
Expanded(
  child: _buildToolButton(
    label: 'Calendar',
    icon: Icons.calendar_today,
    isSelected: _toolsTab == 'calendar',
    onTap: () => setState(() => _toolsTab = 'calendar'),
  ),
)
```

Then add the corresponding content method:
```dart
Widget _buildCalendarContent() {
  // Your calendar UI here
}
```

---

## Migration from Old Screen

### Keep Old Screen (Parallel Migration)
1. Keep both screens in your project
2. Test new screen thoroughly
3. Gradually migrate users
4. Remove old screen when confident

### Complete Migration
1. Update all navigation to new screen
2. Test all entry points
3. Delete old screen file:
   ```bash
   rm lib/screens/ai/premium_ai_chat_screen.dart
   ```
4. Clean up unused imports across project

---

## API Requirements

Ensure these APIs are enabled in Google Cloud Console:

### For Gmail Tool
- ✅ Gmail API
- ✅ Google Sign-In (OAuth 2.0)

### For Maps Tool
- ✅ Maps JavaScript API
- ✅ Places API
- ✅ Geocoding API
- ✅ Directions API

### For Other Features
- ✅ YouTube Data API v3 (for video search)
- ✅ OpenAI API (for ChatGPT)
- ✅ Hugging Face API (for image/video generation)

---

## Environment Variables

Ensure your `.env` file contains:

```env
# OpenAI (ChatGPT)
OPENAI_API_KEY=sk-...

# Hugging Face (Image/Video Generation)
HUGGINGFACE_API_KEY=hf_...

# YouTube
YOUTUBE_API_KEY=AIza...

# Google Maps
GOOGLE_MAPS_API_KEY=AIza...

# Google Sign-In (for Gmail)
# Configured in Google Cloud Console
```

---

## Next Steps

After successful integration:

1. **Monitor Performance**: Watch for any lag or memory issues
2. **Collect Feedback**: Ask users about the new organized layout
3. **Add Analytics**: Track which tabs are most used
4. **Enhance Features**: Based on usage data, prioritize improvements
5. **Optimize**: Fine-tune loading times, caching strategies

---

## Support

If you encounter issues:

1. **Check console logs** for error messages
2. **Verify API keys** are correctly configured
3. **Test internet connection** for API calls
4. **Check permissions** (microphone, camera, etc.)
5. **Review error messages** in snackbars

Need help? The code is well-documented and organized for easy debugging!

**Happy coding!** 🚀
