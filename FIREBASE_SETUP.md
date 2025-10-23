# 🔥 Firebase Setup Guide for Flaire AI Study Platform

This guide will help you set up Firebase for the Flaire AI Study Platform with all required services and configurations.

## 📋 Prerequisites

1. **Firebase CLI**: Install Firebase CLI globally
   ```bash
   npm install -g firebase-tools
   ```

2. **Google Cloud CLI**: Install Google Cloud CLI
   ```bash
   # Follow instructions at: https://cloud.google.com/sdk/docs/install
   ```

3. **FlutterFire CLI**: Install FlutterFire CLI
   ```bash
   dart pub global activate flutterfire_cli
   ```

## 🚀 Quick Setup

### Option 1: Automated Setup (Recommended)
```bash
# Run the setup script
./scripts/setup_firebase.sh
```

### Option 2: Manual Setup

## 📝 Step-by-Step Manual Setup

### 1. Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Create a project"
3. Enter project name: `flaire-ai-study-platform`
4. Enable Google Analytics (recommended)
5. Choose or create a Google Analytics account

### 2. Enable Required Services

#### Authentication
1. Go to Authentication > Sign-in method
2. Enable the following providers:
   - **Email/Password**
   - **Google** (configure with your OAuth credentials)
   - **Anonymous** (optional, for guest users)

#### Firestore Database
1. Go to Firestore Database
2. Click "Create database"
3. Choose "Start in test mode" (we'll secure it later)
4. Select a location close to your users

#### Cloud Storage
1. Go to Storage
2. Click "Get started"
3. Choose "Start in test mode"
4. Select the same location as Firestore

#### Cloud Functions
1. Go to Functions
2. Click "Get started"
3. Follow the setup instructions

#### Cloud Messaging
1. Go to Cloud Messaging
2. No additional setup required (automatically enabled)

#### Analytics
1. Go to Analytics
2. Analytics is automatically enabled when you create the project

#### Crashlytics
1. Go to Crashlytics
2. Click "Get started"
3. Follow the setup instructions

### 3. Configure Firebase CLI

```bash
# Login to Firebase
firebase login

# Initialize Firebase in your project
firebase init

# Select the following services:
# - Firestore
# - Functions
# - Hosting
# - Storage
# - Emulators

# Choose your project when prompted
```

### 4. Deploy Configuration

```bash
# Deploy Firestore rules
firebase deploy --only firestore:rules

# Deploy Firestore indexes
firebase deploy --only firestore:indexes

# Deploy Storage rules
firebase deploy --only storage

# Deploy Functions
firebase deploy --only functions
```

### 5. Configure Flutter App

```bash
# Generate FlutterFire configuration
flutterfire configure --project=your-project-id

# This will:
# - Update lib/firebase_options.dart
# - Add Firebase to your Flutter app
# - Configure platform-specific settings
```

### 6. Environment Configuration

1. Copy `env.example` to `.env`
2. Update the values with your Firebase configuration:

```env
# Get these values from Firebase Console > Project Settings > General
FIREBASE_API_KEY=your_api_key
FIREBASE_AUTH_DOMAIN=your_project_id.firebaseapp.com
FIREBASE_PROJECT_ID=your_project_id
FIREBASE_STORAGE_BUCKET=your_project_id.appspot.com
FIREBASE_MESSAGING_SENDER_ID=your_sender_id
FIREBASE_APP_ID=your_app_id
FIREBASE_MEASUREMENT_ID=your_measurement_id

# Get from OpenAI Dashboard
OPENAI_API_KEY=your_openai_api_key
```

## 🔒 Security Configuration

### Firestore Security Rules

The project includes comprehensive security rules in `firestore.rules`:

- Users can only access their own data
- Proper authentication checks
- Data validation rules
- Secure access patterns

### Storage Security Rules

Storage rules in `storage.rules` ensure:

- Users can only access their own files
- Proper file type validation
- Size limits and security checks

## 🧪 Testing with Emulators

```bash
# Start Firebase emulators
firebase emulators:start

# This will start:
# - Firestore: http://localhost:8080
# - Authentication: http://localhost:9099
# - Storage: http://localhost:9199
# - Functions: http://localhost:5001
# - UI: http://localhost:4000
```

## 📊 Monitoring and Analytics

### Firebase Analytics
- Automatically tracks user engagement
- Custom events for study sessions, exams, etc.
- User properties for personalization

### Crashlytics
- Automatic crash reporting
- Performance monitoring
- Custom error tracking

### Performance Monitoring
- App startup time
- Network requests
- Custom traces for study sessions

## 🔧 Cloud Functions

The project includes several Cloud Functions:

### AI Functions
- `generateStudyContent`: Generate study materials using ChatGPT
- `generateExamQuestions`: Create exam questions
- `chat`: AI tutor chat functionality

### Notification Functions
- `sendNotification`: Send push notifications
- `onUserCreate`: Welcome new users
- `onStudySessionComplete`: Process completed sessions

### Analytics Functions
- `processAnalytics`: Process user analytics
- Achievement tracking
- Performance monitoring

## 🚀 Deployment

### Development
```bash
# Use emulators for development
firebase emulators:start
```

### Production
```bash
# Deploy everything
firebase deploy

# Deploy specific services
firebase deploy --only firestore:rules
firebase deploy --only functions
firebase deploy --only hosting
```

## 📱 Platform Configuration

### Android
1. Download `google-services.json` from Firebase Console
2. Place it in `android/app/`
3. Update `android/build.gradle` and `android/app/build.gradle`

### iOS
1. Download `GoogleService-Info.plist` from Firebase Console
2. Add it to your iOS project in Xcode
3. Update `ios/Runner/Info.plist`

### Web
1. Configuration is automatically handled by FlutterFire
2. Update `web/index.html` if needed

## 🔍 Troubleshooting

### Common Issues

1. **Authentication not working**
   - Check if Authentication is enabled in Firebase Console
   - Verify API keys in `firebase_options.dart`
   - Check security rules

2. **Firestore permission denied**
   - Review Firestore security rules
   - Ensure user is authenticated
   - Check data structure matches rules

3. **Functions not deploying**
   - Check Node.js version (requires 18+)
   - Verify dependencies in `functions/package.json`
   - Check Firebase CLI version

4. **Storage uploads failing**
   - Review Storage security rules
   - Check file size limits
   - Verify authentication

### Debug Commands

```bash
# Check Firebase CLI version
firebase --version

# List Firebase projects
firebase projects:list

# Check current project
firebase use

# View logs
firebase functions:log

# Test security rules
firebase firestore:rules:test
```

## 📚 Additional Resources

- [Firebase Documentation](https://firebase.google.com/docs)
- [FlutterFire Documentation](https://firebase.flutter.dev/)
- [Firebase Security Rules](https://firebase.google.com/docs/firestore/security/get-started)
- [Cloud Functions Documentation](https://firebase.google.com/docs/functions)

## 🆘 Support

If you encounter issues:

1. Check the troubleshooting section above
2. Review Firebase Console for error messages
3. Check Flutter and Firebase CLI versions
4. Ensure all dependencies are properly installed

## ✅ Verification Checklist

- [ ] Firebase project created
- [ ] Authentication enabled and configured
- [ ] Firestore database created
- [ ] Cloud Storage enabled
- [ ] Cloud Functions deployed
- [ ] Security rules deployed
- [ ] FlutterFire configuration generated
- [ ] Environment variables configured
- [ ] Emulators working
- [ ] App builds and runs successfully

---

**🎉 Congratulations! Your Firebase setup is complete and ready for production use.**