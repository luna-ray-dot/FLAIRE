# Phase 4.4: Read Receipts Implementation Plan

**Status**: Planning  
**Estimated Lines**: ~800 lines  
**Priority**: High  
**Dependencies**: Phase 4.1, 4.2, 4.3 ✅

---

## 📋 Overview

Implement comprehensive read receipt system showing message delivery and read status with ✓✓ indicators, last seen timestamps, and delivery tracking.

---

## 🎯 Features to Implement

### 1. **Message Status Indicators**
- ✓ Sent (one checkmark)
- ✓✓ Delivered (two checkmarks, gray)
- ✓✓ Read (two checkmarks, blue)
- 🕐 Pending (clock icon)
- ❌ Failed (red X)

### 2. **Read Receipts Tracking**
- Track who read each message
- Track when they read it
- Display read count: "Seen by 5"
- Detailed read receipts dialog

### 3. **Last Seen**
- Show "Last seen: 5m ago"
- Show "Online" status
- Show "Typing..." indicator (already implemented)

### 4. **Delivery Status**
- Track message delivery to each user
- Network status awareness
- Retry failed messages

---

## 📦 Files to Create

### 1. **`lib/models/message_status.dart`** (~150 lines)
```dart
enum MessageStatus {
  pending,    // Not yet sent
  sent,       // Sent to server
  delivered,  // Delivered to recipient
  read,       // Read by recipient
  failed,     // Failed to send
}

class MessageReceipt {
  final String messageId;
  final String userId;
  final String userName;
  final ReceiptType type;      // delivered or read
  final DateTime timestamp;
}

enum ReceiptType {
  delivered,
  read,
}

class MessageStatusInfo {
  final String messageId;
  final MessageStatus status;
  final DateTime sentAt;
  final DateTime? deliveredAt;
  final DateTime? readAt;
  final List<MessageReceipt> receipts;
  
  // Computed properties
  int get deliveredCount => receipts.where((r) => r.type == ReceiptType.delivered).length;
  int get readCount => receipts.where((r) => r.type == ReceiptType.read).length;
  bool get isFullyRead => readCount == totalRecipients;
}
```

### 2. **`lib/services/message_status_service.dart`** (~250 lines)
```dart
class MessageStatusService {
  // Update message status
  Future<bool> updateMessageStatus({
    required String groupId,
    required String messageId,
    required MessageStatus status,
  });
  
  // Mark message as delivered
  Future<bool> markAsDelivered({
    required String groupId,
    required String messageId,
    required String userId,
    required String userName,
  });
  
  // Mark message as read
  Future<bool> markAsRead({
    required String groupId,
    required String messageId,
    required String userId,
    required String userName,
  });
  
  // Mark all messages as read
  Future<bool> markAllAsRead({
    required String groupId,
    required String userId,
    required String userName,
  });
  
  // Get message status info
  Future<MessageStatusInfo?> getMessageStatusInfo({
    required String groupId,
    required String messageId,
  });
  
  // Stream message status
  Stream<MessageStatusInfo> streamMessageStatus({
    required String groupId,
    required String messageId,
  });
  
  // Get unread message count
  Future<int> getUnreadCount({
    required String groupId,
    required String userId,
  });
  
  // Update last seen
  Future<bool> updateLastSeen({
    required String groupId,
    required String userId,
  });
  
  // Stream user presence
  Stream<Map<String, DateTime>> streamUserPresence({
    required String groupId,
  });
}
```

