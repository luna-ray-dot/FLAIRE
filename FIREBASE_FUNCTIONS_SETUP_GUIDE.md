# 🚀 Firebase Cloud Functions Email Setup Guide

Complete guide to set up email sending for FLAIRE app using Firebase Cloud Functions and SendGrid.

## 📋 Prerequisites

- Firebase project created and initialized
- Firebase CLI installed (`npm install -g firebase-tools`)
- SendGrid account (free tier available)
- Node.js 18+ installed

## 🔧 Step-by-Step Setup

### Step 1: Firebase Project Setup

1. **Login to Firebase CLI**
   ```bash
   firebase login
   ```

2. **Initialize Firebase in your project** (if not already done)
   ```bash
   cd /home/kali/Desktop/FLAIRE
   firebase init
   ```
   
   Select:
   - ✅ Functions (Configure Firebase Cloud Functions)
   - ✅ Use TypeScript
   - ✅ Use ESLint
   - ✅ Install dependencies now

   Note: The `functions/` directory has already been created with all necessary files.

3. **Link to your Firebase project**
   ```bash
   firebase use --add
   ```
   Select your project and give it an alias (e.g., "production")

### Step 2: SendGrid Setup

1. **Create SendGrid Account**
   - Go to https://sendgrid.com/
   - Sign up for free account (100 emails/day)
   - Verify your email address

