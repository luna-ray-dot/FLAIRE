# Flaire Deployment Guide

This guide covers deploying the Flaire AI-powered study platform to various platforms.

## 📋 Prerequisites

- Flutter SDK 3.0+
- Firebase project configured
- OpenAI API key
- Platform-specific development tools

## 🚀 Quick Start

### 1. Environment Setup

```bash
# Clone repository
git clone https://github.com/yourusername/flaire.git
cd flaire

# Install dependencies
flutter pub get

# Set up environment variables
cp .env.example .env
# Edit .env with your API keys
```

### 2. Firebase Configuration

Follow the [Firebase Setup Guide](FIREBASE_SETUP.md) to configure your Firebase project.

### 3. Build and Deploy

```bash
# Build for your target platform
flutter build web --release
flutter build apk --release
flutter build ios --release
```

## 🌐 Web Deployment

### Firebase Hosting

1. **Install Firebase CLI**
   ```bash
   npm install -g firebase-tools
   firebase login
   ```

2. **Initialize Firebase Hosting**
   ```bash
   firebase init hosting
   # Select your Firebase project
   # Set public directory to build/web
   # Configure as single-page app: Yes
   ```

3. **Deploy**
   ```bash
   flutter build web --release
   firebase deploy
   ```

### Alternative: Netlify

1. **Build the app**
   ```bash
   flutter build web --release
   ```

2. **Deploy to Netlify**
   - Connect your GitHub repository
   - Set build command: `flutter build web --release`
   - Set publish directory: `build/web`
   - Deploy

### Alternative: Vercel

1. **Create vercel.json**
   ```json
   {
     "buildCommand": "flutter build web --release",
     "outputDirectory": "build/web",
     "framework": "flutter"
   }
   ```

2. **Deploy**
   ```bash
   npx vercel --prod
   ```

## 📱 Mobile App Deployment

### Android (Google Play Store)

1. **Prepare for Release**
   ```bash
   # Generate keystore
   keytool -genkey -v -keystore ~/flaire-release-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias flaire
   
   # Configure signing in android/app/build.gradle
   ```

2. **Build Release APK/AAB**
   ```bash
   flutter build apk --release
   flutter build appbundle --release
   ```

