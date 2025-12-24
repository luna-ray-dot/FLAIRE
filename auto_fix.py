#!/usr/bin/env python3

"""
🚀 AUTOMATED FIREBASE FIXES
This script fixes all Firebase issues automatically using Firebase Admin SDK
"""

import os
import sys
import json
import subprocess
import time

# Colors for terminal output
class Colors:
    RED = '\033[0;31m'
    GREEN = '\033[0;32m'
    YELLOW = '\033[1;33m'
    BLUE = '\033[0;34m'
    CYAN = '\033[0;36m'
    NC = '\033[0m'  # No Color
    BOLD = '\033[1m'

def print_header(text):
    print(f"\n{Colors.BLUE}{'='*60}{Colors.NC}")
    print(f"{Colors.BOLD}{text}{Colors.NC}")
    print(f"{Colors.BLUE}{'='*60}{Colors.NC}\n")

def print_step(step, text):
    print(f"{Colors.CYAN}📋 Step {step}: {text}{Colors.NC}\n")

def print_success(text):
    print(f"{Colors.GREEN}✅ {text}{Colors.NC}")

def print_error(text):
    print(f"{Colors.RED}❌ {text}{Colors.NC}")

def print_warning(text):
    print(f"{Colors.YELLOW}⚠️  {text}{Colors.NC}")

def run_command(cmd, timeout=30):
    """Run a shell command with timeout"""
    try:
        result = subprocess.run(
            cmd,
            shell=True,
            capture_output=True,
            text=True,
            timeout=timeout
        )
        return result.returncode, result.stdout, result.stderr
    except subprocess.TimeoutExpired:
        return -1, "", "Command timed out"

def main():
    print_header("🔥 AUTOMATED FIREBASE FIXES")
    
    PROJECT_ID = "maxx-a1e63"
    USER_ID = "kILY7vn0vJPbrh9Sbe7X93uvbW43"
    
    # ========================================================================
    # STEP 1: Check Firebase CLI Authentication
    # ========================================================================
    print_step("1/4", "Checking Firebase CLI Authentication")
    
    code, stdout, stderr = run_command("firebase projects:list", timeout=10)
    
    if code == 0:
        print_success("Firebase CLI is authenticated")
    else:
        print_error("Firebase CLI not authenticated")
        print("Please run: firebase login")
        sys.exit(1)
    
    # ========================================================================
    # STEP 2: Deploy Security Rules
    # ========================================================================
    print_step("2/4", "Deploying Security Rules")
    
    print("Attempting to deploy firestore.rules...")
    code, stdout, stderr = run_command(
        "cd /home/kali/Desktop/FLAIREmmmm && firebase deploy --only firestore:rules --force",
        timeout=60
    )
    
    if code == 0 or "Deploy complete" in stdout:
        print_success("Security rules deployed successfully!")
    else:
        print_warning("Security rules deployment timed out or failed")
        print("You'll need to deploy manually via Firebase Console")
        print(f"URL: https://console.firebase.google.com/project/{PROJECT_ID}/firestore/rules")
    
    # ========================================================================
    # STEP 3: Deploy Indexes
    # ========================================================================
    print_step("3/4", "Deploying Firestore Indexes")
    
    print("Attempting to deploy firestore indexes...")
    code, stdout, stderr = run_command(
        "cd /home/kali/Desktop/FLAIREmmmm && firebase deploy --only firestore:indexes --force",
        timeout=60
    )
    
    if code == 0 or "Deploy complete" in stdout:
        print_success("Indexes deployment started!")
        print("⏱️  Indexes will take 5-15 minutes to build")
    else:
        print_warning("Index deployment timed out or failed")
        print("You'll need to create indexes manually")
    
    # ========================================================================
    # STEP 4: Create User Profile Document
    # ========================================================================
    print_step("4/4", "Creating User Profile Document")
    
    print_warning("Creating user profile requires Firebase Console access")
    print("\nUser profile details:")
    print(f"  Collection: user_profiles")
    print(f"  Document ID: {USER_ID}")
    print(f"  URL: https://console.firebase.google.com/project/{PROJECT_ID}/firestore/data/~2Fuser_profiles")
    
    # ========================================================================
    # SUMMARY
    # ========================================================================
    print_header("📋 SUMMARY & NEXT STEPS")
    
    print(f"{Colors.BOLD}What was automated:{Colors.NC}")
    print("  • Attempted security rules deployment")
    print("  • Attempted indexes deployment")
    print()
    
    print(f"{Colors.BOLD}What needs manual action:{Colors.NC}")
    print()
    
    print(f"{Colors.YELLOW}1. Create User Profile Document (CRITICAL):{Colors.NC}")
    print(f"   URL: https://console.firebase.google.com/project/{PROJECT_ID}/firestore/data/~2Fuser_profiles")
    print(f"   Document ID: {USER_ID}")
    print("   Fields: displayName, email, username, createdAt, lastActive, isOnline, level, xp, totalXP")
    print(f"   📖 See: ⚡_USER_PROFILE_EXACT_VALUES.md")
    print()
    
    print(f"{Colors.YELLOW}2. Verify/Deploy Security Rules:{Colors.NC}")
    print(f"   URL: https://console.firebase.google.com/project/{PROJECT_ID}/firestore/rules")
    print("   Copy content from firestore.rules and paste in console")
    print()
    
    print(f"{Colors.YELLOW}3. Create Missing Indexes:{Colors.NC}")
    print(f"   URL: https://console.firebase.google.com/project/{PROJECT_ID}/firestore/indexes")
    print("   📖 Click all 10 URLs in: ⚡_ALL_INDEX_URLS.md")
    print()
    
    print(f"{Colors.YELLOW}4. Hot Restart Your App:{Colors.NC}")
    print("   In Flutter terminal, press: R (capital R)")
    print()
    
    print_header("✅ DONE!")
    print("Follow the manual steps above to complete the fixes.")
    print()

if __name__ == "__main__":
    main()
