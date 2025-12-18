#!/bin/bash

# ============================================================================
# Deploy Firestore Security Rules
# ============================================================================

set -e  # Exit on error

echo "🔒 Starting Firestore Security Rules Deployment..."
echo ""

# Navigate to project root
cd "$(dirname "$0")"

echo "📋 Validating firestore.rules..."
if [ ! -f "firestore.rules" ]; then
  echo "❌ Error: firestore.rules not found!"
  exit 1
fi

echo "✅ Rules file found"
echo ""

echo "🚀 Deploying security rules to Firebase..."
firebase deploy --only firestore:rules

echo ""
echo "✅ Security rules deployment complete!"
echo ""
echo "🔍 New rules added:"
echo "   - escrow_transactions (buyer protection)"
echo "   - marketplace_access (purchase tracking)"
echo "   - refund_requests (refund system)"
echo "   - plagiarism_flags (admin only)"
echo "   - social_rate_limits (rate limiting)"
echo "   - group_resources (study materials)"
echo ""
echo "⚠️  IMPORTANT: Rules take effect immediately"
echo ""
echo "🧪 Test the rules:"
echo "   Firebase Console → Firestore → Rules → Rules Playground"
echo ""
echo "📊 Monitor rule usage:"
echo "   Firebase Console → Firestore → Usage"
echo ""
