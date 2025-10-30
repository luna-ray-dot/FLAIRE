#!/bin/bash

# FLAIRE Onboarding Debug Test Script
# This script helps test the onboarding flow and capture debug logs

echo "🔍 FLAIRE Onboarding Debug Test"
echo "================================"
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}Step 1: Hot Restart the Flutter app${NC}"
echo "In your Flutter terminal, press: R (capital R for hot restart)"
echo "Wait for: 'Restarted application'"
echo ""
read -p "Press Enter after hot restarting the app..."

echo ""
echo -e "${BLUE}Step 2: Starting log monitoring...${NC}"
echo "Watching for onboarding-related logs..."
echo ""
echo "====== DEBUG LOGS START ======"
echo ""

# Start monitoring logs in background
flutter logs 2>&1 | grep -E "🚀|🔍|📝|✅|❌|💾|🎯|🎉|🗄️|🔑|📊|🔥|ONBOARDING|DATABASE|saveOnboarding" | tee /tmp/flaire_onboarding_debug.log &
MONITOR_PID=$!

echo -e "${YELLOW}Log monitoring started (PID: $MONITOR_PID)${NC}"
echo ""
echo -e "${GREEN}Now complete the onboarding in your app:${NC}"
echo "  1. Answer all 10 questions"
echo "  2. Press the FINISH button"
echo "  3. Watch this terminal for debug logs"
echo ""
echo -e "${YELLOW}Press Ctrl+C when done to stop monitoring${NC}"
echo ""

# Wait for user to stop
wait $MONITOR_PID

echo ""
echo "====== DEBUG LOGS END ======"
echo ""
echo -e "${GREEN}Debug logs saved to: /tmp/flaire_onboarding_debug.log${NC}"
echo ""
echo "To view the full log:"
echo "  cat /tmp/flaire_onboarding_debug.log"
echo ""
echo "To search for errors:"
echo "  grep '❌' /tmp/flaire_onboarding_debug.log"
echo ""
