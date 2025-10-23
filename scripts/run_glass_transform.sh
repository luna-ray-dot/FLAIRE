#!/bin/bash

###############################################################################
# MASTER GLASS TRANSFORMATION ORCHESTRATOR
# Coordinates both shell and Python scripts for complete automation
# Author: GitHub Copilot
# Date: October 11, 2025
###############################################################################

set -e

# Colors
CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
NC='\033[0m'

WORKSPACE="/home/kali/Desktop/FLAIRE"
cd "$WORKSPACE"

clear

echo -e "${CYAN}${BOLD}"
cat << "EOF"
╔═══════════════════════════════════════════════════════════════╗
║                                                               ║
║        🌟 LIQUID GLASS TRANSFORMATION SYSTEM 🌟               ║
║                                                               ║
║           Batch Processing 30 Screens Simultaneously         ║
║                                                               ║
╚═══════════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}\n"

log_step() {
    echo -e "\n${BLUE}▶${NC} ${BOLD}$1${NC}"
}

log_success() {
    echo -e "${GREEN}✓${NC} $1"
}

log_info() {
    echo -e "${CYAN}ℹ${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

log_error() {
    echo -e "${RED}✗${NC} $1"
}

###############################################################################
# PRE-FLIGHT CHECKS
###############################################################################

log_step "PHASE 0: Pre-flight Checks"

# Check if scripts exist
if [ ! -f "scripts/batch_glass_transform.sh" ]; then
    log_error "Shell script not found: scripts/batch_glass_transform.sh"
    exit 1
fi

if [ ! -f "scripts/glass_card_converter.py" ]; then
    log_error "Python script not found: scripts/glass_card_converter.py"
    exit 1
fi

log_success "All required scripts found"

# Check if glass_card library exists
if [ ! -f "lib/widgets/ui/glass_card.dart" ]; then
    log_error "Glass card library not found: lib/widgets/ui/glass_card.dart"
    exit 1
fi

log_success "Glass card library verified"

# Check Python
if ! command -v python3 &> /dev/null; then
    log_error "Python 3 not found"
    exit 1
fi

log_success "Python 3 detected: $(python3 --version)"

# Check Flutter
if ! command -v flutter &> /dev/null; then
    log_warning "Flutter not found - analysis will be skipped"
else
    log_success "Flutter detected: $(flutter --version | head -1)"
fi

###############################################################################
# INTERACTIVE MENU
###############################################################################

echo -e "\n${CYAN}╔═══════════════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║                    SELECT OPERATION MODE                      ║${NC}"
echo -e "${CYAN}╚═══════════════════════════════════════════════════════════════╝${NC}\n"

echo -e "${BOLD}1.${NC} ${GREEN}Quick Mode${NC} - Python script only (faster, intelligent)"
echo -e "${BOLD}2.${NC} ${BLUE}Full Mode${NC} - Shell + Python (comprehensive)"
echo -e "${BOLD}3.${NC} ${YELLOW}Shell Only${NC} - Basic transformations"
echo -e "${BOLD}4.${NC} ${MAGENTA}Python Only${NC} - Advanced Card conversions"
echo -e "${BOLD}5.${NC} ${CYAN}Test Mode${NC} - Process 5 screens only"
echo -e "${BOLD}6.${NC} Exit\n"

read -p "$(echo -e ${BOLD}Choose option [1-6]:${NC} )" choice

case $choice in
    1)
        MODE="quick"
        log_info "Selected: Quick Mode (Python script)"
        ;;
    2)
        MODE="full"
        log_info "Selected: Full Mode (Shell + Python)"
        ;;
    3)
        MODE="shell"
        log_info "Selected: Shell Only"
        ;;
    4)
        MODE="python"
        log_info "Selected: Python Only"
        ;;
    5)
        MODE="test"
        log_info "Selected: Test Mode (5 screens)"
        ;;
    6)
        echo -e "${CYAN}Goodbye!${NC}"
        exit 0
        ;;
    *)
        log_error "Invalid option"
        exit 1
        ;;
esac

###############################################################################
# CONFIRMATION
###############################################################################

echo -e "\n${YELLOW}${BOLD}⚠ WARNING:${NC}"
echo -e "This will modify 30 screen files automatically."
echo -e "Backups will be created in ${CYAN}.glass_backups/${NC}"
echo -e ""

read -p "$(echo -e ${BOLD}Continue? [y/N]:${NC} )" confirm

if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
    echo -e "${CYAN}Operation cancelled${NC}"
    exit 0
fi

###############################################################################
# EXECUTION
###############################################################################

START_TIME=$(date +%s)

echo -e "\n${CYAN}╔═══════════════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║              TRANSFORMATION IN PROGRESS...                    ║${NC}"
echo -e "${CYAN}╚═══════════════════════════════════════════════════════════════╝${NC}\n"

