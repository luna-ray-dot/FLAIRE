# 🧭 Notification Navigation Implementation Guide

## ✅ What's Implemented

The notification handler now:
1. ✅ Retrieves task data from Firestore
2. ✅ Extracts the conversation ID
3. ✅ Logs navigation intent
4. ✅ Has proper error handling

## 📍 Current State

```dart
void _handleNotificationTap(NotificationResponse response) async {
  final taskId = response.payload;
  // ... retrieves conversationId from Firestore
  Logger.info('📍 Should navigate to conversation: $conversationId');
  // Ready for navigation implementation
}
```

## 🚀 Three Ways to Implement Full Navigation

### Option 1: Global Navigation Key (Recommended) ⭐

**Step 1**: Add global navigation key in `main.dart`:
```dart
// In main.dart
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey, // ← Add this
      // ... rest of your app
    );
  }
}
```

**Step 2**: Update `background_image_generation_service.dart`:
```dart
import 'package:flutter/material.dart';
import 'main.dart'; // Import to access navigatorKey

void _handleNotificationTap(NotificationResponse response) async {
  // ... existing code to get conversationId
  
  // Navigate using global key
  navigatorKey.currentState?.pushNamed(
    '/ai-tutor-chat',
    arguments: {'conversationId': conversationId},
  );
}
```

**Step 3**: Add route in `main.dart`:
```dart
routes: {
  '/ai-tutor-chat': (context) {
    final args = ModalRoute.of(context)?.settings.arguments as Map?;
    final conversationId = args?['conversationId'] as String?;
    return UnifiedAIChatScreen(conversationId: conversationId);
  },
}
```

---

### Option 2: Navigation Service Singleton

**Step 1**: Create `lib/services/navigation_service.dart`:
```dart
import 'package:flutter/material.dart';

class NavigationService {
  static final NavigationService _instance = NavigationService._internal();
  factory NavigationService() => _instance;
  NavigationService._internal();

  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  Future<void> navigateToConversation(String conversationId) async {
    await navigatorKey.currentState?.pushNamed(
      '/ai-tutor-chat',
      arguments: {'conversationId': conversationId},
    );
  }
}
```

**Step 2**: Use in `main.dart`:
```dart
MaterialApp(
  navigatorKey: NavigationService().navigatorKey,
  // ... rest
)
```

**Step 3**: Use in notification handler:
```dart
void _handleNotificationTap(NotificationResponse response) async {
  // ... get conversationId
  await NavigationService().navigateToConversation(conversationId);
}
```

---

### Option 3: Callback Registration

**Step 1**: Add callback to service:
```dart
class BackgroundImageGenerationService {
  Function(String conversationId)? _onNavigateToConversation;

  void registerNavigationCallback(Function(String conversationId) callback) {
    _onNavigateToConversation = callback;
  }

  void _handleNotificationTap(NotificationResponse response) async {
    // ... get conversationId
    _onNavigateToConversation?.call(conversationId);
  }
}
```

**Step 2**: Register in `unified_ai_chat_screen.dart`:
```dart
@override
void initState() {
  super.initState();
  
  _backgroundImageService.registerNavigationCallback((conversationId) {
    // Navigate to conversation
    // ... your navigation logic
  });
}
```

---

## 🎯 Recommended Implementation: Option 1

Option 1 is the simplest and most straightforward. Here's the complete implementation:

### Complete Code Changes:

#### 1. `main.dart` - Add Global Navigation Key
```dart
import 'package:flutter/material.dart';

// Create global navigation key
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FLAIRE',
      navigatorKey: navigatorKey, // ← Add this line
      
      // Add route for AI Tutor Chat
      routes: {
        '/': (context) => const HomeScreen(),
        '/ai-tutor-chat': (context) {
          final args = ModalRoute.of(context)?.settings.arguments as Map?;
          final conversationId = args?['conversationId'] as String?;
          return UnifiedAIChatScreen(conversationId: conversationId);
        },
      },
      
      // ... rest of your app config
    );
  }
}
```