2. **Create API Key**
   - Navigate to: Settings → API Keys
   - Click "Create API Key"
   - Name: "FLAIRE App Email Service"
   - Permissions: Select "Restricted Access"
     - Enable: "Mail Send" → Full Access
   - Click "Create & View"
   - **COPY THE API KEY** (you'll only see it once!)
   - Example: `SG.abc123xyz...`

3. **Verify Sender Email** (Required for sending emails)
   
   **Option A: Single Sender Verification (Quick - for testing)**
   - Go to: Settings → Sender Authentication
   - Click "Verify a Single Sender"
   - Enter your email (e.g., `noreply@yourdomain.com`)
   - Fill in sender details
   - Verify the email you receive
   
   **Option B: Domain Authentication (Recommended - for production)**
   - Go to: Settings → Sender Authentication
   - Click "Authenticate Your Domain"
   - Enter your domain (e.g., `flaireapp.com`)
   - Follow DNS configuration instructions
   - Wait for verification (can take up to 48 hours)

### Step 3: Configure Firebase Functions

1. **Install dependencies**
   ```bash
   cd functions
   npm install
   ```

2. **Set SendGrid API Key in Firebase Config**
   ```bash
   firebase functions:config:set sendgrid.api_key="YOUR_SENDGRID_API_KEY_HERE"
   ```
   
   Replace `YOUR_SENDGRID_API_KEY_HERE` with your actual SendGrid API key.

3. **Verify configuration**
   ```bash
   firebase functions:config:get
   ```
   
   Should output:
   ```json
   {
     "sendgrid": {
       "api_key": "SG.abc123..."
     }
   }
   ```

4. **Update email addresses in code**
   
   Edit `functions/src/index.ts` and replace all instances of:
   - `noreply@flaireapp.com` → Your verified SendGrid email
   - `support@flaireapp.com` → Your support email
   - `https://flaireapp.com` → Your actual domain

### Step 4: Build and Deploy

1. **Build TypeScript functions**
   ```bash
   npm run build
   ```

2. **Deploy to Firebase**
   ```bash
   firebase deploy --only functions
   ```
   
   This will deploy all 4 functions:
   - `sendParentalConsentEmail`
   - `sendVerificationEmail`
   - `sendPasswordResetEmail`
   - `sendWelcomeEmail`

3. **Verify deployment**
   ```bash
   firebase functions:list
   ```

### Step 5: Update Flutter App

1. **Add cloud_functions dependency**
   
   Edit `pubspec.yaml`:
   ```yaml
   dependencies:
     cloud_functions: ^4.5.0  # Add this line
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **The EmailService is already updated** with the real implementation!

### Step 6: Test Email Sending

#### Local Testing (Emulator)

1. **Start Firebase emulators**
   ```bash
   cd functions
   npm run serve
   ```

2. **Test in Firebase shell**
   ```bash
   firebase functions:shell
   ```
   
   Then run:
   ```javascript
   sendParentalConsentEmail({
     parentEmail: 'test@example.com',
     childName: 'John Doe',
     consentToken: 'test123',
     userId: 'user123'
   })
   ```

#### Production Testing

1. **Test from Flutter app**
   - Run the app in debug mode
   - Navigate to signup flow
   - Enter a birthdate for a user under 13
   - Provide a parent email (your email for testing)
   - Check your inbox for the parental consent email

2. **Check Firebase Console**
   - Go to Firebase Console → Functions
   - Click on `sendParentalConsentEmail`
   - View logs to see if email was sent successfully

3. **Check Firestore logs**
   - Go to Firebase Console → Firestore Database
   - Check `email_logs` collection
   - You should see a document with email details

## 📧 Email Templates Preview

### Parental Consent Email
- **Subject**: Parental Consent Required - FLAIRE Account
- **Content**: Professional HTML email with consent button
- **Call-to-Action**: "Grant Consent & Approve Account" button
- **Includes**: Child's name, consent link, privacy policy links

### Verification Email
- **Subject**: Verify Your FLAIRE Account
- **Content**: Clean HTML with verification button
- **Call-to-Action**: "Verify Email Address" button

### Password Reset Email
- **Subject**: Reset Your FLAIRE Password
- **Content**: Security-focused design with reset button
- **Call-to-Action**: "Reset Password" button
- **Expiration**: Mentions 1-hour expiration

### Welcome Email
- **Subject**: Welcome to FLAIRE! 🎉
- **Content**: Friendly onboarding email with feature highlights
- **Call-to-Action**: "Start Learning" button

## 🔒 Security Best Practices

1. **Never commit API keys**
   - API keys are stored in Firebase config (server-side)
   - Never add API keys to `functions/src/index.ts`
   - `.gitignore` already excludes sensitive files

2. **Email validation**
   - All email addresses are validated with regex
   - Invalid emails throw proper errors

3. **Rate limiting** (Optional for production)
   - Consider implementing rate limiting
   - Use Firebase Functions quotas
   - Monitor usage in Firebase Console

4. **CORS configuration**
   - Cloud Functions automatically handle CORS
   - Only callable from authenticated Firebase apps

## 💰 Cost Estimation

### SendGrid Costs
- **Free Tier**: 100 emails/day (perfect for testing)
- **Essentials**: $19.95/month for 50,000 emails/month
- **Pro**: $89.95/month for 100,000 emails/month

### Firebase Functions Costs
- **Free Tier**:
  - 2M invocations/month
  - 400,000 GB-seconds
  - 200,000 CPU-seconds
- **Paid Tier** (Blaze):
  - $0.40 per million invocations
  - $0.0000025 per GB-second
  - $0.0000100 per CPU-second

**Estimated monthly cost for 10,000 users:**
- ~5,000 emails/month (signups + notifications)
- SendGrid: Free tier (if <100/day) or $19.95
- Firebase Functions: Free tier (well within limits)
- **Total**: $0-20/month

## 🐛 Troubleshooting

### Problem: Emails not sending

**Solution 1**: Check SendGrid API key
```bash
firebase functions:config:get
```

**Solution 2**: Verify sender email in SendGrid
- Must verify email/domain before sending

**Solution 3**: Check Firebase logs
```bash
firebase functions:log --only sendParentalConsentEmail
```

**Solution 4**: Check spam folder
- SendGrid free tier emails might go to spam
- Domain authentication helps prevent this

### Problem: Function deployment fails

**Solution 1**: Check Node version
```bash
node --version  # Should be 18+
```

**Solution 2**: Rebuild functions
```bash
cd functions
rm -rf node_modules package-lock.json
npm install
npm run build
```

**Solution 3**: Check Firebase project
```bash
firebase projects:list
firebase use <project-id>
```

### Problem: CORS errors

**Solution**: Cloud Functions should automatically handle CORS
- If using custom domains, configure CORS in functions

### Problem: "Unauthenticated" error

**Solution**: Check if user is signed in before calling function
- Some functions require authentication
- Parental consent doesn't require auth (can be called pre-signup)

## 📊 Monitoring

### Firebase Console
1. Go to Firebase Console → Functions
2. Click on function name
3. View:
   - Invocations count
   - Error rate
   - Execution time
   - Memory usage
   - Logs

### Email Logs in Firestore
Query email logs:
```dart
FirebaseFirestore.instance
  .collection('email_logs')
  .where('status', isEqualTo: 'sent')
  .orderBy('sentAt', descending: true)
  .limit(100)
  .get();
```

### SendGrid Dashboard
- Go to SendGrid → Activity
- View email delivery statistics
- Check bounces, spam reports, unsubscribes

## 🚀 Production Deployment Checklist

- [ ] SendGrid domain authenticated (not just single sender)
- [ ] SPF record added to DNS
- [ ] DKIM record added to DNS
- [ ] Update all email addresses from `@flaireapp.com` to your domain
- [ ] Update all URLs from `https://flaireapp.com` to your domain
- [ ] Test all 4 email types in production
- [ ] Set up email monitoring alerts
- [ ] Configure rate limiting if needed
- [ ] Add unsubscribe links (if sending marketing emails)
- [ ] Review email templates on mobile devices
- [ ] Test emails in different email clients (Gmail, Outlook, etc.)
- [ ] Comply with CAN-SPAM Act (for US)
- [ ] Comply with GDPR (for EU users)
- [ ] Set up backup email service (optional)

## 📚 Additional Resources

- [SendGrid Documentation](https://docs.sendgrid.com/)
- [Firebase Functions Documentation](https://firebase.google.com/docs/functions)
- [COPPA Compliance Guide](https://www.ftc.gov/business-guidance/resources/complying-coppa-frequently-asked-questions)
- [Email Best Practices](https://sendgrid.com/blog/email-best-practices/)
- [Firebase Functions Pricing](https://firebase.google.com/pricing)

## 🎯 Next Steps

1. Complete the setup steps above
2. Test email sending locally with emulators
3. Deploy to Firebase production
4. Test all email types from the Flutter app
5. Monitor email delivery in SendGrid dashboard
6. Review and customize email templates as needed
7. Set up domain authentication for production

---

**Need Help?** 
- Check Firebase Functions logs: `firebase functions:log`
- Check SendGrid Activity Feed
- Review error messages in Firestore `email_logs` collection
