#!/bin/bash

# FLAIRE Sound Setup Script
# This script helps you set up sounds for the FLAIRE app

echo "🎵 FLAIRE Sound Setup Script"
echo "=============================="

# Check if we're in the right directory
if [ ! -f "pubspec.yaml" ]; then
    echo "❌ Please run this script from the FLAIRE project root directory"
    exit 1
fi

echo "🎵 Setting up sounds for FLAIRE app..."

# Create scripts directory if it doesn't exist
mkdir -p scripts

# Make scripts executable
chmod +x scripts/*.py

echo "✅ Scripts are ready!"

echo ""
echo "🎵 Sound Setup Options:"
echo "======================="
echo ""
echo "1. 🎵 Use Placeholder Sounds (Already Done)"
echo "   - Silent MP3 files that work with the app"
echo "   - Haptic feedback will work immediately"
echo "   - Good for testing and development"
echo ""
echo "2. 🆓 Download Free Sounds from Freesound.org"
echo "   - Get free API key: https://freesound.org/apiv2/apply/"
echo "   - Set environment variable: export FREESOUND_API_KEY=your_key"
echo "   - Run: python3 scripts/download_freesound.py"
echo ""
echo "3. 🤖 Generate AI Sounds"
echo "   - Use AI tools like Mubert, AIVA, or Soundraw"
echo "   - Generate custom sounds for your app"
echo "   - Replace placeholder files with generated ones"
echo ""
echo "4. 🎨 Create Your Own Sounds"
echo "   - Record sounds with your phone/computer"
echo "   - Use audio editing software like Audacity"
echo "   - Replace placeholder files with your recordings"
echo ""
echo "5. 🛒 Buy Professional Sound Packs"
echo "   - Purchase from sites like AudioJungle, Zapsplat"
echo "   - High-quality, professional sounds"
echo "   - Replace placeholder files with purchased sounds"
echo ""

# Check if sounds directory exists and has files
if [ -d "assets/sounds" ]; then
    sound_count=$(find assets/sounds -name "*.mp3" | wc -l)
    echo "📊 Current Status:"
    echo "   - Sound files: $sound_count"
    echo "   - Categories: $(ls assets/sounds | wc -l)"
    echo ""
fi

echo "🎯 Next Steps:"
echo "=============="
echo "1. Test the app - sounds will work with haptic feedback"
echo "2. Choose a sound option above"
echo "3. Replace placeholder files with real sounds"
echo "4. Test sounds in the app settings"
echo ""
echo "💡 Pro Tips:"
echo "- Keep sound files under 100KB for best performance"
echo "- Use 44.1kHz, 16-bit MP3 format"
echo "- Test sounds on different devices"
echo "- Consider user accessibility preferences"
echo ""
echo "✅ Sound system is ready to use!"
echo "🎵 Happy coding with FLAIRE!"