3. **Upload to Play Console**
   - Go to [Google Play Console](https://play.google.com/console)
   - Create new app
   - Upload AAB file
   - Configure store listing
   - Submit for review

### iOS (Apple App Store)

1. **Configure Xcode**
   ```bash
   # Open iOS project in Xcode
   open ios/Runner.xcworkspace
   ```

2. **Set up App Store Connect**
   - Create app in [App Store Connect](https://appstoreconnect.apple.com)
   - Configure app information
   - Set up app icons and screenshots

3. **Build and Upload**
   ```bash
   flutter build ios --release
   # Use Xcode to archive and upload to App Store Connect
   ```

## 🐧 Linux Desktop

### AppImage

1. **Build Linux App**
   ```bash
   flutter build linux --release
   ```

2. **Create AppImage**
   ```bash
   # Install appimagetool
   wget https://github.com/AppImage/AppImageKit/releases/download/continuous/appimagetool-x86_64.AppImage
   chmod +x appimagetool-x86_64.AppImage
   
   # Create AppImage
   ./appimagetool-x86_64.AppImage build/linux/x64/release/bundle flaire.AppImage
   ```

### Snap Package

1. **Create snapcraft.yaml**
   ```yaml
   name: flaire
   version: '1.0.0'
   summary: AI-Powered Study Platform
   description: |
     Flaire is a comprehensive AI-powered study platform that combines
     the best features of Notion, Quizlet, ChatGPT, Duolingo, and WhatsApp.
   
   grade: stable
   confinement: strict
   
   parts:
     flaire:
       plugin: flutter
       source: .
       flutter-target: lib/main.dart
   
   apps:
     flaire:
       command: flaire
       plugs: [network, network-bind]
   ```

2. **Build Snap**
   ```bash
   snapcraft
   snap install flaire_1.0.0_amd64.snap --dangerous
   ```

## ☁️ Cloud Deployment

### Docker

1. **Create Dockerfile**
   ```dockerfile
   FROM ubuntu:20.04
   
   # Install dependencies
   RUN apt-get update && apt-get install -y \
     curl \
     git \
     unzip \
     xz-utils \
     zip \
     libglu1-mesa
   
   # Install Flutter
   RUN git clone https://github.com/flutter/flutter.git /flutter
   ENV PATH="/flutter/bin:/flutter/bin/cache/dart-sdk/bin:${PATH}"
   
   # Set up the app
   WORKDIR /app
   COPY . .
   RUN flutter pub get
   
   # Build the app
   RUN flutter build web --release
   
   # Serve the app
   EXPOSE 8080
   CMD ["python3", "-m", "http.server", "8080", "--directory", "build/web"]
   ```

2. **Build and Run**
   ```bash
   docker build -t flaire .
   docker run -p 8080:8080 flaire
   ```

### AWS Amplify

1. **Connect Repository**
   - Go to [AWS Amplify Console](https://console.aws.amazon.com/amplify)
   - Connect your GitHub repository
   - Set build settings:
     ```yaml
     version: 1
     frontend:
       phases:
         preBuild:
           commands:
             - npm install -g @flutter-tools/flutter
             - flutter pub get
         build:
           commands:
             - flutter build web --release
       artifacts:
         baseDirectory: build/web
         files:
           - '**/*'
     ```

2. **Deploy**
   - Amplify will automatically build and deploy your app
   - Access via the provided URL

## 🔧 Environment Configuration

### Production Environment

1. **Set Environment Variables**
   ```bash
   export OPENAI_API_KEY="your_production_api_key"
   export FIREBASE_PROJECT_ID="your_production_project"
   export FIREBASE_API_KEY="your_production_api_key"
   ```

2. **Update Firebase Rules**
   ```javascript
   // More restrictive rules for production
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       match /{document=**} {
         allow read, write: if request.auth != null;
       }
     }
   }
   ```

### Staging Environment

1. **Create Staging Firebase Project**
   - Duplicate production project
   - Use different project ID
   - Configure separate API keys

2. **Deploy to Staging**
   ```bash
   flutter build web --release --dart-define=ENVIRONMENT=staging
   ```

## 📊 Monitoring and Analytics

### Firebase Analytics

1. **Enable Analytics**
   ```dart
   import 'package:firebase_analytics/firebase_analytics.dart';
   
   final analytics = FirebaseAnalytics.instance;
   await analytics.logEvent(name: 'app_opened');
   ```

2. **Track Custom Events**
   ```dart
   await analytics.logEvent(
     name: 'study_session_completed',
     parameters: {
       'subject_id': subjectId,
       'cards_studied': cardsStudied,
       'accuracy': accuracy,
     },
   );
   ```

### Error Monitoring

1. **Firebase Crashlytics**
   ```dart
   import 'package:firebase_crashlytics/firebase_crashlytics.dart';
   
   FlutterError.onError = (errorDetails) {
     FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
   };
   ```

2. **Custom Error Reporting**
   ```dart
   try {
     // Your code
   } catch (error, stackTrace) {
     FirebaseCrashlytics.instance.recordError(error, stackTrace);
   }
   ```

## 🔒 Security Considerations

### API Security

1. **Secure API Keys**
   - Never commit API keys to version control
   - Use environment variables
   - Rotate keys regularly

2. **Firebase Security Rules**
   ```javascript
   // Restrict access to user data
   match /users/{userId} {
     allow read, write: if request.auth != null && request.auth.uid == userId;
   }
   ```

### Data Protection

1. **Encrypt Sensitive Data**
   ```dart
   import 'package:encrypt/encrypt.dart';
   
   final key = Key.fromSecureRandom(32);
   final iv = IV.fromSecureRandom(16);
   final encrypter = Encrypter(AES(key));
   ```

2. **Secure File Uploads**
   - Validate file types
   - Scan for malware
   - Limit file sizes

## 🚀 CI/CD Pipeline

### GitHub Actions

1. **Create .github/workflows/deploy.yml**
   ```yaml
   name: Deploy Flaire
   
   on:
     push:
       branches: [main]
   
   jobs:
     deploy:
       runs-on: ubuntu-latest
       steps:
         - uses: actions/checkout@v2
         - uses: subosito/flutter-action@v2
         - run: flutter pub get
         - run: flutter test
         - run: flutter build web --release
         - uses: FirebaseExtended/action-hosting-deploy@v0
           with:
             repoToken: '${{ secrets.GITHUB_TOKEN }}'
             firebaseServiceAccount: '${{ secrets.FIREBASE_SERVICE_ACCOUNT }}'
             channelId: live
   ```

2. **Set up Secrets**
   - `FIREBASE_SERVICE_ACCOUNT`: Firebase service account JSON
   - `OPENAI_API_KEY`: OpenAI API key

### GitLab CI

1. **Create .gitlab-ci.yml**
   ```yaml
   stages:
     - test
     - build
     - deploy
   
   test:
     stage: test
     script:
       - flutter pub get
       - flutter test
   
   build:
     stage: build
     script:
       - flutter build web --release
     artifacts:
       paths:
         - build/web/
   
   deploy:
     stage: deploy
     script:
       - firebase deploy --token $FIREBASE_TOKEN
   ```

## 📈 Performance Optimization

### Web Performance

1. **Enable Tree Shaking**
   ```bash
   flutter build web --release --tree-shake-icons
   ```

2. **Optimize Assets**
   - Compress images
   - Use WebP format
   - Minimize bundle size

### Mobile Performance

1. **Enable R8/ProGuard**
   ```gradle
   // android/app/build.gradle
   buildTypes {
     release {
       minifyEnabled true
       proguardFiles getDefaultProguardFile('proguard-android.txt'), 'proguard-rules.pro'
     }
   }
   ```

2. **Optimize Images**
   - Use appropriate image formats
   - Compress images
   - Use vector graphics when possible

## 🔍 Troubleshooting

### Common Issues

1. **Build Failures**
   - Check Flutter version compatibility
   - Verify all dependencies are installed
   - Clear build cache: `flutter clean`

2. **Firebase Issues**
   - Verify configuration files are correct
   - Check Firebase project settings
   - Ensure API keys are valid

3. **Deployment Issues**
   - Check environment variables
   - Verify build artifacts
   - Check platform-specific requirements

### Debug Mode

```bash
# Enable debug logging
flutter run --debug

# Check Firebase configuration
firebase projects:list

# Test API connectivity
curl -H "Authorization: Bearer $OPENAI_API_KEY" https://api.openai.com/v1/models
```

## 📞 Support

For deployment issues:
- Check the [Firebase Setup Guide](FIREBASE_SETUP.md)
- Review platform-specific documentation
- Contact support@flaire.app

---

**Happy Deploying! 🚀**

