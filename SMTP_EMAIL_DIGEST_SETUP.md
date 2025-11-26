# 📧 SMTP Email Digest Configuration Guide

## Overview
The Email Digest Service now uses environment variables for all SMTP configuration. This makes it easy to switch between different email providers and keeps sensitive credentials secure.

## ✅ Changes Made

### 1. Environment Variables Added to `.env.example`
All SMTP configuration is now in environment variables:
- `SMTP_HOST` - SMTP server hostname
- `SMTP_PORT` - SMTP server port
- `SMTP_SENDER_EMAIL` - Email address to send from
- `SMTP_SENDER_PASSWORD` - SMTP password/app-specific password
- `SMTP_SENDER_NAME` - Display name for sender

### 2. Service Updated
The `EmailDigestService` now:
- Reads configuration from environment variables via `flutter_dotenv`
- Uses flexible SMTP configuration (works with any provider, not just Gmail)
- Provides sensible defaults if variables aren't set
- Uses STARTTLS for secure connections

## 🚀 Setup Instructions

### Step 1: Create Your Environment File
```bash
# Copy the example file
cp .env.example .env.development
```

### Step 2: Configure SMTP Settings

#### Option A: Gmail (Recommended for Testing)
1. Enable 2-factor authentication on your Google account
2. Generate an app-specific password:
   - Go to: https://myaccount.google.com/apppasswords
   - Create a new app password
3. Update `.env.development`:
```bash
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_SENDER_EMAIL=your-email@gmail.com
SMTP_SENDER_PASSWORD=your-16-character-app-password
SMTP_SENDER_NAME=FLAIRE Marketplace
```

#### Option B: Outlook/Office 365
```bash
SMTP_HOST=smtp-mail.outlook.com
SMTP_PORT=587
SMTP_SENDER_EMAIL=your-email@outlook.com
SMTP_SENDER_PASSWORD=your-password
SMTP_SENDER_NAME=FLAIRE Marketplace
```

#### Option C: Yahoo Mail
```bash
SMTP_HOST=smtp.mail.yahoo.com
SMTP_PORT=587
SMTP_SENDER_EMAIL=your-email@yahoo.com
SMTP_SENDER_PASSWORD=your-app-password
SMTP_SENDER_NAME=FLAIRE Marketplace
```

#### Option D: Custom SMTP Server
```bash
SMTP_HOST=your-smtp-server.com
SMTP_PORT=587
SMTP_SENDER_EMAIL=noreply@yourdomain.com
SMTP_SENDER_PASSWORD=your-password
SMTP_SENDER_NAME=FLAIRE Marketplace
```

### Step 3: Install Dependencies
Make sure the `mailer` package is installed:
```bash
flutter pub add mailer
```

### Step 4: Load Environment Variables
Ensure your `main.dart` loads the environment file:
```dart
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load environment variables
  await dotenv.load(fileName: ".env.development");
  
  runApp(MyApp());
}
```

## 🔒 Security Best Practices

### ✅ DO:
- Use app-specific passwords (never your main account password)
- Keep `.env.development` and `.env.production` in `.gitignore`
- Use different credentials for development vs production
- Rotate passwords regularly
- Use a dedicated email account for sending (e.g., noreply@flaire.app)

### ❌ DON'T:
- Never commit environment files with real credentials to Git
- Never hardcode credentials in source code
- Never use your personal email password
- Never share credentials in plain text

## 🧪 Testing Email Digests

### Test Daily Digest
```dart
await EmailDigestService().sendDailyDigest(
  userId: 'test-user-id',
  userEmail: 'test@example.com',
  userName: 'Test User',
);
```

### Test Weekly Creator Summary
```dart
await EmailDigestService().sendWeeklyCreatorSummary(
  creatorId: 'test-creator-id',
  creatorEmail: 'creator@example.com',
  creatorName: 'Test Creator',
);
```

### Test Monthly Trending Digest
```dart
await EmailDigestService().sendMonthlyTrendingDigest(
  userId: 'test-user-id',
  userEmail: 'test@example.com',
  userName: 'Test User',
);
```

## 🐛 Troubleshooting

### "Authentication failed"
- Verify your email and password are correct
- For Gmail, make sure you're using an app-specific password
- Check that 2FA is enabled (required for Gmail app passwords)

### "Connection timeout"
- Verify SMTP_HOST and SMTP_PORT are correct
- Check your firewall settings
- Try a different SMTP port (25, 465, 587, or 2525)

### "Could not send email"
- Check your internet connection
- Verify the sender email is valid
- Check SMTP server daily sending limits

### "Environment variable not found"
- Make sure `.env.development` exists
- Verify `dotenv.load()` is called in `main.dart`
- Check the variable names match exactly (case-sensitive)

## 📊 Email Features

### Daily Digest
- Sent to users who have daily digests enabled
- Includes notifications from the last 24 hours
- Groups notifications by type
- Empty notification check (won't send if no notifications)

### Weekly Creator Summary
- Sent to content creators
- Shows sales, revenue, and unique buyers
- Calculates creator earnings (70% split)
- Sent even if no sales (motivational message)

### Monthly Trending Digest
- Shows top 10 trending items
- Sent to all users with monthly digests enabled
- Includes unlock counts, prices, and quality scores

## 🎨 Customizing Email Templates

Email templates are in the service file. To customize:
1. Edit HTML in `_generateDailyDigestHTML()`
2. Edit HTML in `_generateWeeklySummaryHTML()`
3. Edit HTML in `_generateMonthlyTrendingHTML()`

Templates use inline CSS for email client compatibility.

## 🔗 Related Files
- Service: `lib/services/marketplace/email_digest_service.dart`
- Environment Config: `lib/config/environment_config.dart`
- Environment Example: `.env.example`

## 📝 Notes
- SMTP uses STARTTLS (port 587) for secure connections
- All email preferences are stored in Firestore
- Digest sending is recorded in Firestore for tracking
- Service uses singleton pattern for efficiency

## 🎉 Benefits of Environment Variables
- ✅ **Security**: No hardcoded credentials in code
- ✅ **Flexibility**: Easy to switch email providers
- ✅ **Environment-specific**: Different settings for dev/staging/prod
- ✅ **Team-friendly**: Each developer can use their own SMTP settings
- ✅ **Version control safe**: Credentials never committed to Git