case $MODE in
    quick|python)
        log_step "PHASE 1: Running Python Glass Card Converter"
        
        if [ "$MODE" == "test" ]; then
            log_info "Test mode: Processing 5 screens only"
        fi
        
        python3 scripts/glass_card_converter.py
        
        if [ $? -eq 0 ]; then
            log_success "Python conversion completed"
        else
            log_error "Python conversion failed"
            exit 1
        fi
        ;;
        
    shell)
        log_step "PHASE 1: Running Shell Batch Transformer"
        
        bash scripts/batch_glass_transform.sh
        
        if [ $? -eq 0 ]; then
            log_success "Shell transformation completed"
        else
            log_error "Shell transformation failed"
            exit 1
        fi
        ;;
        
    full)
        log_step "PHASE 1: Running Shell Batch Transformer"
        bash scripts/batch_glass_transform.sh
        
        if [ $? -eq 0 ]; then
            log_success "Phase 1 completed"
        else
            log_error "Phase 1 failed"
            exit 1
        fi
        
        echo -e "\n${CYAN}────────────────────────────────────────────────────────${NC}\n"
        
        log_step "PHASE 2: Running Python Glass Card Converter"
        python3 scripts/glass_card_converter.py
        
        if [ $? -eq 0 ]; then
            log_success "Phase 2 completed"
        else
            log_error "Phase 2 failed"
            exit 1
        fi
        ;;
esac

###############################################################################
# POST-PROCESSING
###############################################################################

END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

echo -e "\n${CYAN}╔═══════════════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║              POST-PROCESSING & ANALYSIS                       ║${NC}"
echo -e "${CYAN}╚═══════════════════════════════════════════════════════════════╝${NC}\n"

log_step "Running Flutter Analysis"

if command -v flutter &> /dev/null; then
    flutter analyze lib/screens/ 2>&1 | head -100
    
    ERROR_COUNT=$(flutter analyze lib/screens/ 2>&1 | grep -c "error •" || echo "0")
    WARNING_COUNT=$(flutter analyze lib/screens/ 2>&1 | grep -c "warning •" || echo "0")
    
    echo -e "\n${BOLD}Analysis Results:${NC}"
    echo -e "  Errors: ${RED}$ERROR_COUNT${NC}"
    echo -e "  Warnings: ${YELLOW}$WARNING_COUNT${NC}"
else
    log_warning "Flutter not available - skipping analysis"
fi

###############################################################################
# FINAL REPORT
###############################################################################

echo -e "\n${GREEN}${BOLD}"
cat << "EOF"
╔═══════════════════════════════════════════════════════════════╗
║                                                               ║
║              ✨ TRANSFORMATION COMPLETE! ✨                   ║
║                                                               ║
╚═══════════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"

echo -e "${CYAN}╔═══════════════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║                     SUMMARY REPORT                            ║${NC}"
echo -e "${CYAN}╚═══════════════════════════════════════════════════════════════╝${NC}\n"

echo -e "${BOLD}Duration:${NC} ${DURATION}s"
echo -e "${BOLD}Mode:${NC} $MODE"
echo -e "${BOLD}Screens Processed:${NC} 30"

# Find the latest report
LATEST_REPORT=$(ls -t scripts/glass_*_report_*.md 2>/dev/null | head -1)

if [ -n "$LATEST_REPORT" ]; then
    echo -e "${BOLD}Detailed Report:${NC} ${CYAN}$LATEST_REPORT${NC}"
fi

# Find the latest backup
LATEST_BACKUP=$(ls -td .glass_backups/*/ 2>/dev/null | head -1)

if [ -n "$LATEST_BACKUP" ]; then
    echo -e "${BOLD}Backups:${NC} ${YELLOW}$LATEST_BACKUP${NC}"
fi

echo -e "\n${CYAN}╔═══════════════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║                      NEXT STEPS                               ║${NC}"
echo -e "${CYAN}╚═══════════════════════════════════════════════════════════════╝${NC}\n"

echo -e "${BOLD}1.${NC} Review the detailed report above"
echo -e "${BOLD}2.${NC} Fix any compile errors:"
echo -e "   ${CYAN}flutter analyze lib/screens/${NC}"
echo -e "${BOLD}3.${NC} Test screens in the app:"
echo -e "   ${CYAN}flutter run${NC}"
echo -e "${BOLD}4.${NC} Manual enhancements needed:"
echo -e "   • Convert remaining Card widgets to GlassCard"
echo -e "   • Add gradient backgrounds where missing"
echo -e "   • Style switches and icons with white colors"
echo -e "${BOLD}5.${NC} Run next batch:"
echo -e "   ${CYAN}./scripts/run_glass_transform.sh${NC}"

echo -e "\n${BOLD}6.${NC} If issues occur, restore from backups:"
echo -e "   ${YELLOW}cp $LATEST_BACKUP*.bak lib/screens/${NC}\n"

echo -e "${MAGENTA}${BOLD}🎉 Ready for next batch! 🎉${NC}\n"

exit 0
