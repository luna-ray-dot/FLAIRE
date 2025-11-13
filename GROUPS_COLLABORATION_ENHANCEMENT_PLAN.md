# Groups & Collaboration - Enhancement Implementation Plan

## 📋 Executive Summary

**Plan Date:** November 11, 2025  
**Based On:** Existing infrastructure analysis + ENTERPRISE_ENHANCEMENT_INITIATIVE.md  
**Goal:** Complete the remaining 10% of Groups & Collaboration to achieve 100% WhatsApp/Telegram-level functionality

**Current State:**
- ✅ **90% Complete** - Enterprise backend services fully implemented
- ✅ **Phase 4 Advanced Features** - Reactions, threads, mentions, read receipts, editing
- ✅ **Admin Controls** - Full WhatsApp-level admin system
- ⚠️ **Missing:** 7 UI screens, 2 services, 3 advanced features

**Target State:**
- 🎯 **100% Complete** - All 20 critical gaps closed
- 🎯 **Production-ready** - Zero placeholders, enterprise standards
- 🎯 **User-friendly** - Intuitive UI for all features

---

## 🎯 PRIORITY BREAKDOWN

### **P0 - Critical (Must Have)** - 4 Features ⏱️ 2 Days
These are essential for a complete Groups & Collaboration experience:

1. ✅ **Group Settings Screen** - Edit 20+ GroupSettings fields
2. ✅ **Notification Settings Screen** - Per-group mute/notification preferences
3. ✅ **Exit/Delete Group Confirmation** - Proper warning dialogs
4. ✅ **Report Member Dialog** - Abuse reporting system

### **P1 - High Priority (Should Have)** - 3 Features ⏱️ 1.5 Days
These add significant value and are expected by users:

5. ✅ **Scheduled Messages UI** - Schedule messages for later
6. ✅ **Member Analytics Dashboard** - Visualize group performance
7. ✅ **Poll UI Integration** - Embed polls in chat

### **P2 - Nice to Have (Could Have)** - 3 Features ⏱️ 2 Days
These are advanced features that differentiate us:

8. ⭕ **Voice/Video Call Integration** - Agora/WebRTC integration
9. ⭕ **Custom Notification Sounds** - Per-group sound customization
10. ⭕ **Message Templates** - Quick-send saved messages

---

## 📅 IMPLEMENTATION TIMELINE

### **Week 1: P0 Features (Critical)** - Days 1-2

#### **Day 1: Group Settings + Notifications**
- **Morning (3h):** Group Settings Screen
- **Afternoon (3h):** Notification Settings Screen
- **Evening (1h):** Testing

#### **Day 2: Moderation + Confirmations**
- **Morning (3h):** Report Member Dialog + Service
- **Afternoon (2h):** Exit/Delete Confirmation Dialogs
- **Evening (1h):** Integration testing

### **Week 2: P1 Features (High Priority)** - Days 3-4

#### **Day 3: Analytics + Polls**
- **Morning (3h):** Member Analytics Dashboard
- **Afternoon (3h):** Poll UI Integration

#### **Day 4: Scheduled Messages**
- **Morning (3h):** Scheduled Messages Service
- **Afternoon (3h):** Scheduled Messages UI

### **Week 3: P2 Features (Optional)** - Days 5-6

#### **Day 5: Calls Integration** (Optional)
- **Full Day (6h):** Voice/Video Call Integration

#### **Day 6: Polish + Advanced** (Optional)
- **Morning (3h):** Custom Notification Sounds
- **Afternoon (3h):** Message Templates

---

## 🛠️ DETAILED IMPLEMENTATION SPECS

---

## ✅ P0-1: GROUP SETTINGS SCREEN

### **File:** `lib/screens/groups/group_settings_screen.dart` (NEW)

### **Purpose:**
Provide a comprehensive UI for editing all 20+ GroupSettings fields with clear descriptions and admin-only access control.

### **Navigation:**
- From: `group_info_screen.dart` → "Settings" button (admin only)
- Route: `/groups/:groupId/settings`

### **UI Structure:**

