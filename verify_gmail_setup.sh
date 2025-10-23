#!/bin/bash

# Gmail OAuth 2.0 Setup Verification Script
# Run this to check if all required files and configurations are in place

echo "🔍 FLAIRE Gmail OAuth 2.0 Setup Verification"
echo "=============================================="
echo ""

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Counters
PASS=0
FAIL=0
WARN=0

# Check function
check_file() {
    if [ -f "$1" ]; then
        echo -e "${GREEN}✅ PASS${NC} - $2"
        ((PASS++))
    else
        echo -e "${RED}❌ FAIL${NC} - $2"
        echo "   Expected: $1"
        ((FAIL++))
    fi
}

check_dir() {
    if [ -d "$1" ]; then
        echo -e "${GREEN}✅ PASS${NC} - $2"
        ((PASS++))
    else
        echo -e "${RED}❌ FAIL${NC} - $2"
        ((FAIL++))
    fi
}

check_content() {
    if grep -q "$2" "$1" 2>/dev/null; then
        echo -e "${GREEN}✅ PASS${NC} - $3"
        ((PASS++))
    else
        echo -e "${YELLOW}⚠️  WARN${NC} - $3"
        ((WARN++))
    fi
}

echo "📁 Checking File Structure..."
echo "------------------------------"
check_file "pubspec.yaml" "pubspec.yaml exists"
check_file "lib/services/gmail_service.dart" "Gmail service implementation exists"
check_file ".env.development" "Environment configuration exists"
check_file "GMAIL_OAUTH_SETUP_GUIDE.md" "Setup guide exists"
check_file "GMAIL_SETUP_CHECKLIST.md" "Setup checklist exists"
echo ""

echo "📱 Checking Android Configuration..."
echo "--------------------------------------"
check_dir "android" "Android directory exists"
check_file "android/app/build.gradle" "Android build.gradle exists"
check_file "android/app/src/main/AndroidManifest.xml" "AndroidManifest.xml exists"
check_file "android/app/google-services.json" "google-services.json exists (REQUIRED)"
check_content "android/app/src/main/AndroidManifest.xml" "INTERNET" "Internet permission declared"
echo ""

echo "🍎 Checking iOS Configuration..."
echo "----------------------------------"
check_dir "ios" "iOS directory exists"
check_file "ios/Runner/Info.plist" "iOS Info.plist exists"
check_file "ios/Runner/GoogleService-Info.plist" "GoogleService-Info.plist exists (REQUIRED)"
check_file "ios/Podfile" "iOS Podfile exists"
echo ""

echo "📦 Checking Flutter Dependencies..."
echo "------------------------------------"
check_content "pubspec.yaml" "google_sign_in" "google_sign_in package declared"
check_content "pubspec.yaml" "googleapis" "googleapis package declared"
check_content "pubspec.yaml" "firebase_auth" "firebase_auth package declared"
check_content "pubspec.yaml" "firebase_core" "firebase_core package declared"
echo ""

echo "⚙️  Checking Environment Configuration..."
echo "------------------------------------------"
if grep -q "GMAIL_API_KEY" ".env.development" 2>/dev/null; then
    echo -e "${RED}❌ FAIL${NC} - .env.development should NOT contain GMAIL_API_KEY"
    echo "   Gmail uses OAuth 2.0, not API keys"
    ((FAIL++))
else
    echo -e "${GREEN}✅ PASS${NC} - .env.development correctly configured (no GMAIL_API_KEY)"
    ((PASS++))
fi

check_content ".env.development" "FIREBASE_PROJECT_ID" "Firebase project ID configured"
check_content ".env.development" "FIREBASE_API_KEY" "Firebase API key configured"
echo ""

echo "🔧 Checking Gmail Service Implementation..."
echo "--------------------------------------------"
check_content "lib/services/gmail_service.dart" "google_sign_in" "Gmail service imports google_sign_in"
check_content "lib/services/gmail_service.dart" "gmail.send" "Send email scope declared"
check_content "lib/services/gmail_service.dart" "gmail.readonly" "Read email scope declared"
check_content "lib/services/gmail_service.dart" "gmail.compose" "Compose scope declared"
check_content "lib/services/gmail_service.dart" "sendEmail" "Send email method exists"
check_content "lib/services/gmail_service.dart" "getInboxMessages" "Get inbox method exists"
echo ""

echo "🔒 Checking Security Configuration..."
echo "---------------------------------------"
if [ -f "android/app/google-services.json" ]; then
    if grep -q "client_id" "android/app/google-services.json" 2>/dev/null; then
        echo -e "${GREEN}✅ PASS${NC} - google-services.json contains OAuth client ID"
        ((PASS++))
    else
        echo -e "${YELLOW}⚠️  WARN${NC} - google-services.json may be incomplete"
        ((WARN++))
    fi
else
    echo -e "${RED}❌ FAIL${NC} - google-services.json not found (CRITICAL)"
    ((FAIL++))
fi

if [ -f "ios/Runner/GoogleService-Info.plist" ]; then
    if grep -q "CLIENT_ID" "ios/Runner/GoogleService-Info.plist" 2>/dev/null; then
        echo -e "${GREEN}✅ PASS${NC} - GoogleService-Info.plist contains OAuth client ID"
        ((PASS++))
    else
        echo -e "${YELLOW}⚠️  WARN${NC} - GoogleService-Info.plist may be incomplete"
        ((WARN++))
    fi
else
    echo -e "${RED}❌ FAIL${NC} - GoogleService-Info.plist not found (CRITICAL)"
    ((FAIL++))
fi
echo ""

echo "📊 Summary"
echo "=========="
echo -e "${GREEN}Passed:${NC} $PASS"
echo -e "${YELLOW}Warnings:${NC} $WARN"
echo -e "${RED}Failed:${NC} $FAIL"
echo ""

# Final verdict
if [ $FAIL -eq 0 ]; then
    if [ $WARN -eq 0 ]; then
        echo -e "${GREEN}🎉 SUCCESS!${NC} All checks passed. Your Gmail OAuth setup looks good!"
        echo ""
        echo "Next steps:"
        echo "1. Run: flutter pub get"
        echo "2. Run: flutter run"
        echo "3. Test Gmail sign-in in your app"
        exit 0
    else
        echo -e "${YELLOW}⚠️  ALMOST THERE!${NC} Some warnings detected."
        echo "Review the warnings above and verify they don't affect your setup."
        echo ""
        echo "If everything looks good, proceed with:"
        echo "1. Run: flutter pub get"
        echo "2. Run: flutter run"
        exit 0
    fi
else
    echo -e "${RED}❌ SETUP INCOMPLETE${NC}"
    echo ""
    echo "Critical issues detected. Please fix the failures above."
    echo ""
    echo "📖 For help, see:"
    echo "   - GMAIL_OAUTH_SETUP_GUIDE.md (detailed guide)"
    echo "   - GMAIL_SETUP_CHECKLIST.md (step-by-step checklist)"
    echo ""
    echo "Most common fixes:"
    if [ ! -f "android/app/google-services.json" ]; then
        echo "   • Download google-services.json from Firebase Console"
        echo "   • Place at: android/app/google-services.json"
    fi
    if [ ! -f "ios/Runner/GoogleService-Info.plist" ]; then
        echo "   • Download GoogleService-Info.plist from Firebase Console"
        echo "   • Place at: ios/Runner/GoogleService-Info.plist"
    fi
    exit 1
fi
