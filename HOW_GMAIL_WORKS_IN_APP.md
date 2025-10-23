# 📧 How Gmail Functions Work in Your FLAIRE App

**Last Updated:** October 22, 2025  
**Your Question:** "How will the Gmail function be called in the app?"

---

## 🎯 Quick Answer

Gmail is **already integrated** and ready to use! It's called from your AI chatbot screen through the Gmail service. Here's the flow:

```
User opens AI Chat → Clicks Gmail Tab → Signs in with Google → Can send/read emails
```

---

## 📱 Where Gmail is Used in Your App

### Location: AI Chatbot Screen
**File:** `lib/screens/ai/organized_ai_chat_screen.dart`

Your app has a **Tools Tab** in the AI Chatbot with Gmail integration.

---

## 🔄 Complete Gmail Flow (Step-by-Step)

### 1️⃣ **User Opens AI Chat Screen**

```dart
// File: lib/screens/ai/organized_ai_chat_screen.dart

class _OrganizedAIChatScreenState extends State<OrganizedAIChatScreen> {
  final GmailService _gmailService = GmailService();  // ← Gmail service initialized
  
  // ... rest of the screen
}
```

### 2️⃣ **User Navigates to "Tools" Tab**

The screen has multiple tabs:
- 💬 Chat
- 🧠 Memory
- 🛠️ **Tools** ← Gmail is here!
- ⚙️ Settings

### 3️⃣ **User Clicks on Gmail Features**

Two main Gmail actions available:

#### A) **View Inbox**
```dart
Future<void> _loadGmailInbox() async {
  setState(() => _isLoading = true);

  try {
    // Step 1: Initialize Gmail (triggers OAuth sign-in if needed)
    final initialized = await _gmailService.initialize();
    if (!initialized) {
      _showSnackbar('Please sign in to Gmail');
      return;
    }

    // Step 2: Fetch inbox messages
    final messages = await _gmailService.getInboxMessages(maxResults: 20);
    
    // Step 3: Display messages in the UI
    setState(() => _gmailMessages = messages);
    _showSnackbar('Loaded ${messages.length} emails');
  } catch (e) {
    _showSnackbar('Failed to load inbox: ${e.toString()}');
  } finally {
    setState(() => _isLoading = false);
  }
}
```

#### B) **Send Email**
```dart
Future<void> _composeEmail() async {
  // Step 1: Show email compose dialog
  final result = await showDialog<Map<String, String>>(
    context: context,
    builder: (context) => const EmailComposeDialog(),
  );

  if (result == null) return; // User cancelled

  setState(() => _isLoading = true);

  try {
    // Step 2: Initialize Gmail (triggers OAuth sign-in if needed)
    final initialized = await _gmailService.initialize();
    if (!initialized) {
      _showSnackbar('Please sign in to Gmail');
      return;
    }

    // Step 3: Send the email
    final success = await _gmailService.sendEmail(
      to: result['to']!,
      subject: result['subject']!,
      body: result['body']!,
      cc: ccList,
      bcc: bccList,
    );

    // Step 4: Show result
    if (success) {
      _showSnackbar('Email sent successfully!');
    } else {
      _showSnackbar('Failed to send email');
    }
  } catch (e) {
    _showSnackbar('Error sending email: ${e.toString()}');
  } finally {
    setState(() => _isLoading = false);
  }
}
```

---