```
┌─────────────────────────────────────┐
│ ← Group Settings           [Save]   │
├─────────────────────────────────────┤
│                                     │
│ 📢 PERMISSIONS                      │
│ ┌─────────────────────────────────┐ │
│ │ Who can send messages           │ │
│ │ [All Members ▼]                 │ │
│ │                                 │ │
│ │ Who can share materials         │ │
│ │ [All Members ▼]                 │ │
│ │                                 │ │
│ │ Who can invite members          │ │
│ │ [Admins Only ▼]                 │ │
│ └─────────────────────────────────┘ │
│                                     │
│ 🛡️ MODERATION                       │
│ ┌─────────────────────────────────┐ │
│ │ ☑️ Require admin approval       │ │
│ │   New members must be approved  │ │
│ │                                 │ │
│ │ ☑️ Mute new members             │ │
│ │   Mute new joins for 24 hours  │ │
│ │                                 │ │
│ │ ☑️ Allow member removal         │ │
│ │   Admins can remove members     │ │
│ └─────────────────────────────────┘ │
│                                     │
│ 🗑️ AUTO-DELETE MESSAGES             │
│ ┌─────────────────────────────────┐ │
│ │ ☐ Enable auto-delete            │ │
│ │                                 │ │
│ │ Delete messages after           │ │
│ │ [30 days ▼]                     │ │
│ └─────────────────────────────────┘ │
│                                     │
│ 💬 MESSAGE SETTINGS                 │
│ ┌─────────────────────────────────┐ │
│ │ ☑️ Allow reactions              │ │
│ │ ☑️ Allow voice messages         │ │
│ │ ☑️ Allow file sharing           │ │
│ │ ☑️ Allow @mentions              │ │
│ │                                 │ │
│ │ Max message length              │ │
│ │ [5000] characters               │ │
│ │                                 │ │
│ │ Max voice duration              │ │
│ │ [120] seconds                   │ │
│ │                                 │ │
│ │ Max file size                   │ │
│ │ [50] MB                         │ │
│ │                                 │ │
│ │ Max pinned messages             │ │
│ │ [10]                            │ │
│ └─────────────────────────────────┘ │
│                                     │
└─────────────────────────────────────┘
```

### **Key Features:**

1. **Permission Dropdowns:**
   - Options: "All Members", "Admins Only", "Approved Members"
   - Fields: whoCanMessage, whoCanShare, whoCanInvite, whoCanUploadMaterials, whoCanCreateBattles, whoCanScheduleSessions, whoCanChangeGroupInfo, whoCanPinMessages

2. **Toggle Switches:**
   - requireAdminApproval, allowMemberRemoval, allowMemberReports, autoDeleteMessages, muteNewMembers, allowReactions, allowVoiceMessages, allowFileSharing, allowMentions

3. **Number Inputs:**
   - maxMessageLength (slider: 100-10000)
   - maxVoiceDuration (slider: 30-300 seconds)
   - maxFileSize (slider: 1-100 MB)
   - maxPinnedMessages (stepper: 1-20)
   - autoDeleteAfterDays (dropdown: 7, 14, 30, 60, 90 days)

### **Implementation Steps:**

```dart
// 1. Create form state
class _GroupSettingsScreenState extends State<GroupSettingsScreen> {
  late GroupSettings _settings;
  bool _isLoading = false;
  bool _hasChanges = false;
  
  @override
  void initState() {
    super.initState();
    _settings = widget.group.settings; // Clone settings
  }
  
  // 2. Build categorized sections
  Widget _buildPermissionsSection() { ... }
  Widget _buildModerationSection() { ... }
  Widget _buildAutoDeleteSection() { ... }
  Widget _buildMessageSettingsSection() { ... }
  
  // 3. Save changes
  Future<void> _saveSettings() async {
    setState(() => _isLoading = true);
    
    try {
      await _groupService.updateGroupSettings(
        groupId: widget.group.id,
        adminId: _currentUserId,
        newSettings: _settings,
      );
      
      if (mounted) {
        Navigator.pop(context, true); // Return true to refresh parent
      }
    } catch (e) {
      ErrorHandler.show(
        context: context,
        error: e,
        onRetry: _saveSettings,
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }
}
```

