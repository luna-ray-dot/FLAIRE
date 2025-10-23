# FLAIRE Cloud Functions

Firebase Cloud Functions for email delivery using SendGrid.

## Setup Instructions

### 1. Install Dependencies

```bash
cd functions
npm install
```

### 2. Get SendGrid API Key

1. Sign up for SendGrid (free tier: 100 emails/day): https://sendgrid.com/
2. Navigate to Settings > API Keys
3. Create a new API key with "Mail Send" permissions
4. Copy the API key (you'll only see it once!)

### 3. Configure Firebase Functions

Set the SendGrid API key in Firebase Functions config:

```bash
firebase functions:config:set sendgrid.api_key="YOUR_SENDGRID_API_KEY_HERE"
```

### 4. Verify Email Domain (Production Only)

For production, you need to verify your domain with SendGrid:

1. Go to SendGrid > Settings > Sender Authentication
2. Click "Verify a Single Sender" (for testing) OR "Authenticate Your Domain" (for production)
3. Follow the verification process
4. Update `from.email` in the functions to match your verified domain

### 5. Build and Deploy

```bash
# Build TypeScript
npm run build

# Deploy to Firebase
firebase deploy --only functions

# Or deploy specific function
firebase deploy --only functions:sendParentalConsentEmail
```

### 6. Local Development

Test functions locally with Firebase emulators:

```bash
# Start emulators
npm run serve

# In another terminal, test the function
firebase functions:shell
> sendParentalConsentEmail({parentEmail: 'test@example.com', childName: 'John', consentToken: 'abc123', userId: 'user123'})
```

## Available Functions

### sendParentalConsentEmail
Sends COPPA compliance consent email to parents.

**Parameters:**
- `parentEmail` (string): Parent's email address
- `childName` (string): Child's name
- `consentToken` (string): Unique consent token
- `userId` (string): Child's user ID

**Example:**
```dart
await EmailService().sendParentalConsentEmail(
  parentEmail: 'parent@example.com',
  childName: 'John Doe',
  consentToken: 'abc123xyz',
  userId: 'user_123',
);
```

### sendVerificationEmail
Sends email verification link to new users.

**Parameters:**
- `email` (string): User's email address
- `userName` (string): User's display name
- `verificationToken` (string): Unique verification token

### sendPasswordResetEmail
Sends password reset link to users.

**Parameters:**
- `email` (string): User's email address
- `resetToken` (string): Unique reset token

### sendWelcomeEmail
Sends welcome email to new users (non-critical).

**Parameters:**
- `email` (string): User's email address
- `userName` (string): User's display name

## Email Logging

All email sends are logged to Firestore in the `email_logs` collection:

```typescript
{
  type: 'parental_consent' | 'verification' | 'password_reset' | 'welcome',
  to: 'email@example.com',
  userId: 'user_123',
  sentAt: Timestamp,
  status: 'sent' | 'failed',
  error?: 'error message'
}
```

## Cost Considerations

### SendGrid Free Tier
- 100 emails/day
- Perfect for development and small-scale testing
- Upgrade to Essentials ($19.95/month) for 50,000 emails/month

### Firebase Cloud Functions Free Tier
- 2M invocations/month
- 400,000 GB-seconds/month
- 200,000 CPU-seconds/month

## Security Notes

1. **API Key Security**: Never commit API keys to Git. Always use Firebase Functions config.
2. **Email Validation**: All emails are validated before sending.
3. **Rate Limiting**: Consider implementing rate limiting for production.
4. **SPF/DKIM**: Configure SPF and DKIM records for better deliverability.

## Troubleshooting

### Emails not sending?

1. Check SendGrid API key is set:
   ```bash
   firebase functions:config:get
   ```

2. Check Firebase Functions logs:
   ```bash
   firebase functions:log
   ```

3. Verify SendGrid sender authentication

4. Check spam folder

### Local testing not working?

1. Ensure emulators are running:
   ```bash
   firebase emulators:start
   ```

2. Set environment variable for local development:
   ```bash
   export SENDGRID_API_KEY="your_api_key"
   ```

## Alternative Email Services

If you prefer a different email service, you can modify the functions:

- **AWS SES**: Replace SendGrid with AWS SDK
- **Mailgun**: Use Mailgun SDK
- **Postmark**: Use Postmark SDK
- **Firebase Extensions**: Use official Email extension

## Production Checklist

- [ ] Verify domain with SendGrid
- [ ] Update `from.email` to verified domain
- [ ] Set up SPF/DKIM records
- [ ] Implement rate limiting
- [ ] Monitor email logs in Firestore
- [ ] Set up alerts for failed emails
- [ ] Test all email types
- [ ] Review email templates for mobile responsiveness
- [ ] Add unsubscribe links (if sending marketing emails)
- [ ] Comply with CAN-SPAM Act
