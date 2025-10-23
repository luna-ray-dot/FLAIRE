#!/bin/bash

# FLAIRE Notification Sounds Generator
# This script generates simple notification sounds using sox (Sound eXchange)

echo "🎵 Generating notification sounds for FLAIRE..."

# Check if sox is installed
if ! command -v sox &> /dev/null; then
    echo "❌ sox is not installed. Installing..."
    echo "On macOS: brew install sox"
    echo "On Ubuntu: sudo apt-get install sox libsox-fmt-all"
    exit 1
fi

# Create output directories
ANDROID_DIR="android/app/src/main/res/raw"
IOS_DIR="ios/Runner"

mkdir -p "$ANDROID_DIR"
mkdir -p "$IOS_DIR"

echo "📁 Created directories"

# Generate message_received.mp3 (gentle ping - 440Hz, 0.3s)
echo "🔊 Generating message_received..."
sox -n "$ANDROID_DIR/message_received.mp3" synth 0.3 sine 440 fade 0 0.3 0.1
sox -n "$IOS_DIR/message_received.aiff" synth 0.3 sine 440 fade 0 0.3 0.1

# Generate mention.mp3 (attention-grabbing - dual tone, 0.4s)
echo "🔊 Generating mention..."
sox -n "$ANDROID_DIR/mention.mp3" synth 0.2 sine 523 : synth 0.2 sine 659 fade 0 0.4 0.1
sox -n "$IOS_DIR/mention.aiff" synth 0.2 sine 523 : synth 0.2 sine 659 fade 0 0.4 0.1

# Generate achievement.mp3 (triumphant - ascending notes, 0.8s)
echo "🔊 Generating achievement..."
sox -n "$ANDROID_DIR/achievement.mp3" synth 0.2 sine 523 : synth 0.2 sine 659 : synth 0.2 sine 784 : synth 0.2 sine 1047 fade 0 0.8 0.2
sox -n "$IOS_DIR/achievement.aiff" synth 0.2 sine 523 : synth 0.2 sine 659 : synth 0.2 sine 784 : synth 0.2 sine 1047 fade 0 0.8 0.2

# Generate levelup.mp3 (victory - power chord, 1.0s)
echo "🔊 Generating levelup..."
sox -n "$ANDROID_DIR/levelup.mp3" synth 0.3 sine 392 : synth 0.3 sine 494 : synth 0.4 sine 523 fade 0 1.0 0.3
sox -n "$IOS_DIR/levelup.aiff" synth 0.3 sine 392 : synth 0.3 sine 494 : synth 0.4 sine 523 fade 0 1.0 0.3

# Generate alert.mp3 (urgent - oscillating, 0.6s)
echo "🔊 Generating alert..."
sox -n "$ANDROID_DIR/alert.mp3" synth 0.15 sine 880 : synth 0.15 sine 440 : synth 0.15 sine 880 : synth 0.15 sine 440 fade 0 0.6 0.1
sox -n "$IOS_DIR/alert.aiff" synth 0.15 sine 880 : synth 0.15 sine 440 : synth 0.15 sine 880 : synth 0.15 sine 440 fade 0 0.6 0.1

# Generate notification.mp3 (general - pleasant chime, 0.5s)
echo "🔊 Generating notification..."
sox -n "$ANDROID_DIR/notification.mp3" synth 0.3 sine 659 : synth 0.2 sine 784 fade 0 0.5 0.2
sox -n "$IOS_DIR/notification.aiff" synth 0.3 sine 659 : synth 0.2 sine 784 fade 0 0.5 0.2

echo ""
echo "✅ All notification sounds generated successfully!"
echo ""
echo "📁 Android sounds: $ANDROID_DIR/"
echo "📁 iOS sounds: $IOS_DIR/"
echo ""
echo "🎯 Next steps:"
echo "1. Test the sounds by running the app"
echo "2. (Optional) Replace with professional sounds from:"
echo "   - https://www.zapsplat.com/"
echo "   - https://freesound.org/"
echo "   - https://notificationsounds.com/"
echo ""
echo "3. For iOS, add the .aiff files to Xcode:"
echo "   - Open ios/Runner.xcworkspace"
echo "   - Right-click Runner → Add Files to Runner"
echo "   - Select all .aiff files from $IOS_DIR/"
echo "   - Check 'Copy items if needed'"
echo ""
echo "🔧 To regenerate sounds, run: ./generate_sounds.sh"