### **Service Used:**
- `AdvancedGroupService.updateGroupSettings()` ✅ Already implemented (line 1010)

### **Validation:**
- Only admins can access (check `widget.group.isAdmin(currentUserId)`)
- Validate number inputs before saving
- Show confirmation dialog if auto-delete is enabled

### **Testing Checklist:**
- [ ] Admin can access screen
- [ ] Non-admin gets access denied
- [ ] All 20+ settings are editable
- [ ] Save button persists changes to Firestore
- [ ] Changes reflect immediately in group
- [ ] Validation prevents invalid inputs

---

## ✅ P0-2: NOTIFICATION SETTINGS SCREEN

### **File:** `lib/screens/groups/group_notification_settings_screen.dart` (NEW)

### **Purpose:**
Allow users to customize notification preferences per group (mute duration, sound, preview, etc.)

### **Navigation:**
- From: `group_info_screen.dart` → "Notifications" button (all members)
- Route: `/groups/:groupId/notifications`

### **UI Structure:**

```
┌─────────────────────────────────────┐
│ ← Notification Settings    [Save]   │
├─────────────────────────────────────┤
│                                     │
│ 🔔 MUTE NOTIFICATIONS               │
│ ┌─────────────────────────────────┐ │
│ │ ⚪ Unmuted                       │ │
│ │ ⚪ 1 hour                        │ │
│ │ ⚪ 8 hours                       │ │
│ │ ⚪ 1 week                        │ │
│ │ ⚪ Always                        │ │
│ │                                 │ │
│ │ Muted until: Dec 25, 10:00 AM   │ │
│ └─────────────────────────────────┘ │
│                                     │
│ 📬 MESSAGE NOTIFICATIONS            │
│ ┌─────────────────────────────────┐ │
│ │ ☑️ Show message preview         │ │
│ │   Display message content       │ │
│ │                                 │ │
│ │ ☑️ Show sender name             │ │
│ │   Display who sent the message  │ │
│ │                                 │ │
│ │ ☐ Only notify for mentions      │ │
│ │   Mute unless you're @mentioned │ │
│ │                                 │ │
│ │ ☐ Only notify for replies       │ │
│ │   Mute unless someone replies   │ │
│ └─────────────────────────────────┘ │
│                                     │
│ 🔊 SOUND & VIBRATION                │
│ ┌─────────────────────────────────┐ │
│ │ Notification sound              │ │
│ │ [Default ▼]                     │ │
│ │ [▶️ Preview]                     │ │
│ │                                 │ │
│ │ ☑️ Vibrate                      │ │
│ │ ☑️ Show on lock screen          │ │
│ └─────────────────────────────────┘ │
│                                     │
│ 🎯 PRIORITY                         │
│ ┌─────────────────────────────────┐ │
│ │ Notification priority           │ │
│ │ [Normal ▼]                      │ │
│ │ Options: Low, Normal, High      │ │
│ └─────────────────────────────────┘ │
│                                     │
└─────────────────────────────────────┘
```

### **Data Model:**

Create: `lib/models/group_notification_settings.dart` (NEW)

```dart
class GroupNotificationSettings {
  final String groupId;
  final String userId;
  final MuteDuration muteDuration;
  final DateTime? mutedUntil;
  final bool showPreview;
  final bool showSenderName;
  final bool onlyMentions;
  final bool onlyReplies;
  final String notificationSound;
  final bool vibrate;
  final bool showOnLockScreen;
  final NotificationPriority priority;
  
  GroupNotificationSettings({
    required this.groupId,
    required this.userId,
    this.muteDuration = MuteDuration.unmuted,
    this.mutedUntil,
    this.showPreview = true,
    this.showSenderName = true,
    this.onlyMentions = false,
    this.onlyReplies = false,
    this.notificationSound = 'default',
    this.vibrate = true,
    this.showOnLockScreen = true,
    this.priority = NotificationPriority.normal,
  });
  
  factory GroupNotificationSettings.fromFirestore(DocumentSnapshot doc) { ... }
  Map<String, dynamic> toFirestore() { ... }
}

enum MuteDuration {
  unmuted,
  oneHour,
  eightHours,
  oneWeek,
  always,
}

enum NotificationPriority {
  low,
  normal,
  high,
}
```

