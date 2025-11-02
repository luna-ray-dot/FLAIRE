# 🔑 API Keys Setup Guide

This guide helps you obtain and configure the required API keys for FLAIRE.

---

## 📄 PDF.co API (MEDIUM Priority)

**Purpose:** PDF text extraction for study material uploads

**Why needed:** Without this, users cannot extract text from PDF documents for flashcard generation or study materials.

### Setup Steps:

1. **Sign up:** Go to https://app.pdf.co/
2. **Get API Key:**
   - Log in to your account
   - Navigate to **API Keys** section
   - Click "Create New API Key"
   - Copy your API key
3. **Add to .env:**
   ```bash
   PDF_CO_API_KEY=your_actual_api_key_here
   ```

### Free Tier:
- ✅ 100 API calls/month
- ✅ Sufficient for testing
- ⚠️ May need paid plan for production

### Pricing:
- Free: 100 calls/month
- Micro: $9.99/month (1,500 calls)
- Small: $49.99/month (10,000 calls)
- Medium: $149.99/month (50,000 calls)

---

## 📝 CloudConvert API (MEDIUM Priority)

**Purpose:** DOCX to PDF conversion for study materials

**Why needed:** Without this, users cannot upload DOCX files or convert them to PDF format.

### Setup Steps:

1. **Sign up:** Go to https://cloudconvert.com/
2. **Get API Key:**
   - Log in to your account
   - Navigate to **Dashboard → API v2 → Keys**
   - Click "Create New API Key"
   - Give it a name (e.g., "FLAIRE App")
   - Copy your API key
3. **Add to .env:**
   ```bash
   CLOUDCONVERT_API_KEY=your_actual_api_key_here
   ```

### Free Tier:
- ✅ 25 conversion minutes/day
- ✅ Good for testing
- ⚠️ May need paid plan for production

### Pricing:
- Free: 25 minutes/day
- Package: $10 for 500 minutes (one-time)
- Subscription: $9/month for 500 minutes

---

## 📞 TURN Server (LOW Priority)

**Purpose:** Enable voice calls to work behind strict firewalls/NATs

**Why needed:** Without this, some users behind strict corporate firewalls may not be able to use voice call features.

### Option 1: Free OpenRelay (Testing Only)

1. **Use Public TURN Server:**
   - URL: `turn:openrelay.metered.ca:443`
   - Username: `openrelayproject`
   - Credential: `openrelayproject`

2. **Add to .env:**
   ```bash
   TURN_SERVER_URL=turn:openrelay.metered.ca:443
   TURN_SERVER_USERNAME=openrelayproject
   TURN_SERVER_CREDENTIAL=openrelayproject
   ```

⚠️ **Not recommended for production** - Free service, may be unreliable

### Option 2: Metered.ca (Recommended)

1. **Sign up:** Go to https://www.metered.ca/
2. **Get Credentials:**
   - Create a free account
   - Get your free TURN server credentials
   - Free tier: 50 GB/month
3. **Add to .env:**
   ```bash
   TURN_SERVER_URL=turn:your-server.metered.ca:443
   TURN_SERVER_USERNAME=your_username
   TURN_SERVER_CREDENTIAL=your_credential
   ```

### Option 3: Twilio (Production Recommended)

1. **Sign up:** Go to https://www.twilio.com/
2. **Get STUN/TURN Credentials:**
   - Navigate to Console
   - Get Account SID and Auth Token
3. **Add to .env:**
   ```bash
   TURN_SERVER_URL=turn:global.turn.twilio.com:3478
   TURN_SERVER_USERNAME=your_twilio_account_sid
   TURN_SERVER_CREDENTIAL=your_twilio_auth_token
   ```

### Pricing Comparison:

**Metered.ca:**
- Free: 50 GB/month
- Pay-as-you-go: $0.50/GB

**Twilio:**
- Pay-as-you-go: $0.40/GB
- More reliable for production

**Xirsys:**
- Starter: $10/month (100 GB)
- Growth: $50/month (500 GB)

