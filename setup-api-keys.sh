#!/bin/bash

# 🔑 API Key Configuration Script
# Interactive script to configure API keys

PROJECT_DIR="/home/kali/Desktop/FLAIREmm"
ENV_FILE="$PROJECT_DIR/.env"

echo "╔═══════════════════════════════════════════════════════════════════════╗"
echo "║  🔑 API KEY CONFIGURATION                                             ║"
echo "╚═══════════════════════════════════════════════════════════════════════╝"
echo ""

# Check if .env already exists
if [ -f "$ENV_FILE" ]; then
    echo "⚠️  .env file already exists: $ENV_FILE"
    echo ""
    echo "Current contents:"
    cat "$ENV_FILE"
    echo ""
    
    read -p "Do you want to update it? (y/n): " update_choice
    if [ "$update_choice" != "y" ] && [ "$update_choice" != "Y" ]; then
        echo "Exiting without changes"
        exit 0
    fi
    
    # Backup existing file
    cp "$ENV_FILE" "$ENV_FILE.backup"
    echo "✅ Backup created: $ENV_FILE.backup"
    echo ""
fi

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  API Key Setup"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Read existing values if file exists
EXISTING_GEMINI=""
EXISTING_ELEVENLABS=""

if [ -f "$ENV_FILE" ]; then
    EXISTING_GEMINI=$(grep "^GEMINI_API_KEY=" "$ENV_FILE" | cut -d'=' -f2)
    EXISTING_ELEVENLABS=$(grep "^ELEVENLABS_API_KEY=" "$ENV_FILE" | cut -d'=' -f2)
fi

# Gemini API Key
echo "🤖 Google Gemini API Key"
echo "   Get your key at: https://aistudio.google.com/app/apikey"
echo ""
if [ -n "$EXISTING_GEMINI" ]; then
    echo "   Current: ${EXISTING_GEMINI:0:10}...${EXISTING_GEMINI: -4}"
    read -p "   Press Enter to keep current, or enter new key: " GEMINI_KEY
    if [ -z "$GEMINI_KEY" ]; then
        GEMINI_KEY="$EXISTING_GEMINI"
    fi
else
    read -p "   Enter API key: " GEMINI_KEY
fi

while [ -z "$GEMINI_KEY" ]; do
    echo "   ❌ Gemini API key is required"
    read -p "   Enter API key: " GEMINI_KEY
done

echo "   ✅ Gemini API key set"
echo ""

# ElevenLabs API Key
echo "🎙️  ElevenLabs API Key"
echo "   Get your key at: https://elevenlabs.io/app/settings/api-keys"
echo ""
if [ -n "$EXISTING_ELEVENLABS" ]; then
    echo "   Current: ${EXISTING_ELEVENLABS:0:10}...${EXISTING_ELEVENLABS: -4}"
    read -p "   Press Enter to keep current, or enter new key: " ELEVENLABS_KEY
    if [ -z "$ELEVENLABS_KEY" ]; then
        ELEVENLABS_KEY="$EXISTING_ELEVENLABS"
    fi
else
    read -p "   Enter API key: " ELEVENLABS_KEY
fi

while [ -z "$ELEVENLABS_KEY" ]; do
    echo "   ❌ ElevenLabs API key is required"
    read -p "   Enter API key: " ELEVENLABS_KEY
done

echo "   ✅ ElevenLabs API key set"
echo ""

# Write to .env file
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Writing Configuration"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

cat > "$ENV_FILE" << ENVEOF
# FLAIRE Podcast System - API Configuration
# Generated: $(date)

# Google Gemini API Key
# Get from: https://aistudio.google.com/app/apikey
GEMINI_API_KEY=$GEMINI_KEY

# ElevenLabs API Key (for text-to-speech)
# Get from: https://elevenlabs.io/app/settings/api-keys
ELEVENLABS_API_KEY=$ELEVENLABS_KEY
ENVEOF

echo "✅ Configuration saved to: $ENV_FILE"
echo ""

# Set permissions
chmod 600 "$ENV_FILE"
echo "✅ File permissions set (600 - owner read/write only)"
echo ""

# Verify
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Configuration Summary"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📄 File: $ENV_FILE"
echo ""
echo "🤖 Gemini API Key: ${GEMINI_KEY:0:10}...${GEMINI_KEY: -4}"
echo "🎙️  ElevenLabs API Key: ${ELEVENLABS_KEY:0:10}...${ELEVENLABS_KEY: -4}"
echo ""

# Add to .gitignore
GITIGNORE_FILE="$PROJECT_DIR/.gitignore"
if [ -f "$GITIGNORE_FILE" ]; then
    if ! grep -q "^\.env$" "$GITIGNORE_FILE"; then
        echo ".env" >> "$GITIGNORE_FILE"
        echo "✅ Added .env to .gitignore"
    else
        echo "✅ .env already in .gitignore"
    fi
else
    echo ".env" > "$GITIGNORE_FILE"
    echo "✅ Created .gitignore with .env entry"
fi

echo ""
echo "╔═══════════════════════════════════════════════════════════════════════╗"
echo "║  ✅ API KEYS CONFIGURED SUCCESSFULLY                                  ║"
echo "╚═══════════════════════════════════════════════════════════════════════╝"
echo ""
echo "⚠️  IMPORTANT: Keep these keys secure!"
echo "   - Never commit .env to version control"
echo "   - Don't share keys publicly"
echo "   - Regenerate if compromised"
echo ""
echo "🚀 Next steps:"
echo "   1. Test the app: flutter run"
echo "   2. Generate a podcast to verify API keys work"
echo ""
