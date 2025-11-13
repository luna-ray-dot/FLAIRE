# Week 1 Day 5: Chat History Sidebar Implementation Plan

**Date:** November 12, 2025  
**Status:** 🚀 STARTING  
**Objective:** Add collapsible chat history sidebar to unified AI chat screen

---

## 🎯 Goals

### Primary Objectives
1. Create `ConversationService` for Firestore operations
2. Build `ChatHistorySidebar` widget (280px width)
3. Implement conversation list with timestamps
4. Add search functionality
5. Enable conversation management (pin, archive, delete)

### Success Criteria
- ✅ Sidebar toggles open/close smoothly
- ✅ Conversations load from Firestore
- ✅ Search filters conversations in real-time
- ✅ Selecting conversation loads messages
- ✅ New conversation button works
- ✅ Delete conversation works
- ✅ Clean compilation (0 errors)

---

## 📐 Architecture Plan

### New Files to Create

#### 1. `lib/services/conversation_service.dart`
```dart
class ConversationService {
  // CRUD operations for conversations
  Future<List<Conversation>> getUserConversations(String userId);
  Future<Conversation> createConversation(String userId, String title);
  Future<void> updateConversation(String id, Map<String, dynamic> data);
  Future<void> deleteConversation(String id);
  Future<void> archiveConversation(String id);
  Future<void> pinConversation(String id);
  
  // Search
  List<Conversation> searchConversations(List<Conversation> conversations, String query);
}
```

#### 2. `lib/models/conversation.dart`
```dart
class Conversation {
  final String id;
  final String title;
  final String userId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isPinned;
  final bool isArchived;
  final int messageCount;
  final String? lastMessage;
  
  // Factory, toMap, fromMap
}
```

#### 3. `lib/widgets/chat_history_sidebar.dart`
```dart
class ChatHistorySidebar extends StatefulWidget {
  final bool isOpen;
  final Function(String conversationId) onConversationSelected;
  final VoidCallback onNewConversation;
  final String currentConversationId;
  
  // Build sidebar UI with search, list, actions
}
```

### Modifications to Existing Files

#### `unified_ai_chat_screen.dart`
- Add `bool _sidebarOpen = false` state
- Add sidebar toggle button in AppBar
- Wrap body in Row with sidebar + content
- Add animation for sidebar slide-in/out

---

## 🏗️ Implementation Phases

### Phase 1: Create Data Models (15 minutes)
**Tasks:**
1. Create `lib/models/conversation.dart`
2. Define Conversation class with all fields
3. Add fromMap/toMap methods
4. Add copyWith method
5. Test compilation

**Code Structure:**
```dart
class Conversation {
  final String id;
  final String title;
  final String userId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isPinned;
  final bool isArchived;
  final int messageCount;
  final String? lastMessage;
  
  Conversation({
    required this.id,
    required this.title,
    required this.userId,
    required this.createdAt,
    required this.updatedAt,
    this.isPinned = false,
    this.isArchived = false,
    this.messageCount = 0,
    this.lastMessage,
  });
  
  factory Conversation.fromMap(Map<String, dynamic> map) { ... }
  Map<String, dynamic> toMap() { ... }
  Conversation copyWith({ ... }) { ... }
}
```

---

### Phase 2: Create ConversationService (30 minutes)
**Tasks:**
1. Create `lib/services/conversation_service.dart`
2. Initialize Firestore reference
3. Implement CRUD methods
4. Add search functionality
5. Add error handling
6. Test with dummy data

**Methods:**
```dart
// Create
Future<Conversation> createConversation(String userId, String title)

// Read
Future<List<Conversation>> getUserConversations(String userId)
Stream<List<Conversation>> watchUserConversations(String userId)

// Update
Future<void> updateConversationTitle(String id, String title)
Future<void> updateLastMessage(String id, String lastMessage)
Future<void> incrementMessageCount(String id)

// Delete
Future<void> deleteConversation(String id)

// Actions
Future<void> pinConversation(String id, bool isPinned)
Future<void> archiveConversation(String id, bool isArchived)

// Search
List<Conversation> searchConversations(List<Conversation> all, String query)
```

---

### Phase 3: Build ChatHistorySidebar Widget (45 minutes)
**Tasks:**
1. Create `lib/widgets/chat_history_sidebar.dart`
2. Build collapsible sidebar structure
3. Add search bar at top
4. Create conversation list with tiles
5. Add new conversation button
6. Add actions (pin, archive, delete)
7. Style with theme

