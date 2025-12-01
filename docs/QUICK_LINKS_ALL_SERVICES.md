# 🔗 Quick Links - All API Services for FLAIRE

**One-page reference with all signup and dashboard links**

---

## 🔥 Firebase (REQUIRED)
- 🌐 Main Console: https://console.firebase.google.com/
- 📱 Project Settings: https://console.firebase.google.com/project/YOUR_PROJECT/settings/general
- 🔐 Authentication: https://console.firebase.google.com/project/YOUR_PROJECT/authentication
- 💾 Firestore: https://console.firebase.google.com/project/YOUR_PROJECT/firestore
- 📦 Storage: https://console.firebase.google.com/project/YOUR_PROJECT/storage
- ⚡ Functions: https://console.firebase.google.com/project/YOUR_PROJECT/functions
- 🔑 Service Accounts: https://console.firebase.google.com/project/YOUR_PROJECT/settings/serviceaccounts
- 📲 Cloud Messaging: https://console.firebase.google.com/project/YOUR_PROJECT/settings/cloudmessaging
- 📚 Documentation: https://firebase.google.com/docs

---

## 🤖 AI Services (REQUIRED)

### Claude (Anthropic)
- 📝 Signup: https://console.anthropic.com/
- 🔑 API Keys: https://console.anthropic.com/account/keys
- 📚 Documentation: https://docs.anthropic.com/
- 💰 Pricing: https://www.anthropic.com/pricing

### Gemini (Google AI)
- 📝 Signup: https://ai.google.dev/
- 🔑 API Keys: https://aistudio.google.com/app/apikey
- 🎨 AI Studio: https://aistudio.google.com/
- 📚 Documentation: https://ai.google.dev/docs
- 💰 Pricing: https://ai.google.dev/pricing

### OpenAI (GPT)
- 📝 Signup: https://platform.openai.com/signup
- 🔑 API Keys: https://platform.openai.com/api-keys
- 💳 Billing: https://platform.openai.com/account/billing/overview
- 📊 Usage: https://platform.openai.com/usage
- 📚 Documentation: https://platform.openai.com/docs
- 💰 Pricing: https://openai.com/pricing

---

## 📧 Email Services (REQUIRED)

### SendGrid (Recommended)
- 📝 Signup: https://signup.sendgrid.com/
- 🔑 API Keys: https://app.sendgrid.com/settings/api_keys
- ✉️ Sender Authentication: https://app.sendgrid.com/settings/sender_auth
- 📊 Activity Feed: https://app.sendgrid.com/activity
- 📚 Documentation: https://docs.sendgrid.com/
- 💰 Pricing: https://sendgrid.com/pricing/

### Gmail SMTP (Testing Only)
- 🔑 App Passwords: https://myaccount.google.com/apppasswords
- 🔐 2FA Settings: https://myaccount.google.com/security
- 📚 SMTP Guide: https://support.google.com/mail/answer/7126229

---

## 💳 Payment Processing (OPTIONAL)

### Stripe
- 📝 Signup: https://dashboard.stripe.com/register
- 🔑 API Keys: https://dashboard.stripe.com/apikeys
- 🎣 Webhooks: https://dashboard.stripe.com/webhooks
- 💳 Test Cards: https://stripe.com/docs/testing
- 📚 Documentation: https://stripe.com/docs
- 💰 Pricing: https://stripe.com/pricing

### Flutterwave
- 📝 Signup: https://app.flutterwave.com/signup
- 🔑 API Keys: https://dashboard.flutterwave.com/settings/apis
- 🎣 Webhooks: https://dashboard.flutterwave.com/settings/webhooks
- 💳 Test Cards: https://developer.flutterwave.com/docs/integration-guides/testing-helpers
- 📚 Documentation: https://developer.flutterwave.com/docs
- 💰 Pricing: https://flutterwave.com/us/pricing

---

## 🗺️ Google Services (OPTIONAL)

### Google Maps
- 📝 Cloud Console: https://console.cloud.google.com/
- 🔑 Credentials: https://console.cloud.google.com/apis/credentials
- 🗺️ Maps Static API: https://console.cloud.google.com/apis/library/static-maps-backend.googleapis.com
- 📍 Places API: https://console.cloud.google.com/apis/library/places-backend.googleapis.com
- 📚 Documentation: https://developers.google.com/maps
- 💰 Pricing: https://mapsplatform.google.com/pricing/

---

## 📄 Document Processing (OPTIONAL)

### PDF.co
- 📝 Signup: https://app.pdf.co/signup
- 🔑 API Keys: https://app.pdf.co/api-keys
- 📊 Dashboard: https://app.pdf.co/dashboard
- 📚 Documentation: https://apidocs.pdf.co/
- 💰 Pricing: https://pdf.co/pricing

### CloudConvert
- 📝 Signup: https://cloudconvert.com/register
- 🔑 API Keys: https://cloudconvert.com/dashboard/api/v2/keys
- 📊 Dashboard: https://cloudconvert.com/dashboard
- 📚 Documentation: https://cloudconvert.com/api/v2
- 💰 Pricing: https://cloudconvert.com/pricing

---

## 🐛 Error Monitoring (OPTIONAL)

### Sentry
- 📝 Signup: https://sentry.io/signup/
- 🔑 Projects: https://sentry.io/organizations/YOUR_ORG/projects/
- 📊 Issues: https://sentry.io/organizations/YOUR_ORG/issues/
- ⚙️ Settings: https://sentry.io/settings/
- 📚 Flutter Docs: https://docs.sentry.io/platforms/flutter/
- 💰 Pricing: https://sentry.io/pricing/

