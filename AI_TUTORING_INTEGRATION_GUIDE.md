# 🚀 Quick Integration Guide - AI Tutoring Enhancements

## 📋 Step-by-Step Integration

### STEP 1: Initialize Services in Main App

**File**: `lib/main.dart`

```dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'services/advanced_ai_service.dart';
import 'services/tutoring_helpers_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  
  // Initialize services
  final aiService = AdvancedAIService();
  final helpersService = TutoringHelpersService();
  
  // Load tutoring history from Firestore
  await aiService.loadTutoringHistory();
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: aiService),
        Provider.value(value: helpersService),
      ],
      child: const MyApp(),
    ),
  );
}
```

---

### STEP 2: Update AI Tutoring Screen - Add Loading Skeleton

**File**: `lib/screens/ai/ai_tutoring_screen.dart`

**Import the skeleton:**
```dart
import '../../widgets/tutoring_loading_skeleton.dart';
import '../../services/tutoring_helpers_service.dart';
```

**Replace loading indicator with skeleton:**
```dart
// FIND THIS (around line 120):
if (service.isLoading) {
  return const Center(child: CircularProgressIndicator());
}

// REPLACE WITH:
if (service.isLoading) {
  return const TutoringLoadingSkeleton();
}
```

---

### STEP 3: Load Rate Limit Data on Screen Init

**Add to `_AITutoringScreenState`:**

```dart
@override
void initState() {
  super.initState();
  _loadRateLimitData();
}

Future<void> _loadRateLimitData() async {
  final service = context.read<AdvancedAIService>();
  final data = await service.loadRateLimitData();
  
  setState(() {
    _questionsInLastHour = data['questionCount'];
    _hourStartTime = data['hourStart'];
    _lastQuestionTime = data['lastQuestionTime'];
  });
}
```

---

### STEP 4: Save Rate Limit Data After Each Question

**In `_askQuestion()` method (after incrementing counters):**

```dart
// After these lines:
_lastQuestionTime = now;
_questionsInLastHour++;

// ADD THIS:
final service = context.read<AdvancedAIService>();
await service.saveRateLimitData(
  questionCount: _questionsInLastHour,
  hourStart: _hourStartTime,
  lastQuestionTime: _lastQuestionTime,
);
```

---

### STEP 5: Add Image Generation Button

**Add a new action button in the input area:**

```dart
// In your question input widget, add an image button:
IconButton(
  icon: const Icon(Icons.image),
  tooltip: 'Generate Visual Aid',
  onPressed: () => _generateImage(),
),

// Add this method:
Future<void> _generateImage() async {
  final service = context.read<AdvancedAIService>();
  
  // Check remaining generations
  final remaining = await service.getRemainingImageGenerations();
  
  if (remaining <= 0) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Daily image limit reached (3/day). Try again tomorrow!'),
        backgroundColor: Colors.orange,
      ),
    );
    return;
  }
  
  // Show confirmation dialog
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: Colors.grey[900],
      title: const Text('Generate Visual Aid?'),
      content: Text(
        'This will generate an educational image for your last question.\n\n'
        'Remaining generations today: $remaining/3',
        style: const TextStyle(color: Colors.white70),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Generate'),
        ),
      ],
    ),
  );
  
  if (confirmed != true) return;
  
  // Get the last session
  if (service.tutoringHistory.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ask a question first!')),
    );
    return;
  }
  
  final lastSession = service.tutoringHistory.last;
  
  // Show loading
  setState(() => _isGeneratingImage = true);
  
  try {
    final imageUrl = await service.generateEducationalImage(
      question: lastSession.question,
      subject: lastSession.subject,
    );
    
    if (imageUrl != null) {
      // Update session with image
      final updatedSession = lastSession.copyWith(imageUrl: imageUrl);
      final idx = service.tutoringHistory.length - 1;
      service.tutoringHistory[idx] = updatedSession;
      
      // Save to Firestore
      await service.updateTutoringSession(updatedSession);
      
      service.notifyListeners();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Image generated! ${remaining - 1}/3 remaining today'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to generate image. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Error: ${e.toString()}'),
        backgroundColor: Colors.red,
      ),
    );
  } finally {
    setState(() => _isGeneratingImage = false);
  }
}
```

**Add state variable:**
```dart
bool _isGeneratingImage = false;
```

---

### STEP 6: Add Undo to Delete Function

**Update `_deleteSession()` method:**

