# Email Invitation System - Setup Guide

## Overview

The observer invitation email system uses a Firestore-based mail queue pattern that integrates with Firebase Cloud Functions or Firebase Extensions to send emails.

## Architecture

```
User Action → Firestore `mail` Collection → Cloud Function/Extension → Email Sent
```

### Data Flow

1. **User triggers invitation** (`sendObserverInvitation()`)
2. **Invitation created** in `observer_invitations` collection
3. **Email task created** in `mail` collection
4. **Cloud Function monitors** `mail` collection
5. **Email sent** via SMTP provider
6. **Status updated** in `mail` document

---

## Option 1: Firebase Extensions (Recommended)

### Extension: Trigger Email

**Setup Steps:**

1. **Install Extension**
   ```bash
   firebase ext:install firestore-send-email
   ```

2. **Configure Extension**
   - **SMTP Connection URI:** `smtps://username:password@smtp.gmail.com:465`
   - **Email documents collection:** `mail`
   - **Default FROM address:** `noreply@yourapp.com`
   - **Default REPLY-TO address:** `support@yourapp.com`

3. **Email Providers Options:**
   - Gmail (for testing)
   - SendGrid (recommended for production)
   - Mailgun
   - AWS SES
   - Custom SMTP

4. **Security Rules**
   ```javascript
   // firestore.rules
   match /mail/{mailId} {
     allow read: if false; // Users shouldn't read mail queue
     allow create: if request.auth != null; // Only authenticated users
     allow update, delete: if false; // Only Cloud Functions
   }
   ```

### SendGrid Setup (Production)

1. **Create SendGrid Account**
   - Visit: https://sendgrid.com/
   - Create API key

2. **Configure Extension**
   ```bash
   SMTP_CONNECTION_URI=smtps://apikey:<YOUR_API_KEY>@smtp.sendgrid.net:465
   DEFAULT_FROM=noreply@flaire.app
   ```

3. **Verify Domain**
   - Add SendGrid DNS records
   - Verify sender identity

---

## Option 2: Custom Cloud Function

### Function Implementation

```typescript
// functions/src/index.ts
import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import * as nodemailer from 'nodemailer';

admin.initializeApp();

// Configure email transport
const transporter = nodemailer.createTransport({
  host: 'smtp.gmail.com',
  port: 465,
  secure: true,
  auth: {
    user: functions.config().email.user,
    pass: functions.config().email.password,
  },
});

// Send email on new mail document
export const sendMail = functions.firestore
  .document('mail/{mailId}')
  .onCreate(async (snap, context) => {
    const mailData = snap.data();
    const mailId = context.params.mailId;

    try {
      // Send email
      const info = await transporter.sendMail({
        from: mailData.from || 'FLAIRE <noreply@flaire.app>',
        to: mailData.to,
        subject: mailData.message.subject,
        text: mailData.message.text,
        html: mailData.message.html,
      });

      console.log('Email sent:', info.messageId);

      // Update document with delivery status
      await snap.ref.update({
        'delivery.state': 'SUCCESS',
        'delivery.info': info,
        'delivery.endTime': admin.firestore.FieldValue.serverTimestamp(),
      });
    } catch (error) {
      console.error('Error sending email:', error);

      // Update document with error
      await snap.ref.update({
        'delivery.state': 'ERROR',
        'delivery.error': error.message,
        'delivery.endTime': admin.firestore.FieldValue.serverTimestamp(),
      });
    }
  });
```

### Deploy Function

```bash
# Set configuration
firebase functions:config:set email.user="your-email@gmail.com"
firebase functions:config:set email.password="your-app-password"

# Deploy
firebase deploy --only functions
```

---

## Email Document Structure

### Created by App

```javascript
{
  to: ['observer@example.com'],
  message: {
    subject: 'You\'ve been invited to observe...',
    text: 'Plain text version...',
    html: '<div>HTML version...</div>'
  },
  template: {
    name: 'observer_invitation',
    data: {
      invitationId: 'abc123',
      studentName: 'John Doe',
      role: 'parent'
    }
  },
  createdAt: Timestamp
}
```

### Updated by Cloud Function

```javascript
{
  // ... original fields
  delivery: {
    state: 'SUCCESS', // or 'ERROR', 'PENDING'
    info: { /* nodemailer response */ },
    startTime: Timestamp,
    endTime: Timestamp,
    error: 'Error message if failed'
  }
}
```

---

## Email Template Customization

### HTML Template Variables

The current implementation uses inline templates, but you can extend it with Handlebars or EJS:

```html
<!-- templates/observer_invitation.html -->
<div style="font-family: Arial, sans-serif; max-width: 600px;">
  <h2 style="color: #6366f1;">You've Been Invited!</h2>
  
  <p>Hello!</p>
  
  <p>You have been invited as a <strong>{{role}}</strong> to observe 
     <strong>{{studentName}}'s</strong> progress.</p>
  
  <div style="background: #f3f4f6; padding: 15px; border-radius: 8px;">
    <p><strong>Invitation Code:</strong></p>
    <p style="font-size: 24px; color: #6366f1;">{{invitationId}}</p>
  </div>
  
  <a href="https://flaire.app/accept?code={{invitationId}}" 
     style="background: #6366f1; color: white; padding: 12px 24px; 
            text-decoration: none; border-radius: 8px; display: inline-block;">
    Accept Invitation
  </a>
</div>
```

### Advanced Function with Templates

```typescript
import * as handlebars from 'handlebars';
import * as fs from 'fs';

// Load template
const templateSource = fs.readFileSync('templates/observer_invitation.html', 'utf8');
const template = handlebars.compile(templateSource);

// Render with data
const html = template({
  invitationId: mailData.template.data.invitationId,
  studentName: mailData.template.data.studentName,
  role: mailData.template.data.role,
});

// Send email with rendered template
await transporter.sendMail({
  // ...
  html: html,
});
```