### 3. **`lib/widgets/groups/message_status_indicator.dart`** (~150 lines)
```dart
class MessageStatusIndicator extends StatelessWidget {
  final MessageStatus status;
  final int? readCount;
  final int? totalRecipients;
  final bool isGroupMessage;
  final VoidCallback? onTap;
  
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildStatusIcon(),
          if (isGroupMessage && readCount != null) ...[
            const SizedBox(width: 4),
            Text('$readCount'),
          ],
        ],
      ),
    );
  }
  
  Widget _buildStatusIcon() {
    switch (status) {
      case MessageStatus.pending:
        return Icon(Icons.schedule, size: 14, color: Colors.grey);
      case MessageStatus.sent:
        return Icon(Icons.check, size: 14, color: Colors.grey);
      case MessageStatus.delivered:
        return Icon(Icons.done_all, size: 14, color: Colors.grey);
      case MessageStatus.read:
        return Icon(Icons.done_all, size: 14, color: Colors.blue);
      case MessageStatus.failed:
        return Icon(Icons.error, size: 14, color: Colors.red);
    }
  }
}
```

### 4. **`lib/widgets/groups/read_receipts_dialog.dart`** (~200 lines)
```dart
class ReadReceiptsDialog extends StatelessWidget {
  final String groupId;
  final String messageId;
  
  // Shows detailed read receipts
  // - List of users who read the message
  // - Timestamp for each user
  // - Avatar + name + time
  // - Tabs: Read / Delivered / All
}
```

### 5. **`lib/widgets/groups/last_seen_widget.dart`** (~50 lines)
```dart
class LastSeenWidget extends StatelessWidget {
  final DateTime? lastSeen;
  final bool isOnline;
  final bool isTyping;
  
  @override
  Widget build(BuildContext context) {
    if (isTyping) {
      return Text('Typing...', style: TextStyle(color: Colors.green));
    }
    
    if (isOnline) {
      return Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text('Online', style: TextStyle(color: Colors.green)),
        ],
      );
    }
    
    if (lastSeen != null) {
      final timeAgo = _formatTimeAgo(lastSeen!);
      return Text('Last seen: $timeAgo', style: TextStyle(color: Colors.grey));
    }
    
    return const SizedBox.shrink();
  }
}
```

---

## 📝 Files to Modify

### 1. **`lib/models/group_message.dart`**
```dart
class GroupMessage {
  // ... existing fields
  
  // NEW: Status tracking
  final MessageStatus status;
  final DateTime sentAt;
  final DateTime? deliveredAt;
  final DateTime? readAt;
  final int deliveredCount;
  final int readCount;
  
  // Constructor and methods...
}
```

### 2. **`lib/screens/groups/group_chat_screen.dart`**
```dart
// Add read receipt tracking
@override
void initState() {
  super.initState();
  
  // Mark messages as read when screen is visible
  _markVisibleMessagesAsRead();
}

void _markVisibleMessagesAsRead() {
  final user = context.read<AuthProvider>().user;
  if (user == null) return;
  
  // Mark all visible messages as read
  final visibleMessages = _getVisibleMessages();
  for (final message in visibleMessages) {
    if (message.senderId != user.id) {
      MessageStatusService().markAsRead(
        groupId: widget.group.id,
        messageId: message.id,
        userId: user.id,
        userName: user.displayName,
      );
    }
  }
}

// Add status indicator to message bubble
Widget _buildMessageBubble(GroupMessage message) {
  // ... existing code
  
  // Add status indicator for own messages
  if (isUser) {
    Row(
      children: [
        Text(formatTime(message.timestamp)),
        const SizedBox(width: 4),
        MessageStatusIndicator(
          status: message.status,
          readCount: message.readCount,
          totalRecipients: widget.group.memberCount - 1,
          isGroupMessage: true,
          onTap: () => _showReadReceipts(message),
        ),
      ],
    )
  }
}

void _showReadReceipts(GroupMessage message) {
  showDialog(
    context: context,
    builder: (_) => ReadReceiptsDialog(
      groupId: widget.group.id,
      messageId: message.id,
    ),
  );
}
```

