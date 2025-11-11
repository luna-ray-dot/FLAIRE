# 🎯 QUICK REFERENCE: GROUPS POLLS & EDIT MESSAGE

## 📱 User Guide

### Creating a Poll

1. Open group chat
2. Tap **attachment icon** (📎)
3. Tap **"Create Poll"** (first option)
4. Fill in:
   - **Question**: "What time works best?"
   - **Options**: Add 2-10 options
   - **Settings**:
     - ☑️ Allow multiple votes
     - ☑️ Anonymous voting
     - 🕐 Set expiration (optional)
5. Tap **"Create Poll"**
6. Poll appears in chat immediately

### Voting on a Poll

1. See poll in chat
2. **Tap option(s)** to select
   - Radio button = single vote
   - Checkbox = multiple votes
3. Tap **"Submit Vote"**
4. View results with percentages
5. **"Change Vote"** button appears if you want to change

### Editing a Message

1. **Long-press** your own message (within 5 minutes)
2. Tap **"Edit"**
3. Modify text in dialog
4. Tap **"Save"**
5. Message updates with **(edited)** indicator

**Note**: Edit option only appears for 5 minutes after sending!

---

## 👨‍💻 Developer Guide

### Polls System

#### Create a Poll

```dart
final poll = await GroupPollService().createPoll(
  groupId: 'group123',
  question: 'What time works best?',
  optionTexts: ['Morning', 'Afternoon', 'Evening'],
  createdBy: userId,
  createdByName: userName,
  expiresAt: DateTime.now().add(Duration(days: 1)),
  allowMultipleVotes: false,
  isAnonymous: false,
);
```

#### Vote on Poll

```dart
await GroupPollService().vote(
  groupId: 'group123',
  pollId: 'poll456',
  userId: userId,
  userName: userName,
  optionIds: ['option_1'], // Can be multiple
);
```

#### Stream Polls

```dart
StreamBuilder<List<GroupPoll>>(
  stream: GroupPollService().streamGroupPolls(
    groupId: 'group123',
    activeOnly: false,
  ),
  builder: (context, snapshot) {
    final polls = snapshot.data ?? [];
    return ListView(
      children: polls.map((poll) => PollCard(
        poll: poll,
        currentUserId: userId,
        currentUserName: userName,
        groupId: groupId,
      )).toList(),
    );
  },
)
```

#### Display Poll

```dart
PollCard(
  poll: poll,
  currentUserId: 'user123',
  currentUserName: 'John Doe',
  groupId: 'group123',
  isAdmin: true,
  onPollUpdated: () {
    // Refresh UI if needed
  },
)
```

### Edit Message

#### Edit a Message

```dart
await GroupChatProvider().editMessage(
  'group123',
  'message456',
  'Updated content',
);
```

#### Check if Editable

```dart
bool canEdit(GroupMessage message, String currentUserId) {
  final timeSinceSent = DateTime.now().difference(message.timestamp);
  return message.type == MessageType.text &&
         message.senderId == currentUserId &&
         timeSinceSent.inMinutes <= 5;
}
```

#### Display Edited Indicator

```dart
Row(
  children: [
    Text(formatTime(message.timestamp)),
    if (message.editedAt != null)
      Text(' (edited)', style: italicStyle),
  ],
)
```

---

## 🔧 Configuration

### Time Limits

**Edit Message Time Limit**: 5 minutes

Location: `lib/services/group_chat_service.dart`

```dart
// Line 416
if (timeSinceSent.inMinutes > 5) {
  throw Exception('Message can only be edited within 5 minutes');
}
```

To change globally, create constant:

```dart
class MessageConfig {
  static const editTimeLimit = Duration(minutes: 5);
}
```

Then update all references.

### Poll Limits

**Options**: 2-10 options required

Location: `lib/services/group_poll_service.dart`

```dart
// Line 31
if (optionTexts.length < 2 || optionTexts.length > 10) {
  throw Exception('Poll must have between 2 and 10 options');
}
```

---

## 📊 Firestore Structure

### Polls

```
groups/
  {groupId}/
    polls/
      {pollId}/
        question: string
        options: array
          - id: string
          - text: string
          - votes: number
          - voterIds: array (empty if anonymous)
        createdBy: string
        createdByName: string
        createdAt: timestamp
        expiresAt: timestamp (optional)
        isClosed: boolean
        allowMultipleVotes: boolean
        isAnonymous: boolean
        totalVotes: number
        
        votes/
          {userId}/
            pollId: string
            userId: string
            optionIds: array
            votedAt: timestamp
```

### Messages with Edit

