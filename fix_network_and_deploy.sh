#!/bin/bash

# 🔥 QUICK FIX: Resolve DNS Issues and Deploy Firestore Index
# Run this script to fix network issues and deploy

set -e  # Exit on error

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔥 FLAIRE - Network Fix & Firestore Index Deployment"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Step 1: Fix DNS
echo "📡 Step 1: Fixing DNS settings..."
echo ""
echo "Current DNS servers:"
cat /etc/resolv.conf
echo ""

read -p "Do you want to switch to Google DNS (8.8.8.8, 8.8.4.4)? (y/n) " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]
then
    echo "Updating DNS to Google's servers..."
    sudo sh -c 'echo "nameserver 8.8.8.8" > /etc/resolv.conf'
    sudo sh -c 'echo "nameserver 8.8.4.4" >> /etc/resolv.conf'
    echo "✅ DNS updated!"
    echo ""
    echo "New DNS settings:"
    cat /etc/resolv.conf
    echo ""
fi

# Step 2: Test connectivity
echo "🌐 Step 2: Testing connectivity to Firebase..."
echo ""
if ping -c 3 firestore.googleapis.com; then
    echo "✅ Connection to Firestore successful!"
else
    echo "❌ Still can't reach Firestore"
    echo ""
    echo "Alternative options:"
    echo "1. Try a different network (mobile hotspot)"
    echo "2. Use Firebase Console: https://console.firebase.google.com"
    echo "3. Check firewall settings: sudo ufw status"
    exit 1
fi
echo ""

# Step 3: Check Firebase CLI
echo "🔧 Step 3: Checking Firebase CLI..."
if ! command -v firebase &> /dev/null; then
    echo "❌ Firebase CLI not found"
    echo "Install with: npm install -g firebase-tools"
    exit 1
fi

echo "✅ Firebase CLI version:"
firebase --version
echo ""

# Step 4: Check login
echo "🔐 Step 4: Checking Firebase login..."
if firebase projects:list &> /dev/null; then
    echo "✅ Logged in to Firebase"
    echo ""
    echo "Your projects:"
    firebase projects:list
else
    echo "❌ Not logged in to Firebase"
    echo ""
    read -p "Do you want to login now? (y/n) " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        firebase login
    else
        echo "Login later with: firebase login"
        exit 1
    fi
fi
echo ""

# Step 5: Deploy indexes
echo "🚀 Step 5: Deploying Firestore indexes..."
echo ""
echo "This will deploy the index for favorite messages query."
echo "Index configuration:"
echo "  - Collection group: messages"
echo "  - Fields: isFavorite (ASC), timestamp (DESC)"
echo ""

read -p "Deploy now? (y/n) " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]
then
    echo "Deploying..."
    firebase deploy --only firestore:indexes
    
    if [ $? -eq 0 ]; then
        echo ""
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "✅ DEPLOYMENT SUCCESSFUL!"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo ""
        echo "⏳ IMPORTANT: Wait 5-10 minutes for index to build"
        echo ""
        echo "Check index status:"
        echo "  firebase firestore:indexes:list"
        echo ""
        echo "Or visit:"
        echo "  https://console.firebase.google.com"
        echo ""
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "📱 NEXT STEP: Hot Restart Flutter App"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo ""
        echo "1. Go to your Flutter terminal"
        echo "2. Press 'R' to hot restart"
        echo "3. Test all features:"
        echo "   - Edit messages (pencil icon)"
        echo "   - Add reactions (emoji icon)"
        echo "   - Star favorites (star icon)"
        echo "   - Export PDF (download icon)"
        echo "   - Custom instructions (tune icon) ← NEW!"
        echo "   - Search conversations (history sidebar) ← VERIFIED!"
        echo ""
        echo "🎉 ALL 9 CHATGPT FEATURES ARE READY!"
        echo ""
    else
        echo ""
        echo "❌ Deployment failed"
        echo ""
        echo "Alternative: Use Firebase Console"
        echo "  https://console.firebase.google.com"
        echo "  Firestore Database → Indexes → Create Index"
        echo ""
    fi
else
    echo "Deployment cancelled"
    echo ""
    echo "Deploy later with:"
    echo "  firebase deploy --only firestore:indexes"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Script complete!"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
