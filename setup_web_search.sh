#!/bin/bash

# 🚀 Quick Setup Script for Web Search Feature
# This script helps you configure the Gemini API key for web search

echo "================================================"
echo "🔍 FLAIRE Web Search Setup"
echo "================================================"
echo ""

# Check if .env file exists
if [ -f ".env" ]; then
    echo "✅ .env file found"
    
    # Check if GEMINI_API_KEY is already set
    if grep -q "^GEMINI_API_KEY=" .env; then
        current_key=$(grep "^GEMINI_API_KEY=" .env | cut -d '=' -f2)
        if [ -n "$current_key" ] && [ "$current_key" != "your_gemini_api_key_here" ] && [ "$current_key" != "YOUR_GEMINI_API_KEY_HERE" ]; then
            echo "✅ Gemini API key is already configured"
            echo ""
            echo "Current key: ${current_key:0:10}..."
            echo ""
            read -p "Do you want to update it? (y/N): " update_key
            if [ "$update_key" != "y" ] && [ "$update_key" != "Y" ]; then
                echo ""
                echo "✅ Setup complete - no changes made"
                exit 0
            fi
        fi
    fi
else
    echo "⚠️  .env file not found - creating from .env.example..."
    
    if [ -f ".env.example" ]; then
        cp .env.example .env
        echo "✅ Created .env file"
    else
        echo "❌ .env.example not found!"
        echo "Please create .env manually"
        exit 1
    fi
fi

echo ""
echo "================================================"
echo "📝 Get Your FREE Gemini API Key"
echo "================================================"
echo ""
echo "1. Open: https://aistudio.google.com/app/apikey"
echo "2. Sign in with your Google account"
echo "3. Click 'Create API Key'"
echo "4. Copy the key (starts with AIza...)"
echo ""
echo "================================================"
echo ""

read -p "Enter your Gemini API key: " api_key

if [ -z "$api_key" ]; then
    echo ""
    echo "❌ No API key provided - setup cancelled"
    exit 1
fi

# Update or add GEMINI_API_KEY in .env
if grep -q "^GEMINI_API_KEY=" .env; then
    # Update existing key
    sed -i "s|^GEMINI_API_KEY=.*|GEMINI_API_KEY=$api_key|" .env
    echo "✅ Updated GEMINI_API_KEY in .env"
else
    # Add new key
    echo "" >> .env
    echo "# Web Search Configuration" >> .env
    echo "GEMINI_API_KEY=$api_key" >> .env
    echo "✅ Added GEMINI_API_KEY to .env"
fi

echo ""
echo "================================================"
echo "✅ Setup Complete!"
echo "================================================"
echo ""
echo "Your Gemini API key has been configured."
echo ""
echo "Next steps:"
echo "1. Restart your Flutter app:"
echo "   flutter clean && flutter pub get && flutter run"
echo ""
echo "2. Test web search by typing:"
echo "   'search web for latest news'"
echo ""
echo "3. Or ask any question that needs current info:"
echo "   'what is the weather today'"
echo "   'who won the latest match'"
echo ""
echo "================================================"
echo ""
