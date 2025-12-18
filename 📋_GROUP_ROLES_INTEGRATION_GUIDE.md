# 🔗 Group Roles Management - Integration Guide

## Quick Integration Steps

### 1️⃣ Add to Group Detail Screen

```dart
// In lib/screens/groups/group_detail_screen.dart
// Add to AppBar actions or settings section

IconButton(
  icon: const Icon(Icons.admin_panel_settings),
  tooltip: 'Manage Roles',
  onPressed: () {
    Navigator.pushNamed(
      context,
      AppRouter.groupRolesManagementRoute,
      arguments: {
        'groupId': widget.groupId,
        'groupName': widget.groupName,
      },
    );
  },
)
```

### 2️⃣ Add to Group Settings Screen

```dart
// In lib/screens/groups/group_settings_screen.dart
// Add to admin tools section

GlassCard(
  child: ListTile(
    leading: Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(Icons.shield, color: Colors.red),
    ),
    title: const Text('Manage Roles & Permissions'),
    subtitle: const Text('Control member roles and permissions'),
    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
    onTap: () {
      Navigator.pushNamed(
        context,
        AppRouter.groupRolesManagementRoute,
        arguments: {
          'groupId': groupId,
          'groupName': groupName,
        },
      );
    },
  ),
)
```

### 3️⃣ Add Role Badges to Member Lists

```dart
// In lib/screens/groups/group_members_screen.dart
import '../../widgets/groups/group_role_badge.dart';

// In member card/list tile
ListTile(
  leading: CircleAvatar(
    backgroundImage: member.avatar != null 
      ? NetworkImage(member.avatar!) 
      : null,
    child: member.avatar == null 
      ? Text(member.displayName[0].toUpperCase()) 
      : null,
  ),
  title: Text(member.displayName),
  subtitle: Text('Joined ${_formatDate(member.joinedAt)}'),
  trailing: GroupRoleBadge(
    role: member.role,
    size: BadgeSize.small,
  ),
)
```

### 4️⃣ Show Role Badges in Chat Messages

```dart
// In lib/screens/groups/group_chat_screen.dart
import '../../widgets/groups/group_role_badge.dart';

// In message header
Row(
  children: [
    CircleAvatar(radius: 16, ...),
    const SizedBox(width: 8),
    Text(
      message.senderName,
      style: const TextStyle(fontWeight: FontWeight.bold),
    ),
    const SizedBox(width: 6),
    GroupRoleBadge(
      role: message.senderRole,
      size: BadgeSize.small,
      showIcon: false, // Compact for chat
    ),
    const Spacer(),
    Text(
      _formatTime(message.timestamp),
      style: const TextStyle(fontSize: 12, color: Colors.grey),
    ),
  ],
)
```

### 5️⃣ Permission-Based UI Display

```dart
// Check permissions before showing actions
FutureBuilder<bool>(
  future: _groupService.hasPermission(
    groupId: groupId,
    userId: currentUserId,
    permission: GroupPermission.deleteMessages,
  ),
  builder: (context, snapshot) {
    final canDelete = snapshot.data ?? false;
    
    return canDelete
      ? IconButton(
          icon: const Icon(Icons.delete),
          onPressed: () => _deleteMessage(messageId),
        )
      : const SizedBox.shrink();
  },
)
```

---

## 🎨 Role Badge Variations

### Normal Size with Icon (Default)
```dart
GroupRoleBadge(
  role: GroupRole.admin,
)
```

### Small Size (For Lists)
```dart
GroupRoleBadge(
  role: GroupRole.moderator,
  size: BadgeSize.small,
)
```

### Without Icon (Compact)
```dart
GroupRoleBadge(
  role: GroupRole.member,
  showIcon: false,
)
```

### Small + No Icon (Ultra Compact)
```dart
GroupRoleBadge(
  role: GroupRole.viewer,
  size: BadgeSize.small,
  showIcon: false,
)
```

---

## 🔒 Permission Checks

### Check Single Permission
```dart
final canKick = await _groupService.hasPermission(
  groupId: groupId,
  userId: userId,
  permission: GroupPermission.kickMembers,
);

if (canKick) {
  // Show kick button
}
```

### Check User Role
```dart
final userRole = await _groupService.getMemberRole(groupId, userId);

if (userRole == GroupRole.admin || userRole == GroupRole.moderator) {
  // Show moderation tools
}
```

### Get All Permissions for Role
```dart
final permissions = rolePermissions[GroupRole.moderator];
// Returns: Set<GroupPermission>

if (permissions.contains(GroupPermission.deleteMessages)) {
  // User can delete messages
}
```

---

## 📊 Example: Full Member Card with Role