```dart
Future<void> _deleteSession(TutoringSession session) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: Colors.grey[900],
      title: const Text('Delete Session?'),
      content: const Text('This action cannot be undone.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel', style: TextStyle(color: Colors.white)),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          child: const Text('Delete'),
        ),
      ],
    ),
  );

  if (confirmed != true) return;

  final service = context.read<AdvancedAIService>();
  final helpersService = context.read<TutoringHelpersService>();
  
  // Store for undo
  helpersService.storeDeletedSession(session);
  
  // Delete
  await service.deleteTutoringSession(session.id);

  // Show snackbar with undo
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: const Text('Session deleted'),
      action: SnackBarAction(
        label: 'UNDO',
        textColor: Colors.blue,
        onPressed: () async {
          final restored = await helpersService.undoDelete();
          if (restored != null) {
            service.tutoringHistory.add(restored);
            service.notifyListeners();
            
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Session restored!'),
                backgroundColor: Colors.green,
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Undo timeout expired'),
                backgroundColor: Colors.orange,
              ),
            );
          }
        },
      ),
      duration: const Duration(seconds: 5), // Match undo timeout
    ),
  );
}
```

---

### STEP 7: Add Bookmark/Folder Feature

**Add bookmark button to more menu:**

```dart
PopupMenuItem(
  value: 'bookmark',
  child: Row(
    children: [
      Icon(Icons.bookmark_add, color: Colors.amber[300]),
      const SizedBox(width: 12),
      const Text('Add to Folder'),
    ],
  ),
),

// In onSelected callback:
case 'bookmark':
  _showBookmarkDialog(session);
  break;

// Add this method:
Future<void> _showBookmarkDialog(TutoringSession session) async {
  final helpersService = context.read<TutoringHelpersService>();
  final folders = await helpersService.getBookmarkFolders();
  
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: Colors.grey[900],
      title: const Text('Add to Folder'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...folders.map((folder) => ListTile(
            leading: const Icon(Icons.folder, color: Colors.amber),
            title: Text(folder),
            onTap: () async {
              Navigator.pop(context);
              
              final success = await helpersService.addToBookmark(
                session.id,
                folder,
              );
              
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Added to $folder'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
          )),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.create_new_folder, color: Colors.blue),
            title: const Text('Create New Folder'),
            onTap: () => _createNewFolder(session),
          ),
        ],
      ),
    ),
  );
}

Future<void> _createNewFolder(TutoringSession session) async {
  Navigator.pop(context); // Close folders dialog
  
  final controller = TextEditingController();
  final helpersService = context.read<TutoringHelpersService>();
  
  final folderName = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: Colors.grey[900],
      title: const Text('New Folder'),
      content: TextField(
        controller: controller,
        decoration: const InputDecoration(
          hintText: 'Enter folder name',
        ),
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, controller.text),
          child: const Text('Create'),
        ),
      ],
    ),
  );
  
  if (folderName != null && folderName.isNotEmpty) {
    await helpersService.addBookmarkFolder(folderName);
    await helpersService.addToBookmark(session.id, folderName);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added to $folderName'),
        backgroundColor: Colors.green,
      ),
    );
  }
}
```

---

### STEP 8: Add Export Feature

**Add export option to more menu:**

```dart
PopupMenuItem(
  value: 'export',
  child: Row(
    children: [
      const Icon(Icons.download, color: Colors.blue),
      const SizedBox(width: 12),
      const Text('Export'),
    ],
  ),
),

// In onSelected callback:
case 'export':
  _showExportDialog(session);
  break;

// Add this method:
Future<void> _showExportDialog(TutoringSession session) async {
  final helpersService = context.read<TutoringHelpersService>();
  
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: Colors.grey[900],
      title: const Text('Export Session'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.description, color: Colors.blue),
            title: const Text('Markdown (.md)'),
            subtitle: const Text('For Notion, Obsidian, etc.'),
            onTap: () => _exportSession(session, 'markdown'),
          ),
          ListTile(
            leading: const Icon(Icons.text_snippet, color: Colors.green),
            title: const Text('Plain Text (.txt)'),
            subtitle: const Text('Universal format'),
            onTap: () => _exportSession(session, 'text'),
          ),
          ListTile(
            leading: const Icon(Icons.code, color: Colors.orange),
            title: const Text('JSON (.json)'),
            subtitle: const Text('For backup/import'),
            onTap: () => _exportSession(session, 'json'),
          ),
        ],
      ),
    ),
  );
}

Future<void> _exportSession(TutoringSession session, String format) async {
  Navigator.pop(context); // Close dialog
  
  final helpersService = context.read<TutoringHelpersService>();
  String content;
  String extension;
  
  switch (format) {
    case 'markdown':
      content = helpersService.exportSessionToMarkdown(session);
      extension = 'md';
      break;
    case 'json':
      content = helpersService.exportSessionToJson(session);
      extension = 'json';
      break;
    default:
      content = helpersService.exportSessionToPlainText(session);
      extension = 'txt';
  }
  
  // Share the content
  final filename = helpersService.generateExportFilename(session, extension);
  
  await Share.share(
    content,
    subject: 'FLAIRE Study Notes - ${session.subject}',
  );
  
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Session exported!'),
      backgroundColor: Colors.green,
    ),
  );
}
```

