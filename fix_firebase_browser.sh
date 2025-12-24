#!/bin/bash

# 🎯 SIMPLE FIREBASE FIXES - OPEN ALL URLS
# This script opens all necessary Firebase Console pages

set -e

PROJECT_ID="maxx-a1e63"
USER_ID="kILY7vn0vJPbrh9Sbe7X93uvbW43"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

clear

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}  🔥 FIREBASE FIXES - BROWSER-BASED SOLUTION${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo -e "${YELLOW}Firebase CLI is having timeout issues.${NC}"
echo -e "${YELLOW}Let's use Firebase Console (web browser) instead!${NC}"
echo ""
echo -e "${CYAN}I'll open all necessary pages for you...${NC}"
echo ""

# Function to open URL
open_url() {
    local url="$1"
    local desc="$2"
    
    echo -e "${GREEN}▸ Opening: ${desc}${NC}"
    
    if command -v xdg-open > /dev/null; then
        xdg-open "$url" 2>/dev/null &
    elif command -v firefox > /dev/null; then
        firefox "$url" 2>/dev/null &
    elif command -v google-chrome > /dev/null; then
        google-chrome "$url" 2>/dev/null &
    elif command -v chromium > /dev/null; then
        chromium "$url" 2>/dev/null &
    else
        echo -e "${YELLOW}  → Could not auto-open. Copy this URL:${NC}"
        echo "  $url"
    fi
    
    sleep 1
}

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}  📝 STEP 1: USER PROFILE${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo "Opening Firestore user_profiles collection..."
open_url "https://console.firebase.google.com/project/${PROJECT_ID}/firestore/data/~2Fuser_profiles" "User Profiles Collection"
echo ""
echo -e "${YELLOW}TODO in browser:${NC}"
echo "  1. Click 'Add document'"
echo "  2. Document ID: ${USER_ID}"
echo "  3. Add fields:"
echo "     - displayName: 'Approved Thuram' (string)"
echo "     - email: 'approvedthuram@gmail.com' (string)"
echo "     - username: 'approvedthuram' (string)"
echo "     - createdAt: [Server timestamp]"
echo "     - lastActive: [Server timestamp]"
echo "     - isOnline: false (boolean)"
echo "     - level: 1 (number)"
echo "     - xp: 0 (number)"
echo "     - totalXP: 0 (number)"
echo "  4. Click 'Save'"
echo ""
read -p "Press ENTER when done with Step 1..."

echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}  🛡️  STEP 2: SECURITY RULES${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo "Opening Firestore Rules editor..."
open_url "https://console.firebase.google.com/project/${PROJECT_ID}/firestore/rules" "Firestore Rules"
echo ""
echo "Copying rules to clipboard..."
if command -v xclip > /dev/null; then
    cat firestore.rules | xclip -selection clipboard
    echo -e "${GREEN}✅ Rules copied to clipboard!${NC}"
elif command -v xsel > /dev/null; then
    cat firestore.rules | xsel --clipboard
    echo -e "${GREEN}✅ Rules copied to clipboard!${NC}"
else
    echo -e "${YELLOW}⚠️  Could not copy to clipboard automatically${NC}"
fi
echo ""
echo -e "${YELLOW}TODO in browser:${NC}"
echo "  1. Select all (Ctrl+A)"
echo "  2. Paste (Ctrl+V)"
echo "  3. Click 'Publish'"
echo ""
read -p "Press ENTER when done with Step 2..."

echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}  📊 STEP 3: INDEXES (10 URLs)${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo "Opening all 10 index creation URLs..."
echo ""

# Array of index URLs
declare -a INDEXES=(
    "https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Ckpwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9iYXR0bGVzL2luZGV4ZXMvXxABGgoKBnN0YXR1cxABGg0KCXN0YXJ0ZWRBdBACGgwKCF9fbmFtZV9fEAI"
    "https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Ckpwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9iYXR0bGVzL2luZGV4ZXMvXxABGgoKBnN0YXR1cxABGhAKDGxhc3RBY3Rpdml0eUF0EAIaDAoIX19uYW1lX18QAg"
    "https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Ckpwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9iYXR0bGVzL2luZGV4ZXMvXxABGhAKDHBhcnRpY2lwYW50SWRzEAIaDAoIX19uYW1lX18QAg"
    "https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Ckpwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9iYXR0bGVzL2luZGV4ZXMvXxABGgoKBnN0YXR1cxABGg8KC2NvbXBsZXRlZEF0EAIaDAoIX19uYW1lX18QAg"
    "https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Ckpwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy9iYXR0bGVzL2luZGV4ZXMvXxABGhAKDHBhcnRpY2lwYW50SWRzEAIaCgoGc3RhdHVzEAEaDwoLY29tcGxldGVkQXQQAhoMCghfX25hbWVfXxAC"
    "https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Cktwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy90b3VybmFtZW50cy9pbmRleGVzL18QARoPCgtwYXJ0aWNpcGFudHMQAhoLCgdjcmVhdGVkQXQQAhoMCghfX25hbWVfXxAC"
    "https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=Cktwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy90b3VybmFtZW50cy9pbmRleGVzL18QARoKCgZzdGF0dXMQARoLCgdjcmVhdGVkQXQQAhoMCghfX25hbWVfXxAC"
    "https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=ClFwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy91c2VyX25vdGlmaWNhdGlvbnMvaW5kZXhlcy9fEAEaCQoFdXNlcklkEAEaDQoJdGltZXN0YW1wEAIaDAoIX19uYW1lX18QAg"
    "https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=CmNwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy91c2Vycy9jb2xsZWN0aW9uR3JvdXBzL3N0dWR5X21hdGVyaWFscy9pbmRleGVzL18QARoNCglpc0NvdmVyZWQQARoNCgl1cGxvYWRlZEF0EAIaDAoIX19uYW1lX18QAg"
    "https://console.firebase.google.com/v1/r/project/maxx-a1e63/firestore/indexes?create_composite=CmVwcm9qZWN0cy9tYXh4LWExZTYzL2RhdGFiYXNlcy8oZGVmYXVsdCkvY29sbGVjdGlvbkdyb3Vwcy91c2Vycy9jb2xsZWN0aW9uR3JvdXBzL3ByYWN0aWNlX3Nlc3Npb25zL2luZGV4ZXMvXxABGg0KCXN0YXJ0VGltZRACGgwKCF9fbmFtZV9fEAI"
)

counter=1
for url in "${INDEXES[@]}"; do
    echo -e "${GREEN}[$counter/10] Opening index creation page...${NC}"
    open_url "$url" "Index $counter"
    counter=$((counter + 1))
    sleep 2
done

echo ""
echo -e "${YELLOW}TODO in browser:${NC}"
echo "  For each of the 10 tabs that opened:"
echo "  1. Review the index (it's auto-configured)"
echo "  2. Click 'Create index'"
echo "  3. Close the tab"
echo ""
echo -e "${CYAN}⏱️  After clicking all, indexes will build in 5-15 minutes${NC}"
echo ""
read -p "Press ENTER when done with Step 3..."

echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}  ✅ CHECK PROGRESS${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo "Opening indexes status page..."
open_url "https://console.firebase.google.com/project/${PROJECT_ID}/firestore/indexes" "Indexes Status"
echo ""
echo -e "${YELLOW}Wait for all indexes to show 'Enabled' status${NC}"
echo -e "${CYAN}This takes 5-15 minutes${NC}"
echo ""
read -p "Press ENTER when all indexes are enabled..."

echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}  🎯 FINAL STEP: HOT RESTART${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo -e "${GREEN}All Firebase fixes are complete!${NC}"
echo ""
echo -e "${YELLOW}Now restart your Flutter app:${NC}"
echo "  1. Go to your Flutter terminal"
echo "  2. Press 'R' (capital R for hot restart)"
echo ""
echo -e "${GREEN}✅ Your app should now work without errors!${NC}"
echo ""
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