```dart
class MemberCard extends StatelessWidget {
  final GroupMember member;
  final VoidCallback? onTap;

  const MemberCard({
    super.key,
    required this.member,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: _getRoleColor(member.role).withValues(alpha: 0.1),
          child: Text(
            member.displayName[0].toUpperCase(),
            style: TextStyle(
              color: _getRoleColor(member.role),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Row(
          children: [
            Text(member.displayName),
            if (member.isVerifiedCreator) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.verified,
                size: 16,
                color: Colors.blue,
              ),
            ],
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GroupRoleBadge(
              role: member.role,
              size: BadgeSize.small,
            ),
            const SizedBox(height: 4),
            Text(
              'Joined ${_formatDate(member.joinedAt)}',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        trailing: member.isMuted
          ? Icon(Icons.volume_off, color: Colors.grey.shade400)
          : null,
      ),
    );
  }

  Color _getRoleColor(GroupRole role) {
    switch (role) {
      case GroupRole.admin:
        return Colors.red;
      case GroupRole.moderator:
        return Colors.orange;
      case GroupRole.member:
        return Colors.blue;
      case GroupRole.viewer:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    
    if (diff.inDays < 1) return 'Today';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    if (diff.inDays < 30) return '${(diff.inDays / 7).floor()}w ago';
    if (diff.inDays < 365) return '${(diff.inDays / 30).floor()}mo ago';
    return '${(diff.inDays / 365).floor()}y ago';
  }
}
```

---

## 🎯 Common Use Cases

### 1. Group Admin Panel
```dart
// Show manage roles button only to admins
if (currentUserRole == GroupRole.admin) {
  ElevatedButton.icon(
    icon: const Icon(Icons.shield),
    label: const Text('Manage Roles'),
    onPressed: () => Navigator.pushNamed(
      context,
      AppRouter.groupRolesManagementRoute,
      arguments: {'groupId': groupId, 'groupName': groupName},
    ),
  );
}
```

### 2. Conditional Message Actions
```dart
// Show delete button to admins and moderators
FutureBuilder<bool>(
  future: _groupService.hasPermission(
    groupId: groupId,
    userId: currentUserId,
    permission: GroupPermission.deleteMessages,
  ),
  builder: (context, snapshot) {
    if (snapshot.data == true) {
      return IconButton(
        icon: const Icon(Icons.delete, color: Colors.red),
        onPressed: () => _deleteMessage(),
      );
    }
    return const SizedBox.shrink();
  },
)
```

### 3. Resource Sharing UI
```dart
// Enable share button based on permission
ElevatedButton(
  onPressed: hasSharePermission ? _shareResource : null,
  child: const Text('Share Resource'),
)

// Check permission on load
void _checkPermissions() async {
  hasSharePermission = await _groupService.hasPermission(
    groupId: groupId,
    userId: currentUserId,
    permission: GroupPermission.shareResources,
  );
  setState(() {});
}
```

### 4. Member List Filtering
```dart
// Filter members by role
final admins = members.where((m) => m.role == GroupRole.admin).toList();
final moderators = members.where((m) => m.role == GroupRole.moderator).toList();

// Show in separate sections with badges
```

---

## 🚀 Quick Start Checklist

- [ ] Add "Manage Roles" button to group detail screen
- [ ] Add "Manage Roles" option to group settings
- [ ] Add role badges to member list items
- [ ] Add role badges to chat message headers
- [ ] Implement permission checks before showing actions
- [ ] Test with different user roles (admin, mod, member, viewer)
- [ ] Verify non-admins see permission denied message
- [ ] Test role change functionality
- [ ] Verify role badges display with correct colors
- [ ] Check responsive layout on different screen sizes

---

## 📚 Related Files

**Core Files**:
- `lib/screens/groups/group_roles_management_screen.dart` - Main management UI
- `lib/widgets/groups/group_role_badge.dart` - Reusable badge widget
- `lib/services/group_service.dart` - Backend role logic
- `lib/navigation/app_router.dart` - Route definition

**Integration Targets**:
- `lib/screens/groups/group_detail_screen.dart` - Add management button
- `lib/screens/groups/group_settings_screen.dart` - Add settings option
- `lib/screens/groups/group_members_screen.dart` - Add role badges
- `lib/screens/groups/group_chat_screen.dart` - Show sender roles
- `lib/screens/social/activity_feed_screen.dart` - Display in activities

---

## 🎓 Best Practices

1. **Always Check Permissions Server-Side**: Frontend checks are for UX, backend enforces security
2. **Use Role Badges Consistently**: Same colors/icons everywhere
3. **Explain Permissions**: Show users what each role can do
4. **Provide Feedback**: Show success/error messages for role changes
5. **Cache Role Data**: Avoid repeated Firestore queries
6. **Handle Edge Cases**: Missing usernames, deleted users, network errors
7. **Respect Hierarchy**: Prevent lower roles from managing higher roles

---

**Integration Status**: Ready for Implementation ✅  
**Estimated Integration Time**: 2-3 hours  
**Testing Required**: Role-based access, UI consistency, permission enforcement
