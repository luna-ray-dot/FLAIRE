#!/bin/bash

# 🚀 Quick Deployment Script for Server-Only Architecture

echo "═══════════════════════════════════════════════════════"
echo "🚀 Deploying Server-Only Image Generation Architecture"
echo "═══════════════════════════════════════════════════════"
echo ""

cd "$(dirname "$0")/functions"

# Step 1: Check if Firebase CLI is installed
echo "📋 Step 1/4: Checking Firebase CLI..."
if ! command -v firebase &> /dev/null; then
    echo "❌ Firebase CLI not found!"
    echo "   Install it: npm install -g firebase-tools"
    exit 1
fi
echo "✅ Firebase CLI found"
echo ""

# Step 2: Install dependencies
echo "📦 Step 2/4: Installing dependencies..."
npm install
if [ $? -ne 0 ]; then
    echo "❌ npm install failed!"
    exit 1
fi
echo "✅ Dependencies installed"
echo ""

# Step 3: Check OpenAI API key configuration
echo "🔑 Step 3/4: Checking OpenAI API key..."
OPENAI_KEY=$(firebase functions:config:get openai.key 2>/dev/null)
if [ -z "$OPENAI_KEY" ] || [ "$OPENAI_KEY" = "null" ]; then
    echo "⚠️  OpenAI API key not set!"
    echo ""
    echo "   Please set it with:"
    echo "   firebase functions:config:set openai.key=\"sk-proj-YOUR_KEY_HERE\""
    echo ""
    read -p "   Have you set the key? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "❌ Deployment cancelled. Please set the API key first."
        exit 1
    fi
else
    echo "✅ OpenAI API key is configured"
fi
echo ""

# Step 4: Deploy the function
echo "☁️  Step 4/4: Deploying openaiGenerateImage function..."
firebase deploy --only functions:openaiGenerateImage

if [ $? -eq 0 ]; then
    echo ""
    echo "═══════════════════════════════════════════════════════"
    echo "✅ Deployment Successful!"
    echo "═══════════════════════════════════════════════════════"
    echo ""
    echo "📝 Next Steps:"
    echo ""
    echo "1. ✅ Fix OpenAI Billing (CRITICAL):"
    echo "   → https://platform.openai.com/account/billing"
    echo "   → Add payment method"
    echo "   → Set limit: \$10-\$20/month"
    echo ""
    echo "2. 🧪 Test in Flutter App:"
    echo "   → flutter run"
    echo "   → Press 'R' for hot restart"
    echo "   → Type: 'generate image of a cow'"
    echo ""
    echo "3. 📊 Monitor Logs:"
    echo "   → Firebase Console → Functions → Logs"
    echo "   → Look for: '🎨 OpenAI Image Generation Request'"
    echo ""
    echo "4. 🔍 Troubleshooting:"
    echo "   → Check ⚡_SERVER_ONLY_ARCHITECTURE_COMPLETE.md"
    echo ""
else
    echo ""
    echo "═══════════════════════════════════════════════════════"
    echo "❌ Deployment Failed"
    echo "═══════════════════════════════════════════════════════"
    echo ""
    echo "Common issues:"
    echo "1. Not logged in: firebase login"
    echo "2. Wrong project: firebase use <project-id>"
    echo "3. Insufficient permissions: Check Firebase IAM"
    echo ""
    exit 1
fi
