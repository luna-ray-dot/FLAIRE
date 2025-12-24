#!/bin/bash

# ============================================================================
# ⚡ DEPLOY IMAGE GENERATION FUNCTIONS
# ============================================================================

set -e  # Exit on error

echo "🚀 Starting Image Generation Functions Deployment..."
echo ""

# Navigate to functions directory
cd "$(dirname "$0")/functions"

echo "📦 Installing dependencies..."
npm install

echo ""
echo "🔨 Building TypeScript..."
npm run build

echo ""
echo "🚀 Deploying Image Generation Functions..."
echo "   - geminiGenerateImage"
echo "   - generateImageWithImagen"
echo ""

firebase deploy --only functions:geminiGenerateImage,functions:generateImageWithImagen

echo ""
echo "✅ Deployment complete!"
echo "👉 Now restart your Flutter app to test image generation."