**UI Structure:**
```
ChatHistorySidebar (280px width)
├── Header
│   ├── "Chat History" title
│   └── Close button
├── Search Bar
│   └── TextField with search icon
├── New Conversation Button
│   └── "+ New Chat" button
├── Conversation List
│   └── ListView.builder
│       └── ConversationTile
│           ├── Title
│           ├── Last message preview
│           ├── Timestamp
│           ├── Pin icon (if pinned)
│           └── Action menu (archive, delete)
└── Footer (optional)
    └── Archive/Settings links
```

**ConversationTile Widget:**
```dart
class ConversationTile extends StatelessWidget {
  final Conversation conversation;
  final bool isSelected;
  final VoidCallback onTap;
  final Function(String action) onAction;
  
  @override
  Widget build(BuildContext context) {
    return ListTile(
      selected: isSelected,
      leading: Icon(conversation.isPinned ? Icons.push_pin : Icons.chat),
      title: Text(conversation.title),
      subtitle: Text(conversation.lastMessage ?? 'No messages'),
      trailing: PopupMenuButton(...),
      onTap: onTap,
    );
  }
}
```

---

### Phase 4: Integrate Sidebar into Unified Screen (30 minutes)
**Tasks:**
1. Add sidebar state to `unified_ai_chat_screen.dart`
2. Add toggle button in AppBar
3. Wrap body in Row layout
4. Add AnimatedContainer for slide animation
5. Connect conversation selection
6. Handle new conversation
7. Handle delete conversation
8. Test all interactions

**State Variables:**
```dart
bool _sidebarOpen = false;
List<Conversation> _conversations = [];
bool _loadingConversations = false;
```

**Layout Structure:**
```dart
body: Row(
  children: [
    // Sidebar (animated width)
    AnimatedContainer(
      duration: Duration(milliseconds: 300),
      width: _sidebarOpen ? 280 : 0,
      child: _sidebarOpen 
        ? ChatHistorySidebar(...)
        : SizedBox.shrink(),
    ),
    
    // Main content
    Expanded(
      child: Container(
        child: Column(
          children: [
            _buildModeSelector(),
            Expanded(child: _buildModeContent()),
          ],
        ),
      ),
    ),
  ],
)
```

---

### Phase 5: Polish & Test (20 minutes)
**Tasks:**
1. Test sidebar open/close
2. Test conversation creation
3. Test conversation selection
4. Test search functionality
5. Test delete conversation
6. Test pin conversation
7. Fix any UI issues
8. Verify compilation

**Test Scenarios:**
- Open sidebar → See conversation list
- Search "test" → Filter conversations
- Select conversation → Load messages
- Click new → Create new conversation
- Pin conversation → Move to top
- Delete conversation → Remove from list
- Close sidebar → Smooth animation

---

## 🎨 UI Design Specifications

### Sidebar
- **Width:** 280px
- **Background:** Semi-transparent dark (alpha: 0.95)
- **Border:** Right border, white with alpha: 0.1
- **Animation:** Slide in/out, 300ms duration

### Search Bar
- **Height:** 48px
- **Padding:** 12px horizontal
- **Background:** White with alpha: 0.1
- **Border radius:** 24px
- **Icon:** Search icon, left side
- **Placeholder:** "Search conversations..."

### Conversation Tile
- **Height:** 72px
- **Padding:** 12px
- **Selected:** Primary gradient background
- **Hover:** White with alpha: 0.05
- **Border:** Bottom border, white with alpha: 0.05

### Tile Content
- **Title:** fontSize 14, fontWeight 600, white
- **Subtitle:** fontSize 12, white with alpha: 0.7
- **Timestamp:** fontSize 11, white with alpha: 0.5, top right
- **Pin icon:** 16px, yellow color
- **Action menu:** 3-dot icon, white

### New Conversation Button
- **Height:** 48px
- **Background:** Primary gradient
- **Border radius:** 24px
- **Icon:** Plus icon
- **Text:** "+ New Chat"
- **Full width:** with 16px margin

---

## 🔗 Integration Points

### ConversationService ↔ Firestore
```dart
// Collection path
'users/{userId}/conversations'

// Document structure
{
  'id': 'conv_123',
  'title': 'Math homework help',
  'userId': 'user_456',
  'createdAt': Timestamp,
  'updatedAt': Timestamp,
  'isPinned': false,
  'isArchived': false,
  'messageCount': 5,
  'lastMessage': 'Can you explain quadratic equations?',
}
```

