#!/bin/bash

# FLAIRE - OpenAI Spending Limits Setup Guide
# This script helps set up OpenAI spending limits and monitoring

set -e

echo "═══════════════════════════════════════════════════════════"
echo "  FLAIRE - OpenAI Spending Limits Configuration"
echo "═══════════════════════════════════════════════════════════"
echo ""

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Load API key from .env
if [ -f ".env.development" ]; then
    OPENAI_API_KEY=$(grep "^OPENAI_API_KEY=" .env.development | cut -d '=' -f2)
fi

if [ -z "$OPENAI_API_KEY" ]; then
    echo -e "${YELLOW}⚠️  OpenAI API key not found in .env.development${NC}"
    echo ""
    exit 1
fi

echo "✅ API Key found: ${OPENAI_API_KEY:0:20}..."
echo ""

# Step 1: Verify API key works
echo "📋 Step 1: Verifying API key..."
echo "────────────────────────────────────────────────────────────"
RESPONSE=$(curl -s -w "%{http_code}" -o /tmp/openai_models.json \
    "https://api.openai.com/v1/models" \
    -H "Authorization: Bearer $OPENAI_API_KEY")

if [ "$RESPONSE" = "200" ]; then
    echo -e "${GREEN}✅ API key is valid${NC}"
    
    # Check if gpt-4-turbo-preview is available
    if grep -q "gpt-4-turbo-preview" /tmp/openai_models.json; then
        echo -e "${GREEN}✅ GPT-4 Turbo model available${NC}"
    else
        echo -e "${YELLOW}⚠️  GPT-4 Turbo not found (may need API upgrade)${NC}"
    fi
else
    echo -e "${YELLOW}⚠️  API key verification failed (HTTP $RESPONSE)${NC}"
fi
echo ""

# Step 2: Check current usage
echo "📋 Step 2: Checking current usage..."
echo "────────────────────────────────────────────────────────────"
USAGE_RESPONSE=$(curl -s -w "%{http_code}" -o /tmp/openai_usage.json \
    "https://api.openai.com/v1/usage?date=$(date +%Y-%m-%d)" \
    -H "Authorization: Bearer $OPENAI_API_KEY" 2>/dev/null)

if [ "$USAGE_RESPONSE" = "200" ]; then
    echo -e "${GREEN}✅ Usage data retrieved${NC}"
    echo ""
    echo "Note: Detailed usage available at:"
    echo "  https://platform.openai.com/usage"
else
    echo -e "${YELLOW}⚠️  Usage endpoint unavailable (use dashboard instead)${NC}"
fi
echo ""

# Step 3: Cost calculations
echo "📋 Step 3: Cost Estimates"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "GPT-4 Turbo Pricing:"
echo "  • Input:  \$0.01 per 1K tokens"
echo "  • Output: \$0.03 per 1K tokens"
echo ""
echo "Current FLAIRE Configuration:"
echo "  • Avg Question: ~200 tokens input"
echo "  • Avg Response: ~800 tokens output"
echo "  • Cost per question: ~\$0.026"
echo ""
echo "Monthly Estimates:"
echo "┌────────────────────────────────────────────────────────┐"
echo "│ Students │ Questions/Student │ Total Cost │ Per Student │"
echo "├────────────────────────────────────────────────────────┤"
echo "│   100    │        15         │   ~\$39    │   \$0.39    │"
echo "│   500    │        15         │   ~\$195   │   \$0.39    │"
echo "│  1,000   │        15         │   ~\$390   │   \$0.39    │"
echo "│  1,000   │        30         │   ~\$780   │   \$0.78    │"
echo "└────────────────────────────────────────────────────────┘"
echo ""
echo "✅ Rate Limiting Active:"
echo "  • 3-second cooldown between questions"
echo "  • 30 questions/hour max per user"
echo "  • Avg realistic usage: 15 questions/student/month"
echo ""

# Step 4: Recommended spending limits
echo "📋 Step 4: Recommended Spending Limits"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "For 1,000 students (15 questions/month each):"
echo ""
echo "🎯 Hard Limit:    \$500/month"
echo "   └─ Safety net, allows for spikes"
echo ""
echo "📧 Soft Alerts:"
echo "   • \$100  (20%) - Early warning"
echo "   • \$250  (50%) - Mid-month check"
echo "   • \$400  (80%) - Approaching limit"
echo "   • \$475  (95%) - Critical alert"
echo ""
echo "📅 Daily Limit:   \$50/day"
echo "   └─ ~1,900 questions/day = abuse detection"
echo ""