---

### STEP 9: Add Offline Mode Indicator

**Add at the top of your screen (after AppBar):**

```dart
// Check connectivity
FutureBuilder<bool>(
  future: _checkConnectivity(),
  builder: (context, snapshot) {
    final isOffline = snapshot.data == false;
    final service = context.watch<AdvancedAIService>();
    
    if (isOffline && service.hasOfflineContent) {
      return Container(
        color: Colors.orange[900],
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.cloud_off, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                service.offlineMessage,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
    }
    
    return const SizedBox.shrink();
  },
)

// Add connectivity check method:
Future<bool> _checkConnectivity() async {
  try {
    final result = await InternetAddress.lookup('google.com');
    return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
  } catch (e) {
    return false;
  }
}
```

---

## 🎯 Testing Checklist

After integration, test these scenarios:

### ✅ Firestore Persistence:
- [ ] Ask a question → Close app → Reopen → Verify session still there
- [ ] Rate a session → Close app → Reopen → Verify rating persisted
- [ ] Pin a session → Close app → Reopen → Verify still pinned

### ✅ Image Generation:
- [ ] Generate 3 images → Verify all work
- [ ] Try 4th image → Verify blocked with message
- [ ] Wait until next day → Verify counter resets

### ✅ Rate Limit Persistence:
- [ ] Ask 15 questions → Close app → Reopen → Ask another → Verify count continues
- [ ] Hit 30 limit → Close app → Reopen → Verify still blocked
- [ ] Wait 1 hour → Verify reset

### ✅ Offline Mode:
- [ ] Disable internet → Verify offline banner appears
- [ ] Verify can browse cached sessions
- [ ] Verify can't ask new questions
- [ ] Enable internet → Verify banner disappears

### ✅ Loading Skeleton:
- [ ] Ask question → Verify skeleton appears
- [ ] Verify skeleton animates (shimmer effect)
- [ ] Verify skeleton disappears when response loads

### ✅ Undo Delete:
- [ ] Delete session → Click UNDO → Verify restored
- [ ] Delete session → Wait 6 seconds → Click UNDO → Verify timeout message

### ✅ Bookmarks/Folders:
- [ ] Add session to folder → Verify saved
- [ ] Create new folder → Verify appears in list
- [ ] View folder contents → Verify sessions listed

### ✅ Export:
- [ ] Export as Markdown → Verify formatting
- [ ] Export as Text → Verify formatting
- [ ] Export as JSON → Verify valid JSON
- [ ] Share exported content → Verify works

---

## 📦 Dependencies Required

Make sure these are in your `pubspec.yaml`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # Firebase
  firebase_core: latest
  firebase_auth: latest
  cloud_firestore: latest
  
  # HTTP & API
  http: ^1.0.0
  
  # Local Storage
  shared_preferences: ^2.2.0
  
  # Sharing
  share_plus: ^7.2.1
  
  # State Management
  provider: latest
```

---

## 🔥 Firebase Security Rules

**File**: `firestore.rules`

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Tutoring Sessions
    match /tutoring_sessions/{sessionId} {
      allow read: if request.auth != null 
                  && request.auth.uid == resource.data.userId;
      allow create: if request.auth != null 
                   && request.auth.uid == request.resource.data.userId;
      allow update, delete: if request.auth != null 
                            && request.auth.uid == resource.data.userId;
    }
  }
}
```

Deploy with:
```bash
firebase deploy --only firestore:rules
```

---

## ✅ All Done!

You now have a fully-featured AI tutoring system with:
- ✅ Persistent sessions
- ✅ AI-generated images (3/day)
- ✅ Persistent rate limiting
- ✅ Offline support
- ✅ Beautiful loading states
- ✅ Undo functionality
- ✅ Organization with folders
- ✅ Export capabilities

**Ready for production!** 🚀