---

## 🚀 Quick Setup Summary

### For Development/Testing:

```bash
# .env.development

# PDF Processing (use free tier)
PDF_CO_API_KEY=your_pdfco_free_tier_key

# Document Conversion (use free tier)
CLOUDCONVERT_API_KEY=your_cloudconvert_free_key

# TURN Server (use free OpenRelay for testing)
TURN_SERVER_URL=turn:openrelay.metered.ca:443
TURN_SERVER_USERNAME=openrelayproject
TURN_SERVER_CREDENTIAL=openrelayproject
```

### For Production:

```bash
# .env.production

# PDF Processing (paid tier recommended)
PDF_CO_API_KEY=your_pdfco_paid_tier_key

# Document Conversion (paid tier recommended)
CLOUDCONVERT_API_KEY=your_cloudconvert_paid_key

# TURN Server (use Twilio or Metered.ca)
TURN_SERVER_URL=turn:global.turn.twilio.com:3478
TURN_SERVER_USERNAME=your_twilio_account_sid
TURN_SERVER_CREDENTIAL=your_twilio_auth_token
```

---

## 📊 Monthly Cost Estimate

### Development (Free Tier):
- PDF.co: $0 (100 calls/month)
- CloudConvert: $0 (25 min/day)
- TURN Server: $0 (OpenRelay)
- **Total: $0/month** ✅

### Production (Recommended):
- PDF.co Micro: $9.99/month
- CloudConvert: $9/month
- TURN Server (Metered.ca): $0-$5/month (50 GB free)
- **Total: ~$20-25/month** 💰

### Production (Heavy Usage):
- PDF.co Small: $49.99/month
- CloudConvert Package: $10/500 min
- TURN Server (Twilio): Variable ($10-50/month)
- **Total: ~$70-100/month** 💰💰

---

## ✅ Testing Your APIs

After adding keys, test each one:

### Test PDF.co:
```bash
curl -X POST https://api.pdf.co/v1/pdf/info \
  -H "x-api-key: YOUR_PDF_CO_KEY" \
  -H "Content-Type: application/json" \
  -d '{"url": "https://example.com/sample.pdf"}'
```

### Test CloudConvert:
```bash
curl -X GET https://api.cloudconvert.com/v2/users/me \
  -H "Authorization: Bearer YOUR_CLOUDCONVERT_KEY"
```

### Test TURN Server:
Use WebRTC test page: https://webrtc.github.io/samples/src/content/peerconnection/trickle-ice/

---

## 🔒 Security Best Practices

1. **Never commit .env files to Git**
   - Already in `.gitignore`
   - Use `.env.example` as template

2. **Use different keys for dev/prod**
   - Test keys for development
   - Production keys for live app

3. **Rotate keys periodically**
   - Change keys every 3-6 months
   - Update immediately if compromised

4. **Restrict API key permissions**
   - Only enable needed features
   - Set usage limits/quotas

---

## 📚 Additional Resources

- **PDF.co Documentation:** https://api.pdf.co/docs/
- **CloudConvert API Docs:** https://cloudconvert.com/api/v2
- **WebRTC TURN Setup:** https://webrtc.org/getting-started/turn-server
- **Twilio STUN/TURN:** https://www.twilio.com/docs/stun-turn

---

## 🆘 Troubleshooting

### PDF.co Not Working:
- ✅ Check API key is valid
- ✅ Verify you haven't exceeded free tier limit
- ✅ Check PDF URL is publicly accessible

### CloudConvert Failing:
- ✅ Check API key format (should start with `eyJ`)
- ✅ Verify conversion format is supported
- ✅ Check file size limits

### TURN Server Issues:
- ✅ Test with different TURN servers
- ✅ Verify credentials are correct
- ✅ Check firewall isn't blocking TURN ports
- ✅ Try both TCP and UDP protocols

---

**Need help?** Check the main `PRODUCTION_DEPLOYMENT_GUIDE.md` or Firebase Functions setup guide.

**Last Updated:** November 2, 2025
