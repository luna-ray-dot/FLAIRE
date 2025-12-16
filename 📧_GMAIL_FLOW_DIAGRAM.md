# 📧 Gmail Integration - Visual Flow Diagram

## 🔄 Complete Email Flow (Step-by-Step)

```
┌─────────────────────────────────────────────────────────────────┐
│                     USER INTERACTION                             │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
            User types: "send email to john@example.com"
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                  AI TUTOR DETECTION                              │
│  _handleSpecialFeatures() checks for:                           │
│  • "send email"                                                  │
│  • "compose email"                                               │
│  • "email to"                                                    │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
                    ✅ Email intent detected
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                   COMPOSE DIALOG OPENS                           │
│                                                                  │
│  ┌────────────────────────────────────────────────┐            │
│  │  📧  Compose Email                             │            │
│  ├────────────────────────────────────────────────┤            │
│  │                                                 │            │
│  │  To: john@example.com ───────────────────┐    │            │
│  │  Subject: Meeting Tomorrow ───────────┐  │    │            │
│  │  Message: Hi John,                    │  │    │            │
│  │           Let's meet at 3pm...        │  │    │            │
│  │                                        │  │    │            │
│  ├────────────────────────────────────────┼──┼────┤            │
│  │              [Cancel]    [Send 📤] ◄───┘  │    │            │
│  └────────────────────────────────────────────────┘            │
│                                                  │              │
└──────────────────────────────────────────────────┼──────────────┘
                                                   │
                              User clicks "Send"   │
                                                   ▼
┌─────────────────────────────────────────────────────────────────┐
│                FIRST-TIME AUTHENTICATION?                        │
│                                                                  │
│  if (!_gmailService.isSignedIn) {                               │
│     ↓ Yes, first time                                           │
│  }                                                               │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
                    🔐 GOOGLE OAUTH2 FLOW
                              │
        ┌─────────────────────┴─────────────────────┐
        │                                           │
        ▼                                           ▼
   FIRST TIME                              ALREADY SIGNED IN
        │                                           │
        ▼                                           │
┌───────────────────┐                              │
│ Google Sign-In    │                              │
│ Popup Appears     │                              │
└───────┬───────────┘                              │
        │                                           │
        ▼                                           │
┌───────────────────┐                              │
│ User Selects      │                              │
│ Google Account    │                              │
└───────┬───────────┘                              │
        │                                           │
        ▼                                           │
┌───────────────────┐                              │
│ Permission Screen │                              │
│ Shows:            │                              │
│ • Send email      │                              │
│ • Read email      │                              │
│ • Compose drafts  │                              │
└───────┬───────────┘                              │
        │                                           │
        ▼                                           │
┌───────────────────┐                              │
│ User Clicks       │                              │
│ "Allow" Button    │                              │
└───────┬───────────┘                              │
        │                                           │
        ▼                                           │
┌───────────────────┐                              │
│ OAuth2 Token      │                              │
│ Received &        │                              │
│ Stored            │                              │
└───────┬───────────┘                              │
        │                                           │
        └───────────────────┬───────────────────────┘
                            │
                            ▼
              ✅ Authentication Complete
                            │
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│                   CHAT STATUS UPDATE                             │
│                                                                  │
│  💬 Chat Message Appears:                                       │
│  "📧 Sending email to john@example.com..."                      │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│                EMAIL FORMATTING (RFC 2822)                       │
│                                                                  │
│  String _createEmailMessage() {                                 │
│    To: john@example.com                                         │
│    Subject: Meeting Tomorrow                                    │
│    Content-Type: text/html; charset=utf-8                       │
│                                                                  │
│    Hi John,                                                     │
│    Let's meet at 3pm...                                         │
│  }                                                               │
└─────────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│                   BASE64URL ENCODING                             │
│                                                                  │
│  Plain Text:                                                     │
│  "To: john@example.com..."                                      │
│                                                                  │
│  Encoded:                                                        │
│  "VG89am9obkBleGFtcGxlLmNvbQpTdWJqZWN0OiBNZWV0aW5n..."          │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│                GMAIL API REQUEST                                 │
│                                                                  │
│  POST https://gmail.googleapis.com/gmail/v1/users/me/messages/send│
│                                                                  │
│  Headers:                                                        │
│  {                                                               │
│    "Authorization": "Bearer ya29.a0AfH6SM...",                  │
│    "Content-Type": "application/json"                           │
│  }                                                               │
│                                                                  │
│  Body:                                                           │
│  {                                                               │
│    "raw": "VG89am9obkBleGFtcGxlLmNvbQpTdWJq..."                 │
│  }                                                               │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│                   GMAIL SERVERS                                  │
│                                                                  │
│  1. Validates OAuth2 token                                      │
│  2. Decodes base64url email                                     │
│  3. Validates email format                                      │
│  4. Sends email to recipient                                    │
│  5. Adds to your "Sent" folder                                  │
│  6. Returns response                                             │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
                            │
                            ▼
                    📤 Email Delivered!
                            │
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│                 SUCCESS CONFIRMATION                             │
│                                                                  │
│  Chat Message:                                                   │
│  ✅ Email sent successfully to john@example.com!                │
│                                                                  │
│  Subject: Meeting Tomorrow                                       │
│                                                                  │
│  Snackbar:                                                       │
│  ✅ Email sent successfully!                                    │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
                            │
                            ▼
                      🎉 DONE!
```

