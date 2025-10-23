# ⚡ QUICK START GUIDE - Integration in 5 Minutes

## 🚀 Step-by-Step Setup

### **1. Add Dependencies (30 seconds)**

```bash
cd /home/kali/Desktop/FLAIRE
flutter pub add flutter_local_notifications firebase_messaging audioplayers shared_preferences
```

### **2. Initialize Services in main.dart (2 minutes)**

```dart
// lib/main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

// Import new services
import 'services/notifications/notification_service.dart';
import 'services/sounds/sound_manager.dart';
import 'providers/groups/advanced_group_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp();
  
  // Initialize notification service
  await NotificationService.initialize();
  
  // Initialize sound manager
  await SoundManager.instance.initialize();
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => AdvancedGroupProvider()), // ✅ NEW
        // ... your existing providers
      ],
      child: MaterialApp(
        title: 'FLAIRE',
        theme: ThemeData.dark(),
        home: const HomeScreen(),
      ),
    );
  }
}
```

### **3. Create a Simple Group Screen (2 minutes)**

```dart
// lib/screens/groups/groups_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/groups/advanced_group_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/sounds/sound_manager.dart';

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  @override
  void initState() {
    super.initState();
    _loadGroups();
  }

  Future<void> _loadGroups() async {
    final authProvider = context.read<AuthProvider>();
    final groupProvider = context.read<AdvancedGroupProvider>();
    
    if (authProvider.user != null) {
      await groupProvider.loadUserGroups(authProvider.user!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final groupProvider = Provider.of<AdvancedGroupProvider>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Study Groups'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showCreateGroupDialog,
          ),
        ],
      ),
      body: groupProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : groupProvider.userGroups.isEmpty
              ? const Center(child: Text('No groups yet. Create one!'))
              : ListView.builder(
                  itemCount: groupProvider.userGroups.length,
                  itemBuilder: (context, index) {
                    final group = groupProvider.userGroups[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundImage: group.avatar != null
                            ? NetworkImage(group.avatar!)
                            : null,
                        child: group.avatar == null
                            ? Text(group.name[0].toUpperCase())
                            : null,
                      ),
                      title: Text(group.name),
                      subtitle: Text(
                        '${group.memberCount} members • ${group.totalMessages} messages',
                      ),
                      trailing: group.isAdmin(
                        context.read<AuthProvider>().user!.id,
                      )
                          ? const Icon(Icons.admin_panel_settings)
                          : null,
                      onTap: () {
                        // Play sound
                        SoundManager.instance.playSound(
                          SoundEvent.buttonPress,
                        );
                        
                        // Navigate to group chat
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => GroupChatScreen(group: group),
                          ),
                        );
                      },
                    );
                  },
                ),
    );
  }

  void _showCreateGroupDialog() {
    final nameController = TextEditingController();
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Study Group'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Group Name',
                hintText: 'e.g., Physics Study Group',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descController,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'What is this group about?',
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isEmpty) return;

              final authProvider = context.read<AuthProvider>();
              final groupProvider = context.read<AdvancedGroupProvider>();

              final groupId = await groupProvider.createGroup(
                name: nameController.text,
                description: descController.text,
                creatorId: authProvider.user!.id,
              );

              if (groupId != null) {
                // Play success sound
                await SoundManager.instance.playSoundWithHaptic(
                  SoundEvent.success,
                  pattern: HapticPattern.success,
                );

                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Group created successfully!'),
                  ),
                );
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}
```

### **4. Test Notifications (30 seconds)**

```dart
// Anywhere in your app:
import 'services/notifications/notification_service.dart';

// Send a test notification
await NotificationService.sendNotification(
  userId: 'current_user_id',
  title: 'Test Notification',
  body: 'Advanced notification system is working! 🎉',
  type: NotificationType.systemUpdate,
  priority: NotificationPriority.high,
);
```

### **5. Test Sounds (30 seconds)**

```dart
// Import sound manager
import 'services/sounds/sound_manager.dart';

// Play a sound
await SoundManager.instance.playSound(SoundEvent.messageSent);

// Play with haptic
await SoundManager.instance.playSoundWithHaptic(
  SoundEvent.achievementUnlocked,
  pattern: HapticPattern.success,
);

// Play ambient study sound
await SoundManager.instance.playAmbient(SoundEvent.ambientRain);

// Stop ambient
await SoundManager.instance.stopAmbient();
```

---

## 🎯 Common Use Cases

### **Use Case 1: Send a Group Message**

```dart
final groupProvider = context.read<AdvancedGroupProvider>();
final authProvider = context.read<AuthProvider>();

await groupProvider.sendMessage(
  groupId: 'group_123',
  channelId: 'channel_abc',
  senderId: authProvider.user!.id,
  senderName: authProvider.user!.displayName,
  content: 'Hello everyone! 👋',
  mentions: ['@user1', '@user2'], // Optional
  priority: MessagePriority.normal,
);
```

### **Use Case 2: React to a Message**

```dart
await groupProvider.reactToMessage(
  groupId: 'group_123',
  messageId: 'msg_456',
  userId: authProvider.user!.id,
  emoji: '👍',
);
```