```
groups/
  {groupId}/
    messages/
      {messageId}/
        content: string
        editedAt: timestamp ← NEW
        timestamp: timestamp (original)
        senderId: string
        senderName: string
        type: string
```

---

## ✅ Checklists

### Poll Creation Checklist

- [ ] Open group chat
- [ ] Tap attachment icon
- [ ] Tap "Create Poll"
- [ ] Enter question (max 200 chars)
- [ ] Add 2-10 options (max 100 chars each)
- [ ] Configure settings (optional)
- [ ] Set expiration (optional)
- [ ] Tap "Create Poll"
- [ ] Verify poll appears in chat

### Message Edit Checklist

- [ ] Send a test message
- [ ] Long-press message within 5 minutes
- [ ] Verify "Edit" option appears
- [ ] Tap "Edit"
- [ ] Modify text
- [ ] Tap "Save"
- [ ] Verify "(edited)" indicator appears
- [ ] Wait 5+ minutes
- [ ] Long-press message again
- [ ] Verify "Edit" option hidden

### Poll Voting Checklist

- [ ] See poll in chat
- [ ] Tap option(s)
- [ ] Verify selection highlights
- [ ] Tap "Submit Vote"
- [ ] Verify results appear
- [ ] Check percentage calculations
- [ ] Verify vote count updates
- [ ] Test "Change Vote" button
- [ ] Verify winner highlighting (green)

---

## 🐛 Troubleshooting

### Poll Not Appearing

**Problem**: Poll doesn't show after creation

**Solutions**:
1. Check if StreamBuilder is set up correctly
2. Verify groupId matches
3. Check Firebase rules allow read access
4. Reload messages manually

### Edit Option Not Visible

**Problem**: Can't see edit option for recent message

**Possible Causes**:
1. Message is older than 5 minutes
2. Message is not text type (image/file)
3. Message is from another user
4. App time is out of sync

**Solutions**:
1. Check message timestamp
2. Verify message.type == MessageType.text
3. Verify message.senderId == currentUserId
4. Sync device time

### Vote Not Registering

**Problem**: Vote doesn't update poll results

**Solutions**:
1. Check Firebase Firestore permissions
2. Verify user is authenticated
3. Check if poll is active (not closed/expired)
4. Look for error in SnackBar message
5. Check console for error logs

### "(edited)" Not Showing

**Problem**: Edited messages don't show indicator

**Solutions**:
1. Verify editedAt is being saved in Firestore
2. Check message model includes editedAt property
3. Reload messages to fetch latest data
4. Verify UI checks message.editedAt != null

---

## 📞 Support

### Where to Find Help

- **Documentation**: Check `GROUPS_PHASE_3.1_POLLS_COMPLETE.md`
- **Code Examples**: See `SESSION_COMPLETION_SUMMARY.md`
- **Service Methods**: `lib/services/group_poll_service.dart`
- **Widget Usage**: `lib/widgets/groups/poll_card.dart`

### Common Issues

| Issue | Solution |
|-------|----------|
| Poll options not saving | Check 2-10 option limit |
| Can't edit old message | Check 5-minute time limit |
| Edit dialog empty | Message content not passed correctly |
| Vote count wrong | Transaction may have failed - check logs |
| Poll won't close | Verify user is admin |

---

## 🎯 Best Practices

### Polls

✅ **DO**:
- Keep questions clear and concise
- Use 2-6 options for best UX
- Set expiration for time-sensitive polls
- Use anonymous voting for sensitive topics

❌ **DON'T**:
- Create polls with just 1 option
- Use extremely long questions (>200 chars)
- Set expiration too short (<1 hour)
- Edit poll after users voted (not supported)

### Message Editing

✅ **DO**:
- Edit within 5 minutes
- Fix typos and minor corrections
- Keep original meaning intact
- Check edited content before saving

❌ **DON'T**:
- Wait too long to edit
- Completely change message meaning
- Edit after others replied
- Save empty messages

---

## 🚀 Performance Tips

1. **Polls**: Use `activeOnly: true` filter when only showing active polls
2. **Messages**: Implement pagination for large chat histories
3. **Streams**: Dispose StreamBuilder subscriptions properly
4. **Caching**: Use provider caching to reduce Firestore reads
5. **Images**: Lazy load poll results visualization

---

## 📈 Analytics Tracking (Future)

Suggested events to track:

- `poll_created`
- `poll_voted`
- `poll_vote_changed`
- `poll_closed`
- `message_edited`
- `edit_within_time_limit`
- `edit_beyond_time_limit_attempted`

---

**Last Updated**: December 2024  
**Version**: 1.0.0  
**Status**: Production Ready ✅

