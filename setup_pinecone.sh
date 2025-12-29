#!/bin/bash

# ⚡ PINECONE SETUP: QUICK COMMANDS
# Copy-paste these commands to setup Pinecone in 11 minutes!

echo "╔══════════════════════════════════════════════════════════════╗"
echo "║                                                              ║"
echo "║      ⚡ PINECONE PRODUCTION SETUP - QUICK START ⚡          ║"
echo "║                                                              ║"
echo "╚══════════════════════════════════════════════════════════════╝"
echo ""

# ============================================================================
# STEP 1: CHECK IF .env EXISTS
# ============================================================================

cd /home/kali/Desktop/FLAIREmmmm

if [ -f ".env" ]; then
    echo "✅ .env file exists!"
else
    echo "⚠️  .env file not found. Creating from template..."
    cp .env.example .env
    echo "✅ Created .env file from template!"
fi

echo ""

# ============================================================================
# STEP 2: CHECK CURRENT PINECONE CONFIGURATION
# ============================================================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📋 CURRENT PINECONE CONFIGURATION:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

if grep -q "PINECONE_API_KEY" .env; then
    echo "PINECONE_API_KEY:"
    grep "PINECONE_API_KEY" .env | head -1
    
    echo "PINECONE_ENVIRONMENT:"
    grep "PINECONE_ENVIRONMENT" .env | head -1
    
    echo "PINECONE_INDEX_NAME:"
    grep "PINECONE_INDEX_NAME" .env | head -1
else
    echo "❌ PINECONE configuration not found in .env file!"
    echo ""
    echo "Add these lines to your .env file:"
    echo ""
    echo "PINECONE_API_KEY=your_pinecone_api_key_here"
    echo "PINECONE_ENVIRONMENT=gcp-starter"
    echo "PINECONE_INDEX_NAME=flaire-podcast-vectors"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# ============================================================================
# STEP 3: INSTRUCTIONS TO COMPLETE SETUP
# ============================================================================

echo "🚀 NEXT STEPS TO COMPLETE PINECONE SETUP:"
echo ""
echo "1️⃣  Go to Pinecone and create account:"
echo "   → https://app.pinecone.io/"
echo ""
echo "2️⃣  Create a new serverless index:"
echo "   Name:        flaire-podcast-vectors"
echo "   Dimensions:  768  ⚠️ MUST BE 768!"
echo "   Metric:      cosine"
echo "   Cloud:       GCP"
echo "   Region:      us-central1"
echo ""
echo "3️⃣  Get your API key:"
echo "   → Profile → API Keys → Copy API key"
echo ""
echo "4️⃣  Update .env file:"
echo "   → Open .env file in editor"
echo "   → Find PINECONE_API_KEY line"
echo "   → Replace 'your_pinecone_api_key_here' with your actual key"
echo "   → Save file"
echo ""
echo "5️⃣  Restart your Flutter app:"
echo "   → Stop app (press 'q' or Ctrl+C)"
echo "   → Run: flutter run"
echo ""
echo "6️⃣  Verify setup in console logs:"
echo "   → Look for: '✅ Pinecone ready for ultra-fast semantic search! ⚡'"
echo ""

# ============================================================================
# STEP 4: PROVIDE EDIT COMMAND
# ============================================================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📝 QUICK EDIT COMMAND:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "To edit .env file right now:"
echo ""
echo "nano .env"
echo ""
echo "Then find and update:"
echo "  PINECONE_API_KEY=your_pinecone_api_key_here"
echo ""
echo "Save with: Ctrl+O, Enter, Ctrl+X"
echo ""

# ============================================================================
# STEP 5: VERIFICATION COMMANDS
# ============================================================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ VERIFICATION COMMANDS:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "After updating .env, run these to verify:"
echo ""
echo "# 1. Check configuration:"
echo "grep PINECONE .env"
echo ""
echo "# 2. Restart app:"
echo "flutter run"
echo ""
echo "# 3. Watch logs for:"
echo "#    ✅ Pinecone ready for ultra-fast semantic search! ⚡"
echo "#    📤 Upserting X vectors to Pinecone"
echo "#    🔍 Querying Pinecone"
echo "#    ✅ Found X similar chunks in 5ms!"
echo ""

# ============================================================================
# STEP 6: EXPECTED PERFORMANCE
# ============================================================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "⚡ EXPECTED PERFORMANCE AFTER SETUP:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Before Pinecone:"
echo "  Vector Search:      5-10 seconds"
echo "  Scalability:        Limited (RAM-based)"
echo "  Concurrent Users:   Low"
echo ""
echo "After Pinecone:"
echo "  Vector Search:      5-50ms (1000× faster! ⚡)"
echo "  Scalability:        Unlimited (cloud-based)"
echo "  Concurrent Users:   100+ simultaneous"
echo ""

# ============================================================================
# STEP 7: COST ESTIMATE
# ============================================================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "💰 COST ESTIMATE:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Free Tier (No credit card required):"
echo "  ✅ 1 serverless index"
echo "  ✅ 100,000 vectors"
echo "  ✅ 10,000 queries/month"
echo "  ✅ Perfect for testing!"
echo ""
echo "Your Usage (estimated):"
echo "  100 podcasts/month = ~1,500 vectors"
echo "  Monthly queries    = ~500 queries"
echo "  Cost              = \$0.00 (FREE!) ✅"
echo ""

# ============================================================================
# STEP 8: TROUBLESHOOTING
# ============================================================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔧 TROUBLESHOOTING:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "If you see errors:"
echo ""
echo "❌ 'PINECONE_API_KEY not configured'"
echo "   → Update .env file with your API key"
echo "   → Restart app"
echo ""
echo "❌ 'Invalid Pinecone API key'"
echo "   → Check API key is correct (starts with 'pcsk_')"
echo "   → Generate new key at https://app.pinecone.io/"
echo ""
echo "❌ 'Index not found'"
echo "   → Check index name matches .env file"
echo "   → Index names are case-sensitive!"
echo ""
echo "❌ 'Dimension mismatch'"
echo "   → Delete index and recreate with 768 dimensions"
echo "   → Dimensions MUST be 768 for Gemini embeddings"
echo ""

# ============================================================================
# COMPLETION
# ============================================================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "📚 FULL GUIDE: See ⚡_PINECONE_SETUP_PRODUCTION_READY.md"
echo ""
echo "🎯 TIME REQUIRED: 11 minutes"
echo "🚀 RESULT: 1000× faster vector search!"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "✅ Ready to setup? Follow steps 1-6 above!"
echo ""
