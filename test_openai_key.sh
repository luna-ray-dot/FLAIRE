#!/bin/bash

# 🧪 Quick OpenAI API Key Test Script
# Tests DALL·E 3 API access outside the Flutter app

echo "═══════════════════════════════════════════════════════"
echo "🧪 Testing OpenAI DALL·E 3 API Access"
echo "═══════════════════════════════════════════════════════"
echo ""

# Navigate to project directory
cd "$(dirname "$0")"

# Extract API key from .env.development
echo "📋 Reading API key from .env.development..."
OPENAI_KEY=$(grep "^OPENAI_API_KEY=" .env.development 2>/dev/null | cut -d= -f2 | tr -d ' \t\r\n')

if [ -z "$OPENAI_KEY" ]; then
    echo "❌ ERROR: OPENAI_API_KEY not found in .env.development"
    echo "   Please add your OpenAI API key to .env.development"
    exit 1
fi

echo "✅ API key found: ${OPENAI_KEY:0:10}..."
echo ""
echo "🚀 Testing DALL·E 3 image generation..."
echo "   Prompt: 'A simple red apple'"
echo "   Size: 1024x1024"
echo "   Quality: hd"
echo ""

# Test DALL·E 3 API
RESPONSE=$(curl -s -w "\n%{http_code}" https://api.openai.com/v1/images/generations \
  -H "Authorization: Bearer $OPENAI_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "dall-e-3",
    "prompt": "A simple red apple",
    "size": "1024x1024",
    "quality": "hd",
    "response_format": "b64_json"
  }')

# Extract status code and body
HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
BODY=$(echo "$RESPONSE" | head -n-1)

echo "═══════════════════════════════════════════════════════"
echo "📊 API Response"
echo "═══════════════════════════════════════════════════════"
echo "Status Code: $HTTP_CODE"
echo ""

case $HTTP_CODE in
    200)
        echo "✅ SUCCESS! DALL·E 3 API is working correctly!"
        echo ""
        echo "   Your API key has proper permissions."
        echo "   Image generation should work in the app."
        echo ""
        # Check if response has b64_json
        if echo "$BODY" | grep -q "b64_json"; then
            echo "✅ Response contains base64 image data"
        fi
        ;;
    401)
        echo "❌ AUTHENTICATION ERROR (401)"
        echo ""
        echo "   Possible causes:"
        echo "   - API key is invalid"
        echo "   - API key has expired"
        echo "   - API key format is incorrect"
        echo ""
        echo "   Solutions:"
        echo "   1. Check OpenAI Dashboard: https://platform.openai.com/api-keys"
        echo "   2. Generate a new API key"
        echo "   3. Update .env.development with the new key"
        echo ""
        echo "Error details:"
        echo "$BODY" | python3 -m json.tool 2>/dev/null || echo "$BODY"
        ;;
    403)
        echo "❌ PERMISSION ERROR (403)"
        echo ""
        echo "   Possible causes:"
        echo "   - API key is restricted to text models only"
        echo "   - Organization settings block image generation"
        echo "   - Project permissions don't include images"
        echo ""
        echo "   Solutions:"
        echo "   1. Go to: https://platform.openai.com/api-keys"
        echo "   2. Check your key's 'Permissions'"
        echo "   3. Ensure 'Images' is enabled"
        echo "   4. Create a new unrestricted key if needed"
        echo ""
        echo "Error details:"
        echo "$BODY" | python3 -m json.tool 2>/dev/null || echo "$BODY"
        ;;
    429)
        echo "❌ RATE LIMIT ERROR (429)"
        echo ""
        echo "   Possible causes:"
        echo "   - Too many requests in short time"
        echo "   - Daily/monthly quota exceeded"
        echo "   - Payment method issue"
        echo ""
        echo "   Solutions:"
        echo "   1. Wait a few minutes and try again"
        echo "   2. Check billing: https://platform.openai.com/account/billing"
        echo "   3. Increase quota limits if needed"
        echo ""
        echo "Error details:"
        echo "$BODY" | python3 -m json.tool 2>/dev/null || echo "$BODY"
        ;;
    500|502|503|504)
        echo "❌ SERVER ERROR ($HTTP_CODE)"
        echo ""
        echo "   OpenAI's servers are experiencing issues."
        echo "   This is NOT a problem with your setup."
        echo ""
        echo "   Solutions:"
        echo "   1. Wait a few minutes and try again"
        echo "   2. Check status: https://status.openai.com"
        echo ""
        ;;
    *)
        echo "❌ UNEXPECTED ERROR ($HTTP_CODE)"
        echo ""
        echo "Error details:"
        echo "$BODY" | python3 -m json.tool 2>/dev/null || echo "$BODY"
        ;;
esac

echo "═══════════════════════════════════════════════════════"
echo ""

if [ "$HTTP_CODE" = "200" ]; then
    echo "🎉 Next step: Test in the Flutter app!"
    echo ""
    echo "   1. Hot restart: flutter run (then press 'R')"
    echo "   2. Navigate to AI Chat"
    echo "   3. Type: 'generate image of a cow'"
    echo "   4. Watch the enhanced logs"
    exit 0
else
    echo "🔧 Next step: Fix the issue above, then run this test again"
    echo ""
    echo "   ./test_openai_key.sh"
    exit 1
fi