### ChatHistorySidebar ↔ UnifiedAIChatScreen
```dart
// Props down
- isOpen: bool
- currentConversationId: String
- onConversationSelected: (String id) => void
- onNewConversation: () => void

// Events up
- onConversationSelected(conversationId)
- onNewConversation()
```

### UnifiedAIChatScreen ↔ AITutorProvider
```dart
// Load conversation messages
provider.getConversationMessages(conversationId)

// Switch conversation
_currentConversationId = newId
_conversationTitle = conversation.title
setState(() {})
```

---

## 📋 Checklist

### Phase 1: Data Models
- [ ] Create conversation.dart
- [ ] Define Conversation class
- [ ] Add fromMap method
- [ ] Add toMap method
- [ ] Add copyWith method
- [ ] Test compilation

### Phase 2: Service Layer
- [ ] Create conversation_service.dart
- [ ] Implement createConversation
- [ ] Implement getUserConversations
- [ ] Implement updateConversation
- [ ] Implement deleteConversation
- [ ] Implement pinConversation
- [ ] Implement archiveConversation
- [ ] Implement searchConversations
- [ ] Add error handling
- [ ] Test with dummy data

### Phase 3: Sidebar Widget
- [ ] Create chat_history_sidebar.dart
- [ ] Build header with title & close
- [ ] Add search bar
- [ ] Add new conversation button
- [ ] Build conversation list
- [ ] Create ConversationTile widget
- [ ] Add action menu (pin, delete)
- [ ] Style with gradients
- [ ] Test in isolation

### Phase 4: Integration
- [ ] Add sidebar state variables
- [ ] Add toggle button in AppBar
- [ ] Implement Row layout
- [ ] Add AnimatedContainer
- [ ] Connect onConversationSelected
- [ ] Connect onNewConversation
- [ ] Handle conversation loading
- [ ] Handle delete action
- [ ] Test full flow

### Phase 5: Polish
- [ ] Test all interactions
- [ ] Fix UI bugs
- [ ] Verify animations
- [ ] Check mobile responsiveness
- [ ] Verify compilation
- [ ] Create documentation

---

## ⚡ Quick Implementation Notes

### Firestore Security Rules
```javascript
match /users/{userId}/conversations/{conversationId} {
  allow read, write: if request.auth != null && request.auth.uid == userId;
}
```

### Search Algorithm
```dart
List<Conversation> searchConversations(List<Conversation> all, String query) {
  if (query.isEmpty) return all;
  
  final lowerQuery = query.toLowerCase();
  return all.where((conv) {
    return conv.title.toLowerCase().contains(lowerQuery) ||
           (conv.lastMessage?.toLowerCase().contains(lowerQuery) ?? false);
  }).toList();
}
```

### Pin Logic
```dart
// Pinned conversations always at top
conversations.sort((a, b) {
  if (a.isPinned && !b.isPinned) return -1;
  if (!a.isPinned && b.isPinned) return 1;
  return b.updatedAt.compareTo(a.updatedAt); // Most recent first
});
```

---

## 🎯 Expected Outcomes

### User Experience
- Users can see all their past conversations
- Users can search conversations by title or content
- Users can switch between conversations seamlessly
- Users can create new conversations
- Users can delete old conversations
- Users can pin important conversations

### Developer Experience
- Clean service layer for conversation management
- Reusable sidebar widget
- Proper state management
- Easy to add features (folders, tags, etc.)

### Performance
- Efficient Firestore queries
- Smooth animations (60fps)
- Fast search (client-side filtering)
- Lazy loading for large lists (future)

---

## 📊 Estimated Timeline

| Phase | Task | Time |
|-------|------|------|
| 1 | Data Models | 15 min |
| 2 | Service Layer | 30 min |
| 3 | Sidebar Widget | 45 min |
| 4 | Integration | 30 min |
| 5 | Polish & Test | 20 min |
| **Total** | | **140 min (2h 20m)** |

---

## 🚀 Ready to Start!

**Starting with Phase 1: Data Models**

Next action: Create `lib/models/conversation.dart`

---

*Generated: November 12, 2025*  
*Session: Week 1, Day 5*  
*Focus: Chat History Sidebar*