### 3. **`lib/services/group_chat_service.dart`**
```dart
// Update sendMessage to set initial status
Future<bool> sendMessage({
  required String groupId,
  required String senderId,
  required String senderName,
  required String content,
  MessageType type = MessageType.text,
}) async {
  final message = GroupMessage(
    // ... existing fields
    status: MessageStatus.sent,
    sentAt: DateTime.now(),
    deliveredCount: 0,
    readCount: 0,
  );
  
  // Send to Firestore
  await _firestore
      .collection('groups')
      .doc(groupId)
      .collection('messages')
      .doc(message.id)
      .set(message.toFirestore());
  
  // Mark as delivered for sender
  await MessageStatusService().markAsDelivered(
    groupId: groupId,
    messageId: message.id,
    userId: senderId,
    userName: senderName,
  );
  
  return true;
}
```

---

## 🔄 Implementation Flow

### 1. **Message Sent**
```
User types message and taps send
  ↓
Create message with status: MessageStatus.sent
  ↓
Save to Firestore
  ↓
Show ✓ (single check) next to message
  ↓
Real-time listener on other users' devices triggers
```

### 2. **Message Delivered**
```
Other users' apps receive message via stream
  ↓
Call MessageStatusService.markAsDelivered()
  ↓
Update Firestore: deliveredCount++
  ↓
Sender's app receives update via stream
  ↓
Update status to MessageStatus.delivered
  ↓
Show ✓✓ (double check, gray) next to message
```

### 3. **Message Read**
```
User opens chat screen
  ↓
Call _markVisibleMessagesAsRead()
  ↓
For each unread message:
  - Call MessageStatusService.markAsRead()
  - Update Firestore: readCount++
  ↓
Sender's app receives update via stream
  ↓
Update status to MessageStatus.read
  ↓
Show ✓✓ (double check, blue) next to message
```

### 4. **View Read Receipts**
```
User taps on ✓✓ indicator
  ↓
Open ReadReceiptsDialog
  ↓
Fetch receipt details from Firestore
  ↓
Show list of users with timestamps:
  - Read (5): John, Mary, David, Sarah, Mike
  - Delivered (2): Alice, Bob
  ↓
Display with avatars and relative times
```

---

## 📊 Firestore Structure

### Messages Collection
```
groups/{groupId}/messages/{messageId}
  - id: string
  - content: string
  - senderId: string
  - senderName: string
  - timestamp: Timestamp
  - type: string
  - status: string (NEW)
  - sentAt: Timestamp (NEW)
  - deliveredAt: Timestamp? (NEW)
  - readAt: Timestamp? (NEW)
  - deliveredCount: number (NEW)
  - readCount: number (NEW)
```

### Message Receipts Subcollection
```
groups/{groupId}/messages/{messageId}/receipts/{userId}
  - messageId: string
  - userId: string
  - userName: string
  - type: string (delivered | read)
  - timestamp: Timestamp
```

### User Presence Collection
```
groups/{groupId}/presence/{userId}
  - userId: string
  - lastSeen: Timestamp
  - isOnline: boolean
  - isTyping: boolean
```

---

## 🎯 Success Criteria

- ✅ Show ✓ for sent messages
- ✅ Show ✓✓ (gray) for delivered messages
- ✅ Show ✓✓ (blue) for read messages
- ✅ Show "Seen by X" count in group chats
- ✅ Tap indicator to see detailed receipts
- ✅ Auto-mark messages as read when screen is visible
- ✅ Show last seen timestamps in chat header
- ✅ Show online/typing status
- ✅ Track delivery and read for each group member
- ✅ Real-time updates for status changes

---

## 📈 Estimated Effort

| Component | Lines | Time |
|-----------|-------|------|
| Models | 150 | 20 min |
| Service | 250 | 40 min |
| Status Indicator Widget | 150 | 20 min |
| Read Receipts Dialog | 200 | 30 min |
| Last Seen Widget | 50 | 10 min |
| Integration | - | 30 min |
| Testing | - | 20 min |
| **Total** | **~800** | **~2.5 hrs** |

---

## 🚀 Let's Begin!

Starting with:
1. Create message status models
2. Implement status service
3. Create UI widgets
4. Integrate with chat screen
5. Test real-time updates

**Ready to proceed?**