---

## 🔧 Development Tools

### Generate Secure Keys
```bash
# macOS/Linux
openssl rand -base64 32

# Windows PowerShell
[Convert]::ToBase64String((1..32 | ForEach-Object { Get-Random -Maximum 256 }))
```

### Firebase CLI
- 📚 Install: https://firebase.google.com/docs/cli#install-cli-mac-linux
- 🔐 Login: `firebase login`
- 🚀 Deploy: `firebase deploy`

### Flutter Doctor
```bash
flutter doctor -v
flutter pub get
flutter run
```

---

## 📱 Mobile Platform Setup

### Android
- 📥 Download `google-services.json` from Firebase Console
- 📂 Place in: `android/app/google-services.json`
- 📚 Setup Guide: https://firebase.google.com/docs/android/setup

### iOS
- 📥 Download `GoogleService-Info.plist` from Firebase Console
- 📂 Place in: `ios/Runner/GoogleService-Info.plist`
- 📚 Setup Guide: https://firebase.google.com/docs/ios/setup

### Web
- 🔑 Firebase Config: Copy from Firebase Console → Project Settings → Web
- 📂 Place in: `web/index.html`
- 📚 Setup Guide: https://firebase.google.com/docs/web/setup

---

## 🎓 Learning Resources

### Flutter
- 📚 Official Docs: https://flutter.dev/docs
- 🎥 YouTube Channel: https://www.youtube.com/c/flutterdev
- 💬 Community: https://flutter.dev/community

### Firebase
- 📚 Get Started: https://firebase.google.com/docs/guides
- 🎥 Firebase YouTube: https://www.youtube.com/c/Firebase
- 🎓 Codelabs: https://firebase.google.com/codelabs

### AI/ML
- 📚 Claude Docs: https://docs.anthropic.com/
- 📚 Gemini Cookbook: https://ai.google.dev/tutorials
- 📚 OpenAI Cookbook: https://cookbook.openai.com/

---

## ✅ Quick Setup Checklist

### Step 1: Firebase (15 minutes)
- [ ] Create Firebase project
- [ ] Enable Authentication (Email/Google)
- [ ] Create Firestore database
- [ ] Enable Storage
- [ ] Download config files
- [ ] Copy keys to `.env.development`

### Step 2: AI Services (10 minutes)
- [ ] Get Claude API key → https://console.anthropic.com/account/keys
- [ ] Get Gemini API key → https://aistudio.google.com/app/apikey
- [ ] Get OpenAI API key → https://platform.openai.com/api-keys
- [ ] Add to `.env.development`

### Step 3: Email (10 minutes)
- [ ] Create SendGrid account → https://signup.sendgrid.com/
- [ ] Verify sender email
- [ ] Get API key → https://app.sendgrid.com/settings/api_keys
- [ ] Add to `.env.development`

### Step 4: Security (5 minutes)
- [ ] Generate encryption key: `openssl rand -base64 32`
- [ ] Generate JWT secret: `openssl rand -base64 32`
- [ ] Add to `.env.development`

### Step 5: Optional Services (15 minutes)
- [ ] Stripe test account (if needed)
- [ ] Google Maps API key (if needed)
- [ ] Sentry project (if needed)

### Step 6: Test (5 minutes)
- [ ] Run `flutter pub get`
- [ ] Run `flutter run`
- [ ] Check for environment warnings
- [ ] Test AI chat
- [ ] Test email (password reset)

**Total Time: ~60 minutes**

---

## 🆘 Support Links

### FLAIRE Support
- 📧 Email: support@flaire.app
- 💬 GitHub Issues: https://github.com/luna-ray-dot/FLAIRE/issues
- 📚 Documentation: `/docs` folder

### Service Support
- 🔥 Firebase: https://firebase.google.com/support
- 🤖 Claude: https://support.anthropic.com/
- 🤖 Gemini: https://ai.google.dev/support
- 🤖 OpenAI: https://help.openai.com/
- 📧 SendGrid: https://support.sendgrid.com/
- 💳 Stripe: https://support.stripe.com/
- 💳 Flutterwave: https://support.flutterwave.com/

---

## 💡 Pro Tips

1. **Use Test Keys First**: Always start with test/sandbox keys for all services
2. **Set Spending Limits**: Configure billing alerts on AI services to avoid surprises
3. **Enable 2FA**: Secure all accounts with two-factor authentication
4. **Bookmark Dashboards**: Save all dashboard links for quick access
5. **Monitor Usage**: Check usage dashboards weekly during development
6. **Read Free Tiers**: Understand limits to stay within free tiers during dev
7. **Keep Keys Secret**: Never commit API keys to git
8. **Document Custom Config**: If you modify defaults, document why

---

## 📊 Cost Tracking

Track your monthly costs:

| Service | Free Tier | Your Usage | Estimated Cost |
|---------|-----------|------------|----------------|
| Firebase | Spark plan | ___ users | $____ |
| Claude API | $5 credit | ___ tokens | $____ |
| Gemini API | 60 req/min | ___ tokens | $____ |
| OpenAI API | $5 credit | ___ tokens | $____ |
| SendGrid | 100 emails/day | ___ emails | $____ |
| Stripe | Transaction fees | ___ txns | $____ |
| Google Maps | $200/month | ___ requests | $____ |
| **TOTAL** | | | **$____** |

---

**Keep this page bookmarked for quick access to all service links!** 🔖

Last Updated: November 30, 2025