# Step 5: Manual setup instructions
echo "📋 Step 5: Setting Up Limits (Manual Steps)"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "OpenAI doesn't provide API for setting limits, so you must:"
echo ""
echo "1️⃣  Go to OpenAI Platform:"
echo -e "   ${BLUE}https://platform.openai.com/account/billing/limits${NC}"
echo ""
echo "2️⃣  Set Hard Limit:"
echo "   • Monthly hard limit: \$500"
echo "   • Enable notifications: Yes"
echo "   • Notification email: admin@flaireapp.org"
echo ""
echo "3️⃣  Set Up Alerts:"
echo "   • \$100 - 20% alert"
echo "   • \$250 - 50% alert"
echo "   • \$400 - 80% alert"
echo "   • \$475 - 95% alert"
echo ""
echo "4️⃣  Optional - Daily Limits:"
echo "   • Daily spending cap: \$50"
echo "   • Alert at: \$40"
echo ""
echo "5️⃣  Payment Method:"
echo "   • Add credit card (required)"
echo "   • Set auto-recharge: OFF (manual control)"
echo ""

# Step 6: Monitoring setup
echo "📋 Step 6: Cost Monitoring"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "Dashboard Links:"
echo -e "  • Usage: ${BLUE}https://platform.openai.com/usage${NC}"
echo -e "  • Billing: ${BLUE}https://platform.openai.com/account/billing${NC}"
echo -e "  • Limits: ${BLUE}https://platform.openai.com/account/billing/limits${NC}"
echo ""
echo "Recommended Monitoring Schedule:"
echo "  📅 Daily (Week 1):     Check usage & costs"
echo "  📅 Every 3 days (Week 2-4): Monitor trends"
echo "  📅 Weekly (Month 2+):   Regular check-in"
echo ""

# Step 7: Emergency shutdown
echo "📋 Step 7: Emergency Cost Controls"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "If costs spike unexpectedly:"
echo ""
echo "Option 1: Disable AI in App"
echo "  • Edit: lib/services/advanced_ai_service.dart"
echo "  • Change: static const bool _aiEnabled = false;"
echo ""
echo "Option 2: Environment Variable"
echo "  • Edit: .env.development"
echo "  • Set: AI_TUTOR_ENABLED=false"
echo ""
echo "Option 3: Revoke API Key"
echo -e "  • Go to: ${BLUE}https://platform.openai.com/api-keys${NC}"
echo "  • Click: Revoke on the active key"
echo "  • Note: Will show placeholder responses"
echo ""

# Step 8: Testing limits
echo "📋 Step 8: Testing Your Setup"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "After setting limits, test:"
echo ""
echo "1. Ask a question in the app"
echo "2. Check OpenAI usage dashboard"
echo "3. Verify cost tracking works"
echo "4. Test rate limiting (30 questions)"
echo "5. Verify email alerts work"
echo ""

# Step 9: Create monitoring script
echo "📋 Step 9: Creating Monitoring Script"
echo "────────────────────────────────────────────────────────────"

cat > check_openai_usage.sh << 'EOF'
#!/bin/bash
# Quick script to check OpenAI usage

OPENAI_API_KEY=$(grep "^OPENAI_API_KEY=" .env.development | cut -d '=' -f2)

echo "Checking OpenAI usage..."
curl -s "https://api.openai.com/v1/usage?date=$(date +%Y-%m-%d)" \
    -H "Authorization: Bearer $OPENAI_API_KEY" | jq '.'

echo ""
echo "Dashboard: https://platform.openai.com/usage"
EOF

chmod +x check_openai_usage.sh

echo -e "${GREEN}✅ Created check_openai_usage.sh${NC}"
echo ""
echo "Run anytime with: ./check_openai_usage.sh"
echo ""

# Summary
echo "═══════════════════════════════════════════════════════════"
echo "  ✅ Setup Guide Complete!"
echo "═══════════════════════════════════════════════════════════"
echo ""
echo "Next Steps:"
echo "  1. ✅ Visit https://platform.openai.com/account/billing/limits"
echo "  2. ✅ Set hard limit to \$500/month"
echo "  3. ✅ Configure 4 alert thresholds"
echo "  4. ✅ Set daily limit to \$50"
echo "  5. ✅ Add payment method"
echo "  6. ✅ Test with a question in the app"
echo "  7. ✅ Monitor usage for first week daily"
echo ""
echo "Monitoring:"
echo "  • Run: ./check_openai_usage.sh"
echo "  • Dashboard: https://platform.openai.com/usage"
echo ""
echo "Emergency Shutdown:"
echo "  • Set AI_TUTOR_ENABLED=false in .env.development"
echo "  • Or revoke API key at dashboard"
echo ""
