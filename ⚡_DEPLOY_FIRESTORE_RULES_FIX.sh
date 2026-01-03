#!/bin/bash

# ⚡ CRITICAL FIRESTORE RULES DEPLOYMENT
# Fixes permission denied errors for flashcards and background processing

echo "🔥 Deploying critical Firestore rules fixes..."
echo "📋 Fixed issues:"
echo "   - flashcards/{userId}/cards/{cardId} subcollection access"
echo "   - study_material_processing collection permissions"
echo "   - processing_progress collection permissions"
echo ""

# Check if Firebase CLI is available
if ! command -v firebase &> /dev/null; then
    echo "❌ Firebase CLI not found. Installing..."
    npm install -g firebase-tools
fi

# Deploy the rules
echo "🚀 Deploying Firestore security rules..."
firebase deploy --only firestore:rules

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ Firestore rules deployed successfully!"
    echo "🔧 The following collections now have proper access:"
    echo "   - flashcards/{userId}/cards/{cardId}"
    echo "   - study_material_processing"
    echo "   - processing_progress"
    echo ""
    echo "🔄 Please restart your app to clear any cached permission errors."
    echo "⚡ Background processing should now work correctly!"
else
    echo "❌ Deployment failed. Please check your Firebase configuration."
    exit 1
fi