### **Firestore Structure:**

```
users/
  └── {userId}/
      └── group_notification_settings/
          └── {groupId}/
              ├── muteDuration: 'oneWeek'
              ├── mutedUntil: Timestamp
              ├── showPreview: true
              ├── showSenderName: true
              ├── onlyMentions: false
              ├── onlyReplies: false
              ├── notificationSound: 'default'
              ├── vibrate: true
              ├── showOnLockScreen: true
              └── priority: 'normal'
```

### **Service:**

Create: `lib/services/group_notification_service.dart` (NEW)

```dart
class GroupNotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Get notification settings for a group
  Future<GroupNotificationSettings> getSettings({
    required String userId,
    required String groupId,
  }) async {
    final doc = await _firestore
        .collection('users/$userId/group_notification_settings')
        .doc(groupId)
        .get();
    
    if (doc.exists) {
      return GroupNotificationSettings.fromFirestore(doc);
    }
    
    // Return default settings
    return GroupNotificationSettings(userId: userId, groupId: groupId);
  }
  
  // Update notification settings
  Future<void> updateSettings({
    required String userId,
    required String groupId,
    required GroupNotificationSettings settings,
  }) async {
    await _firestore
        .collection('users/$userId/group_notification_settings')
        .doc(groupId)
        .set(settings.toFirestore(), SetOptions(merge: true));
  }
  
  // Mute group
  Future<void> muteGroup({
    required String userId,
    required String groupId,
    required MuteDuration duration,
  }) async {
    DateTime? mutedUntil;
    
    switch (duration) {
      case MuteDuration.oneHour:
        mutedUntil = DateTime.now().add(const Duration(hours: 1));
        break;
      case MuteDuration.eightHours:
        mutedUntil = DateTime.now().add(const Duration(hours: 8));
        break;
      case MuteDuration.oneWeek:
        mutedUntil = DateTime.now().add(const Duration(days: 7));
        break;
      case MuteDuration.always:
        mutedUntil = DateTime.now().add(const Duration(days: 36500)); // 100 years
        break;
      case MuteDuration.unmuted:
        mutedUntil = null;
        break;
    }
    
    await _firestore
        .collection('users/$userId/group_notification_settings')
        .doc(groupId)
        .set({
      'muteDuration': duration.toString().split('.').last,
      'mutedUntil': mutedUntil != null ? Timestamp.fromDate(mutedUntil) : null,
    }, SetOptions(merge: true));
  }
  
  // Check if group is muted
  Future<bool> isGroupMuted({
    required String userId,
    required String groupId,
  }) async {
    final settings = await getSettings(userId: userId, groupId: groupId);
    
    if (settings.mutedUntil == null) return false;
    
    return DateTime.now().isBefore(settings.mutedUntil!);
  }
  
  // Stream settings changes
  Stream<GroupNotificationSettings> streamSettings({
    required String userId,
    required String groupId,
  }) {
    return _firestore
        .collection('users/$userId/group_notification_settings')
        .doc(groupId)
        .snapshots()
        .map((doc) {
      if (doc.exists) {
        return GroupNotificationSettings.fromFirestore(doc);
      }
      return GroupNotificationSettings(userId: userId, groupId: groupId);
    });
  }
}
```

### **Implementation Steps:**

1. Create `GroupNotificationSettings` model
2. Create `GroupNotificationService` service
3. Build `GroupNotificationSettingsScreen` UI
4. Integrate with `group_info_screen.dart`
5. Add quick-mute options to chat screen (1h, 8h, 1 week, always)

### **Testing Checklist:**
- [ ] Save settings to Firestore
- [ ] Load settings on screen open
- [ ] Mute group for different durations
- [ ] Show muted indicator in groups list
- [ ] Quick-mute from chat screen
- [ ] Preview sound playback works

---

## ✅ P0-3: EXIT/DELETE GROUP CONFIRMATION

### **File:** Update `lib/screens/groups/group_info_screen.dart` (EXISTING)

### **Purpose:**
Add proper confirmation dialogs for leaving or deleting a group with clear warnings about consequences.