---

## Testing

### Local Testing with Firebase Emulator

```bash
# Start emulators
firebase emulators:start

# Test function locally
curl -X POST http://localhost:5001/YOUR_PROJECT/us-central1/sendMail \
  -H "Content-Type: application/json" \
  -d '{
    "data": {
      "to": ["test@example.com"],
      "message": {
        "subject": "Test Email",
        "text": "This is a test"
      }
    }
  }'
```

### Manual Testing in App

```dart
// Test email sending
await _firestore.collection('mail').add({
  'to': ['your-test-email@example.com'],
  'message': {
    'subject': 'Test Invitation',
    'text': 'Testing email system',
    'html': '<p>Testing email system</p>',
  },
  'createdAt': FieldValue.serverTimestamp(),
});
```

---

## Monitoring & Logging

### Firebase Console

1. **Firestore Console** → `mail` collection
   - Check document creation
   - Verify delivery status updates

2. **Functions Console** → Logs
   - View function execution logs
   - Check for errors

3. **Extensions Console** (if using extension)
   - View extension activity
   - Check email delivery reports

### Cloud Logging Query

```sql
resource.type="cloud_function"
resource.labels.function_name="sendMail"
severity>=ERROR
```

---

## Security Best Practices

### 1. Rate Limiting

```typescript
// Implement rate limiting
const rateLimit = 10; // emails per hour per user
const userEmails = await admin.firestore()
  .collection('mail')
  .where('createdBy', '==', userId)
  .where('createdAt', '>', oneHourAgo)
  .count()
  .get();

if (userEmails.data().count >= rateLimit) {
  throw new Error('Rate limit exceeded');
}
```

### 2. Email Validation

```dart
bool isValidEmail(String email) {
  return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
}

// In sendObserverInvitation
if (!isValidEmail(observerEmail)) {
  throw Exception('Invalid email address');
}
```

### 3. Firestore Security Rules

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Mail collection
    match /mail/{mailId} {
      allow read: if false;
      allow create: if request.auth != null 
                   && request.resource.data.to is list
                   && request.resource.data.to.size() <= 5
                   && request.resource.data.message is map;
      allow update, delete: if false;
    }
    
    // Observer invitations
    match /observer_invitations/{invitationId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null 
                   && request.resource.data.studentId == request.auth.uid;
      allow update: if request.auth != null;
    }
  }
}
```

---

## Troubleshooting

### Common Issues

#### 1. Emails Not Sending

**Check:**
- Cloud Function deployed correctly
- SMTP credentials configured
- Firestore security rules allow creation
- `mail` collection documents created
- Function logs for errors

**Solution:**
```bash
firebase functions:log --only sendMail
```

#### 2. Gmail Blocking Emails

**Issue:** Gmail security blocking less secure apps

**Solution:**
- Use App Password instead of regular password
- Enable 2FA on Gmail account
- Generate App Password in Google Account settings
- Use App Password in SMTP config

#### 3. Rate Limiting

**Issue:** Too many emails sent

**Solution:**
- Implement rate limiting in app
- Use SendGrid (50k emails/month free)
- Cache invitation status

#### 4. Delivery Delays

**Issue:** Emails arrive slowly

**Solution:**
- Check Cloud Function cold start times
- Use dedicated SMTP service
- Monitor Firestore latency

---

## Production Checklist

### Before Launch

- [ ] SMTP credentials secured (not in code)
- [ ] Email templates tested on multiple clients
- [ ] Firestore security rules deployed
- [ ] Rate limiting implemented
- [ ] Error handling comprehensive
- [ ] Monitoring alerts configured
- [ ] Backup email provider configured
- [ ] Domain verified for sending
- [ ] SPF/DKIM records configured
- [ ] Unsubscribe mechanism implemented
- [ ] Email logging/audit trail
- [ ] Cost monitoring enabled

### Recommended Services

**Development:**
- Gmail (free, 500/day limit)
- Mailtrap (testing)

**Production:**
- SendGrid (50k/month free)
- Mailgun (5k/month free)
- AWS SES (62k/month free)

---

## Cost Estimates

### Firebase Extensions
- **Free tier:** Included in Firebase functions
- **Paid:** $0.40 per million function invocations

### SendGrid
- **Free:** 50,000 emails/month
- **Essentials:** $19.95/month (50k-100k)
- **Pro:** $89.95/month (100k-1.5M)

### Mailgun
- **Free:** 5,000 emails/month
- **Foundation:** $35/month (50k)
- **Growth:** $80/month (100k)

### AWS SES
- **Free:** 62,000 emails/month (if using EC2)
- **Paid:** $0.10 per 1,000 emails

---

## Support Resources

### Documentation
- [Firebase Extensions](https://extensions.dev/extensions/firebase/firestore-send-email)
- [Nodemailer](https://nodemailer.com/)
- [SendGrid API](https://docs.sendgrid.com/)
- [Cloud Functions](https://firebase.google.com/docs/functions)

### Example Repositories
- [firebase-functions-email](https://github.com/firebase/extensions/tree/master/firestore-send-email)
- [nodemailer-examples](https://github.com/nodemailer/nodemailer/tree/master/examples)

---

## Summary

The email invitation system is production-ready and flexible:

✅ **Firestore-based queue** for reliable delivery  
✅ **Multiple provider options** (Extensions, Custom Functions)  
✅ **Professional HTML templates** with responsive design  
✅ **Comprehensive error handling** and logging  
✅ **Security best practices** implemented  
✅ **Scalable architecture** for high-volume sending  

Choose Firebase Extensions for quick setup or Custom Functions for full control.