## 🏗️ Architecture Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                  FLAIRE APP ARCHITECTURE                    │
└─────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────┐
│  USER INTERFACE LAYER                                       │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  organized_ai_chat_screen.dart                              │
│  ├─── 💬 Chat Tab                                           │
│  ├─── 🧠 Memory Tab                                         │
│  ├─── 🛠️ Tools Tab                                          │
│  │    ├─── 📧 Gmail Inbox Button  ← Calls _loadGmailInbox()│
│  │    └─── ✉️ Compose Email Button ← Calls _composeEmail() │
│  └─── ⚙️ Settings Tab                                       │
│                                                             │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│  SERVICE LAYER                                              │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  gmail_service.dart                                         │
│  ├─── initialize()           ← Signs in with Google OAuth  │
│  ├─── sendEmail()            ← Sends email via Gmail API   │
│  ├─── getInboxMessages()     ← Fetches inbox emails        │
│  └─── searchEmails()         ← Searches user's emails      │
│                                                             │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│  AUTHENTICATION LAYER                                       │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  google_sign_in package                                     │
│  ├─── Handles OAuth 2.0 flow                               │
│  ├─── Requests Gmail permissions                           │
│  ├─── Gets access tokens                                   │
│  └─── Manages token refresh                                │
│                                                             │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│  GOOGLE SERVICES                                            │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  Gmail API (https://gmail.googleapis.com/gmail/v1/)        │
│  ├─── /users/me/messages/send    ← Send email endpoint    │
│  ├─── /users/me/messages         ← List messages endpoint │
│  └─── /users/me/messages/{id}    ← Get message endpoint   │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

---

## 🎬 User Experience Flow

### Scenario 1: Reading Inbox

```
1. User opens FLAIRE app
         ↓
2. User navigates to AI Chat screen
         ↓
3. User taps "Tools" tab
         ↓
4. User taps "View Inbox" button
         ↓
5. App calls: _loadGmailInbox()
         ↓
6. GmailService.initialize() runs
         ↓
7. If not signed in: Google OAuth screen appears
         ↓
8. User approves Gmail permissions
         ↓
9. App gets access token
         ↓
10. GmailService.getInboxMessages() fetches emails
         ↓
11. Emails display in the app
         ↓
12. User can read email details
```

### Scenario 2: Sending Email

```
1. User taps "Compose Email" button
         ↓
2. Email compose dialog appears
         ↓
3. User fills in:
   - To: recipient@example.com
   - Subject: Meeting reminder
   - Body: Let's meet at 3pm
         ↓
4. User taps "Send"
         ↓
5. App calls: _composeEmail()
         ↓
6. GmailService.initialize() runs (signs in if needed)
         ↓
7. GmailService.sendEmail() sends the email
         ↓
8. Gmail API processes the send request
         ↓
9. Success message: "Email sent successfully!"
         ↓
10. Dialog closes
```

---

## 💻 Code Examples

### Example 1: How to Call Gmail from Anywhere in Your App

```dart
import 'package:flaire/services/gmail_service.dart';

class MyCustomScreen extends StatefulWidget {
  @override
  _MyCustomScreenState createState() => _MyCustomScreenState();
}

class _MyCustomScreenState extends State<MyCustomScreen> {
  final GmailService _gmailService = GmailService();

  Future<void> sendWelcomeEmail() async {
    // Initialize Gmail (signs in user if needed)
    final initialized = await _gmailService.initialize();
    if (!initialized) {
      print('User not signed in');
      return;
    }

    // Send the email
    final success = await _gmailService.sendEmail(
      to: 'user@example.com',
      subject: 'Welcome to FLAIRE!',
      body: '<h1>Welcome!</h1><p>Thanks for joining us.</p>',
    );

    if (success) {
      print('Welcome email sent!');
    }
  }

  Future<void> checkUnreadEmails() async {
    // Initialize
    await _gmailService.initialize();

    // Get inbox messages
    final messages = await _gmailService.getInboxMessages(maxResults: 10);

    // Filter unread
    final unread = messages.where((m) => m.isUnread).toList();
    
    print('You have ${unread.length} unread emails');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('My Screen')),
      body: Column(
        children: [
          ElevatedButton(
            onPressed: sendWelcomeEmail,
            child: Text('Send Welcome Email'),
          ),
          ElevatedButton(
            onPressed: checkUnreadEmails,
            child: Text('Check Unread Emails'),
          ),
        ],
      ),
    );
  }
}
```

### Example 2: Search User's Emails

```dart
Future<void> searchForReceipts() async {
  final gmailService = GmailService();
  
  // Initialize
  await gmailService.initialize();
  
  // Search for receipts
  final results = await gmailService.searchEmails('receipt');
  
  print('Found ${results.length} receipts');
  
  for (var email in results) {
    print('From: ${email.from}');
    print('Subject: ${email.subject}');
    print('Date: ${email.date}');
  }
}
```

### Example 3: Send Email with Attachments (Future Enhancement)

```dart
// This is how you COULD extend it in the future
Future<void> sendWithAttachment() async {
  final gmailService = GmailService();
  await gmailService.initialize();
  
  // Current version doesn't support attachments yet,
  // but you can extend GmailService to add this
  await gmailService.sendEmail(
    to: 'friend@example.com',
    subject: 'Check this out!',
    body: 'See attached file',
    // attachments: [file], // Add this feature later
  );
}
```

---

## 🔑 Available Gmail Methods

Your `GmailService` class provides these methods:

### 1. `initialize()`
**Purpose:** Sign in user and get Gmail access  
**Returns:** `bool` (true if successful)  
**When to use:** Before any other Gmail operation

```dart
final initialized = await _gmailService.initialize();
if (initialized) {
  // Ready to use Gmail
}
```

### 2. `sendEmail()`
**Purpose:** Send an email from user's account  
**Parameters:**
- `to` (required): Recipient email
- `subject` (required): Email subject
- `body` (required): Email body (supports HTML)
- `cc` (optional): CC recipients list
- `bcc` (optional): BCC recipients list

**Returns:** `bool` (true if sent successfully)

```dart
final success = await _gmailService.sendEmail(
  to: 'user@example.com',
  subject: 'Hello',
  body: 'This is a test email',
  cc: ['cc@example.com'],
  bcc: ['bcc@example.com'],
);
```

### 3. `getInboxMessages()`
**Purpose:** Fetch inbox emails  
**Parameters:**
- `maxResults` (optional): Number of emails to fetch (default: 10)

**Returns:** `List<GmailMessage>`

```dart
final messages = await _gmailService.getInboxMessages(maxResults: 20);
for (var msg in messages) {
  print('${msg.from}: ${msg.subject}');
}
```

### 4. `searchEmails()`
**Purpose:** Search user's emails  
**Parameters:**
- `query` (required): Search query (e.g., "from:john" or "subject:invoice")
- `maxResults` (optional): Number of results (default: 10)

**Returns:** `List<GmailMessage>`

```dart
final results = await _gmailService.searchEmails('invoice', maxResults: 50);
```

### 5. `signOut()`
**Purpose:** Sign out user from Gmail  
**Returns:** `void`

```dart
await _gmailService.signOut();
```

### 6. `currentUserEmail`
**Purpose:** Get signed-in user's email  
**Returns:** `String?`

```dart
final email = _gmailService.currentUserEmail;
print('Signed in as: $email');
```

### 7. `isSignedIn`
**Purpose:** Check if user is signed in  
**Returns:** `bool`

```dart
if (_gmailService.isSignedIn) {
  // User is authenticated
}
```

---

## 📊 GmailMessage Object

When you fetch emails, you get `GmailMessage` objects with these properties:

```dart
class GmailMessage {
  String id;              // Unique message ID
  String threadId;        // Thread ID (for conversations)
  String from;            // Sender email
  String subject;         // Email subject
  String snippet;         // Preview text (first 100 chars)
  DateTime date;          // When email was received
  bool isUnread;          // Unread status
}
```

**Example usage:**

```dart
final messages = await _gmailService.getInboxMessages();
for (var msg in messages) {
  print('━━━━━━━━━━━━━━━━━━━━━━');
  print('ID: ${msg.id}');
  print('From: ${msg.from}');
  print('Subject: ${msg.subject}');
  print('Preview: ${msg.snippet}');
  print('Date: ${msg.date}');
  print('Unread: ${msg.isUnread}');
}
```

---

## 🎨 UI Components (Already in Your App)

### Tools Tab UI Structure

```dart
// In organized_ai_chat_screen.dart

TabBarView(
  controller: _tabController,
  children: [
    _buildChatTab(),
    _buildMemoryTab(),
    _buildToolsTab(),    // ← Gmail is here
    _buildSettingsTab(),
  ],
)

Widget _buildToolsTab() {
  return SingleChildScrollView(
    child: Padding(
      child: Column(
        children: [
          // Gmail Section
          _buildToolCard(
            icon: Icons.email,
            title: 'Gmail',
            description: 'Manage your emails',
            actions: [
              ElevatedButton.icon(
                icon: Icon(Icons.inbox),
                label: Text('View Inbox'),
                onPressed: _loadGmailInbox,  // ← Calls Gmail
              ),
              ElevatedButton.icon(
                icon: Icon(Icons.edit),
                label: Text('Compose'),
                onPressed: _composeEmail,    // ← Calls Gmail
              ),
            ],
          ),
          
          // Other tools...
        ],
      ),
    ),
  );
}
```

---

## 🚀 How to Test Gmail Functionality

### Test 1: Sign In
1. Open your app
2. Go to AI Chat → Tools tab
3. Tap "View Inbox"
4. Google OAuth screen should appear
5. Approve permissions
6. You should see "Signed in as: your-email@gmail.com"

### Test 2: View Inbox
1. After signing in, tap "View Inbox" again
2. Your recent emails should load
3. Should see: "Loaded 20 emails"

### Test 3: Send Email
1. Tap "Compose Email"
2. Fill in the form:
   - To: your-test-email@gmail.com
   - Subject: Test from FLAIRE
   - Body: This is a test email
3. Tap "Send"
4. Should see: "Email sent successfully!"
5. Check recipient's inbox to confirm

---

## 🔍 Where to Find Gmail Code

```
FLAIRE/
├── lib/
│   ├── services/
│   │   └── gmail_service.dart              ← Main Gmail logic
│   │
│   └── screens/
│       └── ai/
│           └── organized_ai_chat_screen.dart  ← Where it's called
│
├── android/
│   └── app/
│       └── google-services.json            ← Android OAuth config
│
└── ios/
    └── Runner/
        └── GoogleService-Info.plist        ← iOS OAuth config (add this)
```

---

## 🆘 Troubleshooting

### Issue: "Please sign in to Gmail" keeps appearing
**Cause:** OAuth not configured or user denied permissions  
**Fix:**
1. Ensure `google-services.json` is in `android/app/`
2. Ensure Gmail API is enabled in Google Cloud Console
3. Check OAuth consent screen is configured

### Issue: "Failed to load inbox"
**Cause:** Gmail API not enabled or scopes not approved  
**Fix:**
1. Enable Gmail API in Google Cloud Console
2. Add required scopes to OAuth consent screen
3. Re-authenticate (sign out and sign in again)

### Issue: Emails not sending
**Cause:** Missing `gmail.send` scope or API error  
**Fix:**
1. Check `gmail.send` scope is in OAuth consent screen
2. Verify email format is correct
3. Check logs for specific error message

---

## 🎯 Summary

**Q: How will Gmail function be called?**

**A:** Gmail is already integrated! It works like this:

1. **Location:** AI Chat screen → Tools tab
2. **Methods Available:**
   - View Inbox (reads emails)
   - Compose Email (sends emails)
   - Search Emails (finds emails)
3. **Authentication:** Automatic via Google Sign-In
4. **Usage:** Just tap buttons in the Tools tab!

**Your app is ready to use Gmail once you:**
- ✅ Complete OAuth setup in Google Cloud Console
- ✅ Download config files to correct locations
- ✅ Test on device

**No code changes needed** - it's already implemented! 🎉

---

**Need help with anything else?** Let me know!

*Last updated: October 22, 2025*