### **UI Flow:**

#### **For Regular Members (Leave Group):**

```dart
// Show confirmation dialog
void _showLeaveGroupDialog() {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Leave Group?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Are you sure you want to leave this group?'),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: const [
                Icon(Icons.warning_amber, color: Colors.orange),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'You will no longer receive messages from this group.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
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
            Navigator.pop(context); // Close dialog
            await _leaveGroup();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
          ),
          child: const Text('Leave'),
        ),
      ],
    ),
  );
}

Future<void> _leaveGroup() async {
  try {
    await _groupService.leaveGroup(
      groupId: widget.group.id,
      userId: _currentUserId!,
      userName: _authService.currentUser!.displayName ?? 'User',
    );
    
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You have left the group')),
      );
    }
  } catch (e) {
    if (mounted) {
      ErrorHandler.show(
        context: context,
        error: e,
        onRetry: _leaveGroup,
      );
    }
  }
}
```

#### **For Group Owner (Delete Group):**

```dart
void _showDeleteGroupDialog() {
  // Step 1: Show initial warning
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        children: const [
          Icon(Icons.warning, color: Colors.red),
          SizedBox(width: 8),
          Text('Delete Group?'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'This action cannot be undone!',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
          ),
          const SizedBox(height: 16),
          const Text('Deleting this group will:'),
          const SizedBox(height: 8),
          _buildConsequenceItem('❌ Remove all ${widget.group.memberCount} members'),
          _buildConsequenceItem('❌ Delete all messages and media'),
          _buildConsequenceItem('❌ Delete all shared materials'),
          _buildConsequenceItem('❌ Cancel all scheduled sessions'),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: const [
                Icon(Icons.info_outline, color: Colors.red),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'As the group owner, you must delete the group. You cannot simply leave.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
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
            Navigator.pop(context); // Close first dialog
            _showDeleteConfirmation(); // Show confirmation input
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
          ),
          child: const Text('Continue'),
        ),
      ],
    ),
  );
}

// Step 2: Require user to type group name to confirm
void _showDeleteConfirmation() {
  final TextEditingController _confirmController = TextEditingController();
  bool _isValid = false;
  
  showDialog(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Confirm Deletion'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Type "${widget.group.name}" to confirm:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _confirmController,
              decoration: InputDecoration(
                hintText: widget.group.name,
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  _isValid = value == widget.group.name;
                });
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _isValid
                ? () async {
                    Navigator.pop(context); // Close dialog
                    await _deleteGroup();
                  }
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    ),
  );
}

Future<void> _deleteGroup() async {
  // Show loading dialog
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => const AlertDialog(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Deleting group...'),
        ],
      ),
    ),
  );
  
  try {
    await _groupService.deleteGroup(
      groupId: widget.group.id,
      userId: _currentUserId!,
    );
    
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Group deleted successfully'),
          backgroundColor: Colors.green,
        ),
      );
    }
  } catch (e) {
    if (mounted) {
      Navigator.pop(context); // Close loading dialog
      ErrorHandler.show(
        context: context,
        error: e,
        onRetry: _deleteGroup,
      );
    }
  }
}

Widget _buildConsequenceItem(String text) {
  return Padding(
    padding: const EdgeInsets.only(left: 8, bottom: 4),
    child: Text(text, style: const TextStyle(fontSize: 14)),
  );
}
```

### **Service Used:**
- `AdvancedGroupService.leaveGroup()` ✅ Already implemented (line 162)
- `AdvancedGroupService.deleteGroup()` ✅ Already implemented (line 199)

### **Testing Checklist:**
- [ ] Regular member sees "Leave Group" option
- [ ] Owner sees "Delete Group" option (not leave)
- [ ] Leave confirmation shows consequences
- [ ] Delete requires typing group name
- [ ] Owner cannot delete until name is typed correctly
- [ ] Successful leave redirects to groups list
- [ ] Successful delete shows confirmation

---

## ✅ P0-4: REPORT MEMBER DIALOG

### **File:** `lib/widgets/groups/report_member_dialog.dart` (NEW)

### **Purpose:**
Allow users to report abusive behavior with categorized reasons and evidence.

### **UI Structure:**

