#!/bin/bash

# ============================================================================
# Deploy Firestore Indexes
# ============================================================================

set -e  # Exit on error

echo "🔍 Starting Firestore Indexes Deployment..."
echo ""

# Navigate to project root
cd "$(dirname "$0")"

echo "📋 Validating firestore.indexes.json..."
if [ ! -f "firestore.indexes.json" ]; then
  echo "❌ Error: firestore.indexes.json not found!"
  exit 1
fi

# Validate JSON
if command -v python3 &> /dev/null; then
  python3 -m json.tool firestore.indexes.json > /dev/null 2>&1
  if [ $? -eq 0 ]; then
    echo "✅ JSON is valid"
  else
    echo "❌ JSON validation failed!"
    exit 1
  fi
fi

echo ""
echo "🚀 Deploying indexes to Firebase..."
firebase deploy --only firestore:indexes

echo ""
echo "✅ Indexes deployment initiated!"
echo ""
echo "⚠️  IMPORTANT: Index creation takes time (5-30 minutes)"
echo ""
echo "📊 Check index status:"
echo "   Firebase Console → Firestore → Indexes"
echo "   Or run: firebase firestore:indexes"
echo ""
echo "🔍 Indexes being created:"
echo "   - marketplace_items (3 composite indexes)"
echo "   - escrow_transactions (2 composite indexes)"
echo "   - plagiarism_flags (1 composite index)"
echo "   - refund_requests (1 composite index)"
echo "   - marketplace_access (1 composite index)"
echo "   - study_groups (1 composite index)"
echo "   - group_resources (2 composite indexes)"
echo "   - social_rate_limits (2 composite indexes)"
echo ""
echo "Total: 13 new composite indexes"
echo ""
