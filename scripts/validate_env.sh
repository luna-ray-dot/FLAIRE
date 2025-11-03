#!/bin/bash

# ============================================
# FLAIRE Environment Validation Script
# ============================================
# Validates .env file before running the app
# Usage: ./scripts/validate_env.sh [--strict]
# ============================================

set -e

# Colors for output
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Counters
ERRORS=0
WARNINGS=0
INFO=0

# Strict mode (fail on warnings)
STRICT_MODE=false
if [[ "$1" == "--strict" ]]; then
  STRICT_MODE=true
fi

# Check if .env file exists
ENV_FILE=".env"
if [[ ! -f "$ENV_FILE" ]]; then
  echo -e "${RED}❌ ERROR: $ENV_FILE not found${NC}"
  echo -e "${BLUE}💡 Create from template: cp .env.example .env${NC}"
  exit 1
fi

echo -e "${BLUE}🔍 Validating environment configuration...${NC}\n"

# ============================================
# CRITICAL VARIABLES (App won't work without these)
# ============================================
CRITICAL_VARS=(
  "FIREBASE_API_KEY"
  "FIREBASE_AUTH_DOMAIN"
  "FIREBASE_PROJECT_ID"
  "FIREBASE_STORAGE_BUCKET"
  "FIREBASE_MESSAGING_SENDER_ID"
  "FIREBASE_APP_ID"
  "OPENAI_API_KEY"
  "ENCRYPTION_KEY"
  "JWT_SECRET"
)

# ============================================
# WARNING VARIABLES (Important but app can run)
# ============================================
WARNING_VARS=(
  "STRIPE_PUBLISHABLE_KEY"
  "STRIPE_SECRET_KEY"
  "FLUTTERWAVE_PUBLIC_KEY"
  "FLUTTERWAVE_SECRET_KEY"
  "SENDGRID_API_KEY"
  "SENDGRID_FROM_EMAIL"
)

# ============================================
# INFO VARIABLES (Optional features)
# ============================================
INFO_VARS=(
  "GOOGLE_MAPS_API_KEY"
  "PDF_CO_API_KEY"
  "CLOUDCONVERT_API_KEY"
  "GEMINI_API_KEY"
  "CLAUDE_API_KEY"
)

# Function to check if variable exists and is not empty
check_var() {
  local var_name="$1"
  local severity="$2" # ERROR, WARNING, INFO
  
  # Get value from .env file
  local value=$(grep "^${var_name}=" "$ENV_FILE" | cut -d '=' -f2- | tr -d '"' | tr -d "'")
  
  if [[ -z "$value" ]] || [[ "$value" == "your_"* ]] || [[ "$value" == "xxxxx"* ]]; then
    case $severity in
      ERROR)
        echo -e "${RED}❌ CRITICAL: $var_name is missing or has placeholder value${NC}"
        ERRORS=$((ERRORS + 1))
        print_suggestion "$var_name"
        ;;
      WARNING)
        echo -e "${YELLOW}⚠️  WARNING: $var_name is missing or has placeholder value${NC}"
        WARNINGS=$((WARNINGS + 1))
        print_suggestion "$var_name"
        ;;
      INFO)
        echo -e "${BLUE}ℹ️  INFO: $var_name is not set (optional feature)${NC}"
        INFO=$((INFO + 1))
        ;;
    esac
    return 1
  fi
  
  return 0
}

# Function to print helpful suggestions
print_suggestion() {
  local var_name="$1"
  
  case $var_name in
    FIREBASE_API_KEY)
      echo -e "${BLUE}   💡 Get from Firebase Console > Project Settings > General${NC}"
      ;;
    OPENAI_API_KEY)
      echo -e "${BLUE}   💡 Get from https://platform.openai.com/api-keys${NC}"
      ;;
    STRIPE_PUBLISHABLE_KEY|STRIPE_SECRET_KEY)
      echo -e "${BLUE}   💡 Get from https://dashboard.stripe.com/apikeys${NC}"
      ;;
    SENDGRID_API_KEY)
      echo -e "${BLUE}   💡 Get from https://app.sendgrid.com/settings/api_keys${NC}"
      ;;
    FLUTTERWAVE_PUBLIC_KEY|FLUTTERWAVE_SECRET_KEY)
      echo -e "${BLUE}   💡 Get from https://dashboard.flutterwave.com/settings/apis${NC}"
      ;;
    ENCRYPTION_KEY|JWT_SECRET)
      echo -e "${BLUE}   💡 Generate with: openssl rand -base64 32${NC}"
      ;;
    GOOGLE_MAPS_API_KEY)
      echo -e "${BLUE}   💡 Get from Google Cloud Console${NC}"
      ;;
    PDF_CO_API_KEY)
      echo -e "${BLUE}   💡 Get from https://app.pdf.co/api-keys${NC}"
      ;;
    CLOUDCONVERT_API_KEY)
      echo -e "${BLUE}   💡 Get from https://cloudconvert.com/dashboard/api/v2/keys${NC}"
      ;;
  esac
}