```
┌─────────────────────────────────────┐
│ Report Member                       │
├─────────────────────────────────────┤
│                                     │
│ Report: John Doe                    │
│ @johndoe                            │
│                                     │
│ Reason for report                   │
│ [Select reason ▼]                   │
│   - Spam                            │
│   - Harassment                      │
│   - Inappropriate content           │
│   - Fake profile                    │
│   - Offensive language              │
│   - Threats or violence             │
│   - Other                           │
│                                     │
│ Additional details (optional)       │
│ ┌─────────────────────────────────┐ │
│ │                                 │ │
│ │                                 │ │
│ │                                 │ │
│ └─────────────────────────────────┘ │
│ 0 / 500 characters                  │
│                                     │
│ 📎 Attach evidence (optional)       │
│ [Select Message]                    │
│                                     │
│ ⚠️ False reports may result in      │
│    account suspension               │
│                                     │
│ [Cancel]              [Submit]      │
└─────────────────────────────────────┘
```

### **Data Model:**

Create: `lib/models/member_report.dart` (NEW)

```dart
enum ReportReason {
  spam,
  harassment,
  inappropriateContent,
  fakeProfile,
  offensiveLanguage,
  threatsViolence,
  other,
}

class MemberReport {
  final String id;
  final String groupId;
  final String reportedUserId;
  final String reportedUserName;
  final String reporterUserId;
  final String reporterUserName;
  final ReportReason reason;
  final String? details;
  final String? evidenceMessageId;
  final DateTime reportedAt;
  final ReportStatus status;
  final String? resolvedBy;
  final DateTime? resolvedAt;
  final String? resolution;
  
  MemberReport({
    required this.id,
    required this.groupId,
    required this.reportedUserId,
    required this.reportedUserName,
    required this.reporterUserId,
    required this.reporterUserName,
    required this.reason,
    this.details,
    this.evidenceMessageId,
    required this.reportedAt,
    this.status = ReportStatus.pending,
    this.resolvedBy,
    this.resolvedAt,
    this.resolution,
  });
  
  String get reasonText {
    switch (reason) {
      case ReportReason.spam:
        return 'Spam';
      case ReportReason.harassment:
        return 'Harassment';
      case ReportReason.inappropriateContent:
        return 'Inappropriate Content';
      case ReportReason.fakeProfile:
        return 'Fake Profile';
      case ReportReason.offensiveLanguage:
        return 'Offensive Language';
      case ReportReason.threatsViolence:
        return 'Threats or Violence';
      case ReportReason.other:
        return 'Other';
    }
  }
  
  factory MemberReport.fromFirestore(DocumentSnapshot doc) { ... }
  Map<String, dynamic> toFirestore() { ... }
}

enum ReportStatus {
  pending,
  underReview,
  resolved,
  dismissed,
}
```

### **Service:**

Create: `lib/services/member_report_service.dart` (NEW)

