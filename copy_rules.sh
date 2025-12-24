#!/bin/bash

# Copy firestore.rules to clipboard for easy pasting into Firebase Console

echo "📋 Copying firestore.rules to clipboard..."

if command -v xclip &> /dev/null; then
    cat /home/kali/Desktop/FLAIREmmmm/firestore.rules | xclip -selection clipboard
    echo "✅ Rules copied to clipboard!"
    echo ""
    echo "🌐 Now open:"
    echo "https://console.firebase.google.com/project/maxx-a1e63/firestore/rules"
    echo ""
    echo "📝 Then:"
    echo "1. Ctrl+A (select all)"
    echo "2. Ctrl+V (paste)"
    echo "3. Click 'Publish'"
elif command -v xsel &> /dev/null; then
    cat /home/kali/Desktop/FLAIREmmmm/firestore.rules | xsel --clipboard
    echo "✅ Rules copied to clipboard!"
    echo ""
    echo "🌐 Now open:"
    echo "https://console.firebase.google.com/project/maxx-a1e63/firestore/rules"
    echo ""
    echo "📝 Then:"
    echo "1. Ctrl+A (select all)"
    echo "2. Ctrl+V (paste)"
    echo "3. Click 'Publish'"
else
    echo "⚠️  xclip or xsel not found. Installing xclip..."
    sudo apt-get install -y xclip
    cat /home/kali/Desktop/FLAIREmmmm/firestore.rules | xclip -selection clipboard
    echo "✅ Rules copied to clipboard!"
    echo ""
    echo "🌐 Now open:"
    echo "https://console.firebase.google.com/project/maxx-a1e63/firestore/rules"
    echo ""
    echo "📝 Then:"
    echo "1. Ctrl+A (select all)"
    echo "2. Ctrl+V (paste)"
    echo "3. Click 'Publish'"
fi

echo ""
echo "🔥 After publishing, check the index URLs in:"
echo "⚡_START_HERE_3_STEPS.md"
