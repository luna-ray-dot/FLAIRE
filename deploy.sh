#!/bin/bash

# Flaire Deployment Script
# This script automates the deployment of the Flaire AI Study Platform

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to check prerequisites
check_prerequisites() {
    print_status "Checking prerequisites..."
    
    if ! command_exists flutter; then
        print_error "Flutter is not installed. Please install Flutter first."
        exit 1
    fi
    
    if ! command_exists firebase; then
        print_error "Firebase CLI is not installed. Please install it first: npm install -g firebase-tools"
        exit 1
    fi
    
    if ! command_exists node; then
        print_error "Node.js is not installed. Please install Node.js first."
        exit 1
    fi
    
    print_success "All prerequisites are installed"
}

# Function to check if user is logged in to Firebase
check_firebase_auth() {
    print_status "Checking Firebase authentication..."
    
    if ! firebase projects:list >/dev/null 2>&1; then
        print_error "Not logged in to Firebase. Please run: firebase login"
        exit 1
    fi
    
    print_success "Firebase authentication verified"
}

# Function to build Flutter app
build_flutter_app() {
    print_status "Building Flutter app..."
    
    # Clean previous builds
    flutter clean
    
    # Get dependencies
    flutter pub get
    
    # Analyze code
    print_status "Analyzing Flutter code..."
    flutter analyze
    
    # Build for different platforms
    print_status "Building for Android..."
    flutter build apk --release
    
    print_status "Building for iOS..."
    flutter build ios --release --no-codesign
    
    print_status "Building for Web..."
    flutter build web --release
    
    print_success "Flutter app built successfully"
}

# Function to deploy Firebase rules
deploy_firebase_rules() {
    print_status "Deploying Firebase security rules..."
    
    # Deploy Firestore rules
    print_status "Deploying Firestore rules..."
    firebase deploy --only firestore:rules
    
    # Deploy Storage rules
    print_status "Deploying Storage rules..."
    firebase deploy --only storage
    
    # Deploy Realtime Database rules
    print_status "Deploying Realtime Database rules..."
    firebase deploy --only database
    
    print_success "Firebase rules deployed successfully"
}

# Function to deploy Cloud Functions
deploy_cloud_functions() {
    print_status "Deploying Cloud Functions..."
    
    # Navigate to functions directory
    cd functions
    
    # Install dependencies
    print_status "Installing Cloud Functions dependencies..."
    npm install
    
    # Deploy functions
    print_status "Deploying Cloud Functions..."
    firebase deploy --only functions
    
    # Return to root directory
    cd ..
    
    print_success "Cloud Functions deployed successfully"
}

# Function to deploy Firebase Hosting (if enabled)
deploy_hosting() {
    print_status "Deploying to Firebase Hosting..."
    
    # Build web app
    flutter build web --release
    
    # Deploy to hosting
    firebase deploy --only hosting
    
    print_success "Firebase Hosting deployed successfully"
}

# Function to run tests
run_tests() {
    print_status "Running tests..."
    
    # Run Flutter tests
    flutter test
    
    # Run Cloud Functions tests (if they exist)
    if [ -d "functions/test" ]; then
        cd functions
        npm test
        cd ..
    fi
    
    print_success "All tests passed"
}

# Function to create backup
create_backup() {
    print_status "Creating backup..."
    
    # Create backup directory
    BACKUP_DIR="backups/$(date +%Y%m%d_%H%M%S)"
    mkdir -p "$BACKUP_DIR"
    
    # Backup important files
    cp -r lib "$BACKUP_DIR/"
    cp -r assets "$BACKUP_DIR/"
    cp pubspec.yaml "$BACKUP_DIR/"
    cp firebase_options.dart "$BACKUP_DIR/"
    
    print_success "Backup created in $BACKUP_DIR"
}

# Function to validate deployment
validate_deployment() {
    print_status "Validating deployment..."
    
    # Check if Firebase project is accessible
    if ! firebase projects:list >/dev/null 2>&1; then
        print_error "Firebase project validation failed"
        return 1
    fi
    
    # Check if functions are deployed
    if ! firebase functions:list >/dev/null 2>&1; then
        print_warning "Cloud Functions validation failed"
    fi
    
    print_success "Deployment validation completed"
}

# Function to show deployment summary
show_summary() {
    print_success "Deployment completed successfully!"
    echo ""
    echo "Summary:"
    echo "- Flutter app built for Android, iOS, and Web"
    echo "- Firebase security rules deployed"
    echo "- Cloud Functions deployed"
    echo "- Firebase Hosting updated (if enabled)"
    echo ""
    echo "Next steps:"
    echo "1. Test the deployed app"
    echo "2. Monitor Firebase Console for any issues"
    echo "3. Set up monitoring and alerts"
    echo "4. Configure production environment variables"
}

# Main deployment function
main() {
    echo "🚀 Starting Flaire deployment..."
    echo ""
    
    # Parse command line arguments
    SKIP_TESTS=false
    SKIP_BUILD=false
    SKIP_FUNCTIONS=false
    SKIP_RULES=false
    SKIP_HOSTING=false
    CREATE_BACKUP=true
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            --skip-tests)
                SKIP_TESTS=true
                shift
                ;;
            --skip-build)
                SKIP_BUILD=true
                shift
                ;;
            --skip-functions)
                SKIP_FUNCTIONS=true
                shift
                ;;
            --skip-rules)
                SKIP_RULES=true
                shift
                ;;
            --skip-hosting)
                SKIP_HOSTING=true
                shift
                ;;
            --no-backup)
                CREATE_BACKUP=false
                shift
                ;;
            --help)
                echo "Usage: $0 [options]"
                echo "Options:"
                echo "  --skip-tests      Skip running tests"
                echo "  --skip-build      Skip building Flutter app"
                echo "  --skip-functions  Skip deploying Cloud Functions"
                echo "  --skip-rules      Skip deploying Firebase rules"
                echo "  --skip-hosting    Skip deploying to Firebase Hosting"
                echo "  --no-backup       Skip creating backup"
                echo "  --help            Show this help message"
                exit 0
                ;;
            *)
                print_error "Unknown option: $1"
                exit 1
                ;;
        esac
    done
    
    # Run deployment steps
    check_prerequisites
    check_firebase_auth
    
    if [ "$CREATE_BACKUP" = true ]; then
        create_backup
    fi
    
    if [ "$SKIP_TESTS" = false ]; then
        run_tests
    fi
    
    if [ "$SKIP_BUILD" = false ]; then
        build_flutter_app
    fi
    
    if [ "$SKIP_RULES" = false ]; then
        deploy_firebase_rules
    fi
    
    if [ "$SKIP_FUNCTIONS" = false ]; then
        deploy_cloud_functions
    fi
    
    if [ "$SKIP_HOSTING" = false ]; then
        deploy_hosting
    fi
    
    validate_deployment
    show_summary
}

# Run main function with all arguments
main "$@"