```dart
class MemberReportService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Submit a report
  Future<String> submitReport({
    required String groupId,
    required String reportedUserId,
    required String reportedUserName,
    required String reporterUserId,
    required String reporterUserName,
    required ReportReason reason,
    String? details,
    String? evidenceMessageId,
  }) async {
    try {
      // Check if group allows member reports
      final groupDoc = await _firestore.collection('groups').doc(groupId).get();
      if (!groupDoc.exists) {
        throw Exception('Group not found');
      }
      
      final groupData = groupDoc.data()!;
      final settings = GroupSettings.fromMap(groupData['settings'] ?? {});
      
      if (!settings.allowMemberReports) {
        throw Exception('Member reporting is disabled for this group');
      }
      
      // Create report
      final reportRef = _firestore
          .collection('groups/$groupId/reports')
          .doc();
      
      final report = MemberReport(
        id: reportRef.id,
        groupId: groupId,
        reportedUserId: reportedUserId,
        reportedUserName: reportedUserName,
        reporterUserId: reporterUserId,
        reporterUserName: reporterUserName,
        reason: reason,
        details: details,
        evidenceMessageId: evidenceMessageId,
        reportedAt: DateTime.now(),
      );
      
      await reportRef.set(report.toFirestore());
      
      // Notify admins
      await _notifyAdmins(groupId, report);
      
      Logger.info('Report submitted: ${report.id}');
      return reportRef.id;
    } catch (e) {
      Logger.error('Error submitting report: $e');
      rethrow;
    }
  }
  
  // Get pending reports (admin only)
  Stream<List<MemberReport>> streamPendingReports(String groupId) {
    return _firestore
        .collection('groups/$groupId/reports')
        .where('status', isEqualTo: 'pending')
        .orderBy('reportedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MemberReport.fromFirestore(doc))
            .toList());
  }
  
  // Get all reports for a user (admin only)
  Future<List<MemberReport>> getUserReports({
    required String groupId,
    required String userId,
  }) async {
    final snapshot = await _firestore
        .collection('groups/$groupId/reports')
        .where('reportedUserId', isEqualTo: userId)
        .orderBy('reportedAt', descending: true)
        .get();
    
    return snapshot.docs
        .map((doc) => MemberReport.fromFirestore(doc))
        .toList();
  }
  
  // Resolve report (admin only)
  Future<void> resolveReport({
    required String groupId,
    required String reportId,
    required String resolvedBy,
    required ReportStatus status,
    required String resolution,
  }) async {
    await _firestore
        .collection('groups/$groupId/reports')
        .doc(reportId)
        .update({
      'status': status.toString().split('.').last,
      'resolvedBy': resolvedBy,
      'resolvedAt': Timestamp.now(),
      'resolution': resolution,
    });
    
    Logger.info('Report resolved: $reportId');
  }
  
  // Check if user has been reported multiple times
  Future<int> getReportCount({
    required String groupId,
    required String userId,
  }) async {
    final snapshot = await _firestore
        .collection('groups/$groupId/reports')
        .where('reportedUserId', isEqualTo: userId)
        .where('status', isEqualTo: 'resolved')
        .get();
    
    return snapshot.docs.length;
  }
  
  // Notify admins of new report
  Future<void> _notifyAdmins(String groupId, MemberReport report) async {
    // Get group admins
    final groupDoc = await _firestore.collection('groups').doc(groupId).get();
    final adminIds = List<String>.from(groupDoc.data()!['admins'] ?? []);
    
    // Send notifications to all admins
    // (Integrate with notification service)
    Logger.info('Notifying ${adminIds.length} admins of new report');
  }
}
```

### **Firestore Structure:**

```
groups/
  └── {groupId}/
      └── reports/
          └── {reportId}/
              ├── groupId: string
              ├── reportedUserId: string
              ├── reportedUserName: string
              ├── reporterUserId: string
              ├── reporterUserName: string
              ├── reason: 'spam' | 'harassment' | ...
              ├── details: string
              ├── evidenceMessageId: string (optional)
              ├── reportedAt: Timestamp
              ├── status: 'pending' | 'underReview' | 'resolved' | 'dismissed'
              ├── resolvedBy: string (optional)
              ├── resolvedAt: Timestamp (optional)
              └── resolution: string (optional)
```

### **Implementation:**