### **Use Case 3: Admin - Promote User**

```dart
// Check if current user is admin first
if (group.isAdmin(currentUserId)) {
  await groupProvider.promoteToAdmin(
    groupId,
    targetUserId,
    currentUserId,
  );
}
```

### **Use Case 4: Admin - Mute User**

```dart
await groupProvider.muteUser(
  groupId: groupId,
  userId: targetUserId,
  currentUserId: currentUserId,
  duration: const Duration(hours: 1),
);
```

### **Use Case 5: Create a Custom Channel**

```dart
await groupProvider.createChannel(
  groupId: groupId,
  name: 'homework-help',
  description: 'Ask homework questions here',
  type: ChannelType.questions,
  createdBy: currentUserId,
  isPrivate: false,
);
```

### **Use Case 6: Enable Slow Mode**

```dart
await groupProvider.enableSlowMode(
  groupId: groupId,
  channelId: channelId,
  currentUserId: currentUserId,
  cooldown: const Duration(seconds: 30),
);
```

---

## 🎨 UI Widget Examples

### **Message Bubble Widget**

```dart
// lib/widgets/groups/message_bubble.dart
import 'package:flutter/material.dart';
import 'dart:ui';
import '../../models/groups/group_message.dart';

class MessageBubble extends StatelessWidget {
  final GroupMessage message;
  final bool isMe;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isMe)
            CircleAvatar(
              radius: 16,
              child: Text(message.senderName[0].toUpperCase()),
            ),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.7,
              ),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: isMe
                    ? const LinearGradient(
                        colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                      )
                    : null,
                color: !isMe ? Colors.white.withOpacity(0.05) : null,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withOpacity(0.1),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isMe) ...[
                        Text(
                          message.senderName,
                          style: const TextStyle(
                            color: Color(0xFF6366F1),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                      Text(
                        message.content,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatTime(message.timestamp),
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.6),
                              fontSize: 10,
                            ),
                          ),
                          if (message.isEdited) ...[
                            const SizedBox(width: 4),
                            Text(
                              '(edited)',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.6),
                                fontSize: 10,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}
```

---

## 🔥 Advanced Features to Try

### **1. Real-time Message Streaming**

```dart
// In your chat screen
@override
void initState() {
  super.initState();
  final groupProvider = context.read<AdvancedGroupProvider>();
  groupProvider.listenToMessages(widget.groupId, widget.channelId);
}

// In build method
StreamBuilder<List<GroupMessage>>(
  stream: context.watch<AdvancedGroupProvider>().messagesStream,
  builder: (context, snapshot) {
    if (!snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }

    final messages = snapshot.data!;
    return ListView.builder(
      reverse: true,
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[index];
        return MessageBubble(
          message: message,
          isMe: message.senderId == currentUserId,
        );
      },
    );
  },
);
```

### **2. Change Sound Theme**

```dart
// Show theme picker
showDialog(
  context: context,
  builder: (context) => AlertDialog(
    title: const Text('Choose Sound Theme'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: SoundTheme.values.map((theme) {
        return ListTile(
          title: Text(theme.name.toUpperCase()),
          onTap: () async {
            await SoundManager.instance.setTheme(theme);
            Navigator.pop(context);
          },
        );
      }).toList(),
    ),
  ),
);
```

### **3. Configure Notification Preferences**

```dart
// Update notification preferences
final prefs = NotificationPreferences(
  soundEnabled: true,
  vibrationEnabled: true,
  quietHoursStart: const TimeOfDay(hour: 22, minute: 0),
  quietHoursEnd: const TimeOfDay(hour: 8, minute: 0),
  batchSimilarNotifications: true,
  enabledTypes: {
    NotificationType.groupMessage: true,
    NotificationType.directMessage: true,
    NotificationType.groupMention: true,
    // Disable some types
    NotificationType.leaderboardUpdate: false,
  },
);

await NotificationService.updatePreferences(prefs);
```

---

## ✅ Checklist

- [ ] Run `flutter pub add` commands
- [ ] Update `main.dart` with service initialization
- [ ] Create `GroupsScreen` widget
- [ ] Test creating a group
- [ ] Test sending a message
- [ ] Test notifications
- [ ] Test sounds and haptics
- [ ] Test admin controls (if admin)
- [ ] Configure sound theme
- [ ] Configure notification preferences

---

## 🎉 You're Done!

Your app now has:
- ✅ WhatsApp++ level study groups
- ✅ Fully wired notification system
- ✅ Complete sound system with haptics
- ✅ Glassmorphic UI maintained

**Next:** Build UI widgets or implement Phase 2 features (flashcards, analytics, gamification)!

---

## 📚 Documentation

- **Full API:** See `IMPLEMENTATION_COMPLETE.md`
- **Architecture:** See `ADVANCED_FEATURES_SPEC.md` & `ADVANCED_FEATURES_SPEC_PART2.md`
- **Roadmap:** See `IMPLEMENTATION_ROADMAP.md`

**Happy Coding! 🚀**
