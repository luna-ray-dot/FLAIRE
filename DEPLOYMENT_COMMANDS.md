# 🚀 DEPLOYMENT COMMANDS - QUICK REFERENCE

**Status:** Ready to Deploy  
**Date:** November 3, 2025  
**Commit:** 48eaa1b

---

## ⚡ QUICK DEPLOY (5 MINUTES)

```bash
# Navigate to project
cd /home/kali/Desktop/FLAIRE

# Deploy Firebase Functions
firebase deploy --only functions

# Build Flutter APK
flutter clean && flutter pub get && flutter build apk --release

# Output location
ls -lh build/app/outputs/flutter-apk/app-release.apk
```

---

## 🔐 ADD SENTRY DSN (RECOMMENDED)

```bash
# 1. Sign up: https://sentry.io/signup
# 2. Create Flutter project
# 3. Copy DSN from Settings → Client Keys (DSN)
# 4. Add to .env.development:

nano .env.development
# Add this line:
SENTRY_DSN=https://your-key@o123456.ingest.sentry.io/1234567
```

---

## 📄 ADD P1 API KEYS (OPTIONAL)

```bash
# Edit .env.development
nano .env.development

# Add these lines:

# PDF.co (PDF text extraction)
# Free tier: 100 requests/month
# Sign up: https://app.pdf.co/signup
# Get key: https://app.pdf.co/api-keys
PDF_CO_API_KEY=your_pdfco_api_key_here

# CloudConvert (DOCX → PDF conversion)
# Free tier: 25 conversions/day
# Sign up: https://cloudconvert.com/register
# Get key: https://cloudconvert.com/dashboard/api/v2/keys
CLOUDCONVERT_API_KEY=your_cloudconvert_api_key_here
```

---

## 🧪 VERIFY DEPLOYMENT

```bash
# Check Firebase Functions logs
firebase functions:log

# Check Flutter build size
ls -lh build/app/outputs/flutter-apk/app-release.apk

# Run Flutter analysis
flutter analyze

# Check git status
git status
```

---

## 📱 BUILD FOR DIFFERENT PLATFORMS

```bash
# Android APK (single file)
flutter build apk --release

# Android App Bundle (for Play Store)
flutter build appbundle --release

# iOS (macOS only)
flutter build ios --release
flutter build ipa --release

# Web
flutter build web --release
```

---

## 🔄 RE-DEPLOY AFTER CHANGES

```bash
# Re-deploy functions
cd functions && npm run build && cd ..
firebase deploy --only functions

# Re-build Flutter
flutter clean
flutter pub get
flutter build apk --release
```

---

## 📊 CHECK PRODUCTION STATUS

```bash
# Firebase Functions status
firebase functions:list

# Firebase Functions logs (last 100 lines)
firebase functions:log --limit 100

# Firebase Functions logs (specific function)
firebase functions:log --only generateStudyContent

# Flutter build info
flutter doctor -v
```

---

## 🎯 FULL DEPLOYMENT WORKFLOW

```bash
#!/bin/bash
# Save as: deploy.sh

set -e  # Exit on error

echo "🚀 Starting deployment..."

# 1. Build Firebase Functions
echo "📦 Building Firebase Functions..."
cd functions
npm run build
cd ..

# 2. Deploy Functions
echo "☁️  Deploying to Firebase..."
firebase deploy --only functions

# 3. Clean Flutter
echo "🧹 Cleaning Flutter build..."
flutter clean

# 4. Get dependencies
echo "📚 Getting dependencies..."
flutter pub get

# 5. Build APK
echo "🔨 Building release APK..."
flutter build apk --release

# 6. Show output
echo "✅ Deployment complete!"
echo "📱 APK location:"
ls -lh build/app/outputs/flutter-apk/app-release.apk

# 7. Functions info
echo "☁️  Deployed functions:"
firebase functions:list
```

**Usage:**
```bash
chmod +x deploy.sh
./deploy.sh
```

---

## 🆘 TROUBLESHOOTING

### Firebase Functions won't deploy
```bash
# Check Firebase CLI version
firebase --version

# Update Firebase CLI
npm install -g firebase-tools

# Re-login
firebase logout
firebase login

# Check project
firebase use --add
```

### Flutter build fails
```bash
# Clean everything
flutter clean
rm -rf build/
rm -rf .dart_tool/

# Re-get dependencies
flutter pub get
flutter pub upgrade

# Check Flutter version
flutter --version
flutter doctor -v
```

### Sentry not working
```bash
# Check .env.development exists
cat .env.development | grep SENTRY_DSN

# Check environment_config.dart
grep -A 5 "sentryDsn" lib/config/environment_config.dart

# Verify main.dart
grep -A 10 "SentryFlutter" lib/main.dart
```

---

## 📝 POST-DEPLOYMENT CHECKLIST

- [ ] Firebase Functions deployed successfully
- [ ] Functions showing "Healthy" status in Firebase Console
- [ ] Flutter APK built successfully
- [ ] APK size is reasonable (< 50MB)
- [ ] `flutter analyze` shows zero errors
- [ ] Sentry DSN configured (if using error monitoring)
- [ ] Test APK on Android device
- [ ] Check Sentry dashboard for errors
- [ ] Monitor Firebase Functions logs
- [ ] Test document upload (if API keys added)
- [ ] Test exam grading flow

---

## 🎊 SUCCESS CRITERIA

✅ **Deployment Successful When:**
1. Firebase Functions status: "Healthy"
2. APK builds without errors
3. `flutter analyze` returns zero issues
4. Sentry captures test errors (if configured)
5. Grading service works in exam flow
6. Analytics queries return real data

---

**All commands ready to execute!** 🚀

Simply copy-paste the commands above to deploy your app to production.