---

## 🔐 OAuth2 Authentication Flow (Detailed)

```
                        FIRST TIME ONLY
                              │
                              ▼
         ┌────────────────────────────────────────┐
         │  GmailService.initialize() called      │
         └───────────────┬────────────────────────┘
                         │
                         ▼
         ┌────────────────────────────────────────┐
         │  GoogleSignIn.authenticate()           │
         │  with scopes:                          │
         │  • email                               │
         │  • gmail.send                          │
         │  • gmail.readonly                      │
         │  • gmail.compose                       │
         └───────────────┬────────────────────────┘
                         │
                         ▼
         ┌────────────────────────────────────────┐
         │  Browser Opens or Native Dialog        │
         └───────────────┬────────────────────────┘
                         │
                         ▼
         ┌────────────────────────────────────────┐
         │  Google Account Selection              │
         │  [Choose your Google account]          │
         └───────────────┬────────────────────────┘
                         │
                         ▼
         ┌────────────────────────────────────────┐
         │  Permission Consent Screen             │
         │                                        │
         │  FLAIRE wants to:                      │
         │  ✓ Send emails on your behalf         │
         │  ✓ View your email messages           │
         │  ✓ Manage email drafts                │
         │                                        │
         │     [Cancel]        [Allow]            │
         └───────────────┬────────────────────────┘
                         │
                         ▼
         ┌────────────────────────────────────────┐
         │  Google OAuth2 Server                  │
         │  1. Validates your credentials         │
         │  2. Checks app permissions             │
         │  3. Generates access token             │
         │  4. Generates refresh token            │
         └───────────────┬────────────────────────┘
                         │
                         ▼
         ┌────────────────────────────────────────┐
         │  Tokens Returned to App                │
         │                                        │
         │  Access Token (1 hour validity):       │
         │  "ya29.a0AfH6SMB..."                   │
         │                                        │
         │  Refresh Token (long-term):            │
         │  "1//0gHGH8..."                        │
         └───────────────┬────────────────────────┘
                         │
                         ▼
         ┌────────────────────────────────────────┐
         │  Tokens Stored in App                  │
         │  _authHeaders = {                      │
         │    'Authorization':                    │
         │      'Bearer ya29.a0AfH6SMB...'        │
         │  }                                     │
         └───────────────┬────────────────────────┘
                         │
                         ▼
              ✅ Authentication Complete!
                         │
                         ▼
         ┌────────────────────────────────────────┐
         │  Future API Calls Use This Token      │
         │  No re-authentication needed!          │
         └────────────────────────────────────────┘
```

---

## 📱 Platform-Specific Flows

### Android Flow
```
User Action
    │
    ▼
Google Play Services
    │
    ▼
Native Sign-In Dialog
    │
    ▼
Account Picker
    │
    ▼
Permission Screen
    │
    ▼
Tokens Returned
    │
    ▼
Email Sent
```

### iOS Flow
```
User Action
    │
    ▼
Google Sign-In SDK
    │
    ▼
Safari Web View
    │
    ▼
Google Account Login
    │
    ▼
Permission Screen
    │
    ▼
Tokens Returned
    │
    ▼
Email Sent
```

### Web Flow
```
User Action
    │
    ▼
OAuth2 Popup Window
    │
    ▼
Google Login Page
    │
    ▼
Account Selection
    │
    ▼
Permission Consent
    │
    ▼
Redirect to App
    │
    ▼
Tokens Extracted
    │
    ▼
Email Sent
```

