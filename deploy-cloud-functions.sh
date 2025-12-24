#!/bin/bash

# ============================================================================
# Deploy Cloud Functions for Marketplace
# ============================================================================

set -e  # Exit on error

echo "🚀 Starting Cloud Functions Deployment..."
echo ""

# Navigate to functions directory
cd "$(dirname "$0")/functions"

echo "📦 Installing dependencies..."
npm install

echo ""
echo "🔨 Building TypeScript..."
npm run build

echo ""
echo "🚀 Deploying marketplace functions..."
firebase deploy --only functions:autoReleaseEscrow,functions:onItemApproved,functions:cleanRateLimits,functions:cleanOldRefundRequests,functions:manualReleaseEscrow,functions:manualPlagiarismCheck,functions:geminiGenerateImage,functions:generateImageWithImagen

echo ""
echo "✅ Deployment complete!"
echo ""
echo "📊 View functions:"
echo "   firebase functions:list"
echo ""
echo "📝 View logs:"
echo "   firebase functions:log --only autoReleaseEscrow"
echo ""
echo "🧪 Test manual triggers (in Dart app):"
echo '   final callable = FirebaseFunctions.instance.httpsCallable("manualReleaseEscrow");'
echo '   final result = await callable.call({"escrowId": "test_id"});'
echo ""