```dart
class ReportMemberDialog extends StatefulWidget {
  final String groupId;
  final String reportedUserId;
  final String reportedUserName;
  
  const ReportMemberDialog({
    super.key,
    required this.groupId,
    required this.reportedUserId,
    required this.reportedUserName,
  });
  
  @override
  State<ReportMemberDialog> createState() => _ReportMemberDialogState();
}

class _ReportMemberDialogState extends State<ReportMemberDialog> {
  final MemberReportService _reportService = MemberReportService();
  final AuthService _authService = AuthService();
  final TextEditingController _detailsController = TextEditingController();
  
  ReportReason? _selectedReason;
  bool _isSubmitting = false;
  
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Report Member'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Reported user info
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const CircleAvatar(child: Icon(Icons.person)),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.reportedUserName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '@${widget.reportedUserId}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Reason dropdown
            const Text(
              'Reason for report',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<ReportReason>(
              value: _selectedReason,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Select reason',
              ),
              items: ReportReason.values.map((reason) {
                return DropdownMenuItem(
                  value: reason,
                  child: Text(_getReasonText(reason)),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedReason = value;
                });
              },
            ),
            
            const SizedBox(height: 20),
            
            // Details text area
            const Text(
              'Additional details (optional)',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _detailsController,
              maxLines: 4,
              maxLength: 500,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Provide additional context...',
              ),
            ),
            
            const SizedBox(height: 12),
            
            // Warning
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: const [
                  Icon(Icons.warning_amber, color: Colors.orange, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'False reports may result in account suspension',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _selectedReason == null || _isSubmitting
              ? null
              : _submitReport,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Submit Report'),
        ),
      ],
    );
  }
  
  Future<void> _submitReport() async {
    setState(() => _isSubmitting = true);
    
    try {
      final currentUser = _authService.currentUser!;
      
      await _reportService.submitReport(
        groupId: widget.groupId,
        reportedUserId: widget.reportedUserId,
        reportedUserName: widget.reportedUserName,
        reporterUserId: currentUser.uid,
        reporterUserName: currentUser.displayName ?? 'User',
        reason: _selectedReason!,
        details: _detailsController.text.trim().isEmpty
            ? null
            : _detailsController.text.trim(),
      );
      
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Report submitted successfully. Admins have been notified.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ErrorHandler.show(
          context: context,
          error: e,
          onRetry: _submitReport,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }
  
  String _getReasonText(ReportReason reason) {
    switch (reason) {
      case ReportReason.spam:
        return 'Spam';
      case ReportReason.harassment:
        return 'Harassment';
      case ReportReason.inappropriateContent:
        return 'Inappropriate Content';
      case ReportReason.fakeProfile:
        return 'Fake Profile';
      case ReportReason.offensiveLanguage:
        return 'Offensive Language';
      case ReportReason.threatsViolence:
        return 'Threats or Violence';
      case ReportReason.other:
        return 'Other';
    }
  }
  
  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }
}
```

### **Integration Points:**

1. **Member List (in group_info_screen.dart):**
   - Add "Report" option in member context menu
   - Show report history for admins

2. **Admin Control Screen:**
   - Add "Reports" tab to view pending reports
   - Show report count badge
   - Allow admins to review and resolve reports

3. **Group Settings:**
   - Toggle `allowMemberReports` setting
   - Show warning if disabled

### **Testing Checklist:**
- [ ] Regular member can report another member
- [ ] Report submits to Firestore correctly
- [ ] Admins receive notification of new report
- [ ] Cannot report if `allowMemberReports` is false
- [ ] Cannot submit without selecting a reason
- [ ] Character limit enforced on details
- [ ] Success message shows after submission

---

## 📊 SUMMARY OF P0 FEATURES

### **Completion Metrics:**

| Feature | Files to Create | Files to Update | Lines of Code | Time Estimate |
|---------|----------------|-----------------|---------------|---------------|
| Group Settings Screen | 1 | 1 | ~500 | 3 hours |
| Notification Settings | 3 (model, service, screen) | 2 | ~800 | 4 hours |
| Exit/Delete Confirmation | 0 | 1 | ~250 | 1.5 hours |
| Report Member Dialog | 3 (model, service, widget) | 2 | ~700 | 3.5 hours |
| **Total** | **7 new files** | **6 updates** | **~2,250 lines** | **12 hours (2 days)** |

### **Service Integration:**

- ✅ **Existing Services Used:** `AdvancedGroupService` (updateGroupSettings, leaveGroup, deleteGroup)
- 🆕 **New Services:** `GroupNotificationService`, `MemberReportService`
- 🆕 **New Models:** `GroupNotificationSettings`, `MemberReport`

### **Firestore Collections:**

```
users/
  └── {userId}/
      └── group_notification_settings/
          └── {groupId}/
              └── ... notification settings

groups/
  └── {groupId}/
      └── reports/
          └── {reportId}/
              └── ... report data
```

### **Next Steps After P0:**

1. ✅ Test all P0 features end-to-end
2. ✅ Commit with detailed message
3. ✅ Move to P1 features (Analytics, Polls, Scheduled Messages)

---

**Document Version:** 1.0  
**Last Updated:** November 11, 2025  
**Status:** Ready for Implementation ✅