---

## 🔄 Token Refresh Flow

```
Access Token Expires (after 1 hour)
    │
    ▼
App Attempts API Call
    │
    ▼
Gmail API Returns 401 Unauthorized
    │
    ▼
App Uses Refresh Token
    │
    ▼
POST https://oauth2.googleapis.com/token
    │
    ▼
New Access Token Received
    │
    ▼
Retry API Call with New Token
    │
    ▼
Success! No User Interaction Needed
```

---

## 🎯 Error Handling Flow

```
User Clicks Send
    │
    ▼
Validate Fields
    │
    ├─→ Empty Fields? ──→ ❌ Show Error: "Fill all fields"
    │
    ├─→ Invalid Email? ──→ ❌ Show Error: "Invalid email address"
    │
    ▼
Initialize Gmail Service
    │
    ├─→ Auth Failed? ──→ ❌ Show Error: "Authentication failed"
    │
    ▼
Send Email
    │
    ├─→ Network Error? ──→ ❌ Show Error: "No internet connection"
    │
    ├─→ API Error? ──→ ❌ Show Error: "Gmail API error"
    │
    ▼
✅ Success!
```

---

## 📊 Data Flow Diagram

```
┌──────────────┐
│   User UI    │
│  (Dialog)    │
└──────┬───────┘
       │ To, Subject, Body
       ▼
┌──────────────────────┐
│  AI Chat Screen      │
│  _sendGmailEmail()   │
└──────┬───────────────┘
       │ Email Data
       ▼
┌──────────────────────┐
│  Gmail Service       │
│  sendEmail()         │
└──────┬───────────────┘
       │ OAuth2 Token + Formatted Email
       ▼
┌──────────────────────┐
│  Gmail API           │
│  (Google Servers)    │
└──────┬───────────────┘
       │ Delivery Status
       ▼
┌──────────────────────┐
│  Recipient's Inbox   │
│  📧 Email Delivered  │
└──────────────────────┘
```

---

## 🔐 Security Layers

```
┌─────────────────────────────────────────────────────────┐
│  Layer 1: OAuth2 Authentication                         │
│  • Industry standard                                     │
│  • No password exposure                                  │
│  • Token-based access                                    │
└─────────────────────────────────────────────────────────┘
                        │
                        ▼
┌─────────────────────────────────────────────────────────┐
│  Layer 2: HTTPS Encryption                              │
│  • All API calls encrypted                               │
│  • TLS 1.2+ required                                     │
│  • Certificate validation                                │
└─────────────────────────────────────────────────────────┘
                        │
                        ▼
┌─────────────────────────────────────────────────────────┐
│  Layer 3: Scoped Permissions                            │
│  • Only requested permissions granted                    │
│  • User explicitly approves                              │
│  • Revokable anytime                                     │
└─────────────────────────────────────────────────────────┘
                        │
                        ▼
┌─────────────────────────────────────────────────────────┐
│  Layer 4: Token Expiry                                  │
│  • Access tokens expire in 1 hour                       │
│  • Refresh tokens can be revoked                        │
│  • Automatic re-authentication                          │
└─────────────────────────────────────────────────────────┘
                        │
                        ▼
              ✅ Secure Email Sending
```

---

## 🎉 Summary Flow (Simple Version)

```
1. Say "send email"
         ↓
2. Fill out dialog
         ↓
3. Click Send
         ↓
4. Sign in (first time only)
         ↓
5. Email sent!
         ↓
6. Success message
         ↓
7. Email appears in recipient's inbox
```

---

## 💡 Quick Tips

### Fastest Way to Send Email
```
1. Say: "send email"
2. Fill: To, Subject, Message
3. Click: Send
4. Done! (2 seconds after first sign-in)
```

### Email Yourself Study Notes
```
1. Talk with AI about topic
2. Say: "email this to myself"
3. Dialog opens with conversation
4. Click Send
5. Check your email!
```

### Email with Pre-filled Content
```
1. Have conversation with AI
2. Say: "email this to professor@uni.edu"
3. Dialog opens with all text
4. Add subject
5. Send!
```

---

**🚀 Now you understand exactly how Gmail integration works!**

**Any questions? Just ask: "how does email work?" in the AI Tutor! 📧✨**
