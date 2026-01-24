#!/bin/bash
# Test Claude Model Availability
# This script tests if a Claude model is available via the API

echo "🔍 Testing Claude Model Availability"
echo "======================================"
echo ""

# Check if CLAUDE_API_KEY is set
if [ -z "$CLAUDE_API_KEY" ]; then
    echo "❌ CLAUDE_API_KEY not set in environment"
    echo "Looking for .env file..."
    if [ -f .env ]; then
        export $(cat .env | grep CLAUDE_API_KEY | xargs)
        echo "✅ Loaded from .env"
    else
        echo "❌ No .env file found"
        exit 1
    fi
fi

echo "🔑 API Key: ${CLAUDE_API_KEY:0:20}..."
echo ""

# Test models
models=(
    "claude-sonnet-4-20250514"
    "claude-3-5-sonnet-20240620"
    "claude-3-5-sonnet-20241022"
    "claude-3-opus-20240229"
)

for model in "${models[@]}"; do
    echo "📡 Testing model: $model"
    
    response=$(curl -s -w "\nHTTP_CODE:%{http_code}" \
        https://api.anthropic.com/v1/messages \
        -H "x-api-key: $CLAUDE_API_KEY" \
        -H "anthropic-version: 2023-06-01" \
        -H "content-type: application/json" \
        -d "{
            \"model\": \"$model\",
            \"max_tokens\": 10,
            \"messages\": [{\"role\": \"user\", \"content\": \"test\"}]
        }")
    
    http_code=$(echo "$response" | grep "HTTP_CODE:" | cut -d: -f2)
    body=$(echo "$response" | sed '/HTTP_CODE:/d')
    
    if [ "$http_code" = "200" ]; then
        echo "   ✅ Status: 200 OK - Model AVAILABLE"
    elif [ "$http_code" = "404" ]; then
        echo "   ❌ Status: 404 - Model NOT FOUND"
        error_msg=$(echo "$body" | grep -o '"message":"[^"]*"' | cut -d'"' -f4)
        echo "   💬 Error: $error_msg"
    else
        echo "   ⚠️  Status: $http_code"
        echo "   Response: $(echo "$body" | head -c 100)"
    fi
    echo ""
done

echo "======================================"
echo "✅ Test Complete"