#### 2. `background_image_generation_service.dart` - Add Navigation
```dart
import 'package:flutter/material.dart';
import '../main.dart'; // Import to access navigatorKey

void _handleNotificationTap(NotificationResponse response) async {
  final taskId = response.payload;
  if (taskId == null) return;

  Logger.info('👆 User tapped notification for task: $taskId');

  try {
    // Get task data to retrieve conversation ID
    final taskData = await getTaskStatus(taskId);
    if (taskData == null) {
      Logger.warning('⚠️ Task data not found for: $taskId');
      return;
    }

    final conversationId = taskData['conversationId'] as String?;
    if (conversationId == null) {
      Logger.warning('⚠️ Conversation ID not found in task: $taskId');
      return;
    }

    // Navigate to AI Tutor chat with the conversation
    navigatorKey.currentState?.pushNamed(
      '/ai-tutor-chat',
      arguments: {'conversationId': conversationId},
    );
    
    Logger.info('📍 Navigated to conversation: $conversationId');
  } catch (e, stackTrace) {
    Logger.error('❌ Error handling notification tap: $e', e.toString(), stackTrace);
  }
}
```

#### 3. `unified_ai_chat_screen.dart` - Accept Conversation ID
```dart
class UnifiedAIChatScreen extends StatefulWidget {
  final String? conversationId; // ← Add this parameter
  
  const UnifiedAIChatScreen({
    super.key,
    this.conversationId, // ← Add this parameter
  });

  @override
  State<UnifiedAIChatScreen> createState() => _UnifiedAIChatScreenState();
}

class _UnifiedAIChatScreenState extends State<UnifiedAIChatScreen> {
  @override
  void initState() {
    super.initState();
    
    // ... existing initialization
    
    // Load conversation if provided
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.conversationId != null) {
        _loadConversation(widget.conversationId!);
      } else {
        _createNewConversation();
      }
    });
  }

  Future<void> _loadConversation(String conversationId) async {
    setState(() => _currentConversationId = conversationId);
    
    // Load messages for this conversation
    final provider = context.read<AITutorProvider>();
    await provider.loadConversation(conversationId);
    
    // Load conversation title
    final conversation = await _conversationService.getConversation(conversationId);
    if (conversation != null && mounted) {
      setState(() => _conversationTitle = conversation.title);
    }
    
    Logger.info('📖 Loaded conversation from notification: $conversationId');
  }
}
```

---

## 🧪 Testing the Implementation

### Test 1: Basic Navigation
1. Generate an image
2. Close the app
3. Wait for notification
4. Tap notification
5. **Expected**: App opens to AI Tutor chat with the conversation containing the generated image

### Test 2: App Already Open
1. Have app open on a different screen
2. Generate an image
3. Wait for notification
4. Tap notification
5. **Expected**: Navigates to AI Tutor chat with the correct conversation

### Test 3: Multiple Notifications
1. Generate multiple images in different conversations
2. Close app
3. Wait for multiple notifications
4. Tap each notification
5. **Expected**: Each opens the correct conversation

---

## 🐛 Troubleshooting

### Issue: Navigation doesn't work
- Check: `navigatorKey` is passed to `MaterialApp`
- Check: Routes are properly defined
- Check: Import statement for `main.dart` is correct

### Issue: Opens wrong conversation
- Check: `conversationId` is properly stored in Firestore task
- Check: `conversationId` is correctly passed as route argument
- Check: `_loadConversation()` uses the correct ID

### Issue: App crashes on notification tap
- Check: `UnifiedAIChatScreen` accepts optional `conversationId` parameter
- Check: Error handling in `_handleNotificationTap()`
- Check: Firebase Auth user is still logged in

---

## ✅ Summary

**Current Implementation**: ✅ Retrieves conversation ID from notification
**Missing**: Navigation to the conversation (choose Option 1, 2, or 3 above)
**Recommended**: Option 1 (Global Navigation Key) - simplest and most reliable

**Time to Implement**: ~10 minutes
**Complexity**: Low
**Dependencies**: None (uses existing Flutter navigation)

---

## 🎉 Result

Once implemented, tapping a notification will:
1. ✅ Open the app (if closed)
2. ✅ Navigate to AI Tutor chat screen
3. ✅ Load the specific conversation
4. ✅ Show the generated image
5. ✅ Perfect user experience!

**Next Steps**: Choose your preferred option and implement it! 🚀
