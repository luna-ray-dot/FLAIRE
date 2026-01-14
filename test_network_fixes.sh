#!/bin/bash
# Network Resilience Diagnostic Script
# Run this to test the network resilience fixes

set -e

echo "🔍 Network Resilience Diagnostics"
echo "=================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 1. Check analyzer status
echo "📋 Step 1: Static Analysis Check"
echo "--------------------------------"
if flutter analyze lib/utils/safe_font_loader.dart lib/config/theme.dart lib/config/responsive_typography.dart lib/services/auth_service.dart 2>&1 | grep -q "No issues found"; then
    echo -e "${GREEN}✅ Static analysis: PASSED${NC}"
else
    echo -e "${RED}❌ Static analysis: FAILED${NC}"
    echo "Run: flutter analyze lib/utils/safe_font_loader.dart lib/config/theme.dart lib/config/responsive_typography.dart lib/services/auth_service.dart"
    exit 1
fi
echo ""

# 2. Check network connectivity (from host)
echo "🌐 Step 2: Host Network Connectivity"
echo "-----------------------------------"
if ping -c 2 fonts.gstatic.com >/dev/null 2>&1; then
    echo -e "${GREEN}✅ fonts.gstatic.com is reachable${NC}"
else
    echo -e "${YELLOW}⚠️  fonts.gstatic.com is NOT reachable (SafeFontLoader will use fallback)${NC}"
fi

if ping -c 2 8.8.8.8 >/dev/null 2>&1; then
    echo -e "${GREEN}✅ Internet connectivity OK${NC}"
else
    echo -e "${RED}❌ No internet connectivity${NC}"
fi
echo ""

# 3. Check if device/emulator is connected
echo "📱 Step 3: Device/Emulator Status"
echo "--------------------------------"
DEVICE_COUNT=$(adb devices | grep -v "List" | grep "device$" | wc -l)
if [ "$DEVICE_COUNT" -gt 0 ]; then
    echo -e "${GREEN}✅ $DEVICE_COUNT device(s) connected${NC}"
    adb devices | grep "device$"
else
    echo -e "${YELLOW}⚠️  No devices connected. Connect a device/emulator for full testing.${NC}"
fi
echo ""

# 4. Test Scenarios Guide
echo "🧪 Step 4: Manual Test Scenarios"
echo "-------------------------------"
echo ""
echo "Run these tests to verify the fixes:"
echo ""
echo "A. Font Fallback Test:"
echo "   1. Turn OFF WiFi/mobile data on device"
echo "   2. Launch the app"
echo "   3. Navigate through screens"
echo "   ✅ Expected: UI loads with system fonts, no crashes"
echo "   ✅ Check logs: Should see ONE font fallback warning"
echo ""
echo "B. Auth Retry Test:"
echo "   1. Enable Developer Options > Network Throttling (Slow 3G)"
echo "   2. Attempt login"
echo "   3. Watch console logs for retry attempts"
echo "   ✅ Expected: See retry logs, eventual success"
echo "   ✅ Logs should show: '🔍 Checking network before retry...'"
echo ""
echo "C. Network Transition Test:"
echo "   1. Start app WITH network"
echo "   2. Turn WiFi OFF during operation"
echo "   3. Turn WiFi back ON"
echo "   ✅ Expected: Clear error messages, automatic recovery"
echo ""

# 5. Log monitoring command
echo "📊 Step 5: Real-time Log Monitoring"
echo "----------------------------------"
echo ""
if [ "$DEVICE_COUNT" -gt 0 ]; then
    echo "Run this command to monitor logs during testing:"
    echo ""
    echo -e "${GREEN}adb logcat | grep -E 'flutter|SafeFontLoader|NetworkHelper|RetryHelper|getUserData'${NC}"
    echo ""
    echo "Press Ctrl+C to stop log monitoring"
else
    echo "Connect a device first, then run:"
    echo -e "${GREEN}adb logcat | grep -E 'flutter|SafeFontLoader|NetworkHelper|RetryHelper'${NC}"
fi
echo ""

# 6. Quick deployment command
echo "🚀 Step 6: Deploy to Device"
echo "--------------------------"
echo ""
echo "To deploy and test on connected device:"
echo ""
echo -e "${GREEN}flutter run --release${NC}"
echo ""
echo "Or for debugging with logs:"
echo -e "${GREEN}flutter run --debug${NC}"
echo ""

# Summary
echo "========================================"
echo "✅ Diagnostic Complete!"
echo ""
echo "Next steps:"
echo "  1. Run manual tests A, B, C (above)"
echo "  2. Monitor logs during testing"
echo "  3. Verify no crashes and good UX"
echo ""
echo "For detailed docs, see:"
echo "  ⚡_NETWORK_RESILIENCE_FIXES_COMPLETE.md"
echo "========================================"