# Function to check for test keys in production
check_test_keys() {
  local stripe_key=$(grep "^STRIPE_PUBLISHABLE_KEY=" "$ENV_FILE" | cut -d '=' -f2- | tr -d '"' | tr -d "'")
  local flutterwave_key=$(grep "^FLUTTERWAVE_PUBLIC_KEY=" "$ENV_FILE" | cut -d '=' -f2- | tr -d '"' | tr -d "'")
  
  # Detect if we're in production mode (this is a simple heuristic)
  local app_env=$(grep "^APP_ENV=" "$ENV_FILE" | cut -d '=' -f2- | tr -d '"' | tr -d "'")
  
  if [[ "$app_env" == "production" ]]; then
    echo -e "\n${BLUE}Checking for test keys in PRODUCTION mode...${NC}"
    
    if [[ "$stripe_key" == *"_test_"* ]]; then
      echo -e "${RED}❌ CRITICAL: Using Stripe TEST key in PRODUCTION!${NC}"
      echo -e "${BLUE}   💡 Replace with production key (pk_live_...)${NC}"
      ERRORS=$((ERRORS + 1))
    fi
    
    if [[ "$flutterwave_key" == *"_TEST"* ]]; then
      echo -e "${RED}❌ CRITICAL: Using Flutterwave TEST key in PRODUCTION!${NC}"
      echo -e "${BLUE}   💡 Replace with production key (FLWPUBK-...)${NC}"
      ERRORS=$((ERRORS + 1))
    fi
  fi
}

# Function to validate key formats
validate_key_format() {
  local var_name="$1"
  local pattern="$2"
  local value=$(grep "^${var_name}=" "$ENV_FILE" | cut -d '=' -f2- | tr -d '"' | tr -d "'")
  
  if [[ -n "$value" ]] && [[ ! "$value" =~ $pattern ]]; then
    echo -e "${YELLOW}⚠️  WARNING: $var_name has invalid format${NC}"
    WARNINGS=$((WARNINGS + 1))
    return 1
  fi
  
  return 0
}

# ============================================
# VALIDATION EXECUTION
# ============================================

echo -e "${GREEN}Checking CRITICAL variables...${NC}"
for var in "${CRITICAL_VARS[@]}"; do
  check_var "$var" "ERROR"
done

echo -e "\n${YELLOW}Checking WARNING variables...${NC}"
for var in "${WARNING_VARS[@]}"; do
  check_var "$var" "WARNING"
done

echo -e "\n${BLUE}Checking INFO variables...${NC}"
for var in "${INFO_VARS[@]}"; do
  check_var "$var" "INFO"
done

# Check for test keys in production
check_test_keys

# Validate specific key formats
echo -e "\n${BLUE}Validating key formats...${NC}"
validate_key_format "OPENAI_API_KEY" "^sk-[A-Za-z0-9_-]+$"
validate_key_format "STRIPE_PUBLISHABLE_KEY" "^pk_(test|live)_[A-Za-z0-9]+$"
validate_key_format "STRIPE_SECRET_KEY" "^sk_(test|live)_[A-Za-z0-9]+$"
validate_key_format "SENDGRID_API_KEY" "^SG\.[A-Za-z0-9_-]{22}\.[A-Za-z0-9_-]{43}$"

# ============================================
# SUMMARY
# ============================================
echo -e "\n${BLUE}========================================${NC}"
echo -e "${BLUE}VALIDATION SUMMARY${NC}"
echo -e "${BLUE}========================================${NC}"

if [[ $ERRORS -gt 0 ]]; then
  echo -e "${RED}❌ ERRORS: $ERRORS${NC}"
fi

if [[ $WARNINGS -gt 0 ]]; then
  echo -e "${YELLOW}⚠️  WARNINGS: $WARNINGS${NC}"
fi

if [[ $INFO -gt 0 ]]; then
  echo -e "${BLUE}ℹ️  INFO: $INFO${NC}"
fi

echo ""

# Exit with appropriate code
if [[ $ERRORS -gt 0 ]]; then
  echo -e "${RED}❌ Environment validation FAILED${NC}"
  echo -e "${RED}   Fix the errors above before running the app.${NC}"
  exit 1
elif [[ $WARNINGS -gt 0 ]] && [[ "$STRICT_MODE" == true ]]; then
  echo -e "${YELLOW}⚠️  Environment validation FAILED in strict mode${NC}"
  echo -e "${YELLOW}   Fix warnings or run without --strict flag${NC}"
  exit 1
elif [[ $WARNINGS -gt 0 ]]; then
  echo -e "${YELLOW}⚠️  Environment validation passed with warnings${NC}"
  echo -e "${YELLOW}   Some features may be limited.${NC}"
  exit 0
else
  echo -e "${GREEN}✅ Environment validation PASSED!${NC}"
  echo -e "${GREEN}   All required variables are configured.${NC}"
  exit 0
fi
