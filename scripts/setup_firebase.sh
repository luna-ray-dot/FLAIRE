#!/bin/bash

# Flaire Firebase Setup Script
# This script helps set up Firebase for the Flaire AI Study Platform

set -e

echo "🔥 Setting up Firebase for Flaire AI Study Platform..."

# Check if Firebase CLI is installed
if ! command -v firebase &> /dev/null; then
    echo "❌ Firebase CLI is not installed. Please install it first:"
    echo "npm install -g firebase-tools"
    exit 1
fi

# Check if user is logged in to Firebase
if ! firebase projects:list &> /dev/null; then
    echo "🔐 Please log in to Firebase first:"
    firebase login
fi

echo "📋 Available Firebase projects:"
firebase projects:list

echo ""
echo "Please enter your Firebase project ID:"
read -p "Project ID: " PROJECT_ID

if [ -z "$PROJECT_ID" ]; then
    echo "❌ Project ID cannot be empty"
    exit 1
fi

# Set the project
firebase use $PROJECT_ID

echo "🔧 Configuring Firebase services..."

# Enable required APIs
echo "📡 Enabling required APIs..."
gcloud services enable firestore.googleapis.com --project=$PROJECT_ID
gcloud services enable storage.googleapis.com --project=$PROJECT_ID
gcloud services enable firebase.googleapis.com --project=$PROJECT_ID
gcloud services enable firebasehosting.googleapis.com --project=$PROJECT_ID
gcloud services enable firebasefunctions.googleapis.com --project=$PROJECT_ID

# Deploy Firestore rules
echo "📝 Deploying Firestore rules..."
firebase deploy --only firestore:rules

# Deploy Firestore indexes
echo "📊 Deploying Firestore indexes..."
firebase deploy --only firestore:indexes

# Deploy Storage rules
echo "🗄️ Deploying Storage rules..."
firebase deploy --only storage

# Install Functions dependencies
echo "📦 Installing Functions dependencies..."
cd functions
npm install
cd ..

# Deploy Functions
echo "⚡ Deploying Cloud Functions..."
firebase deploy --only functions

# Generate FlutterFire configuration
echo "🎯 Generating FlutterFire configuration..."
flutterfire configure --project=$PROJECT_ID

echo ""
echo "✅ Firebase setup completed successfully!"
echo ""
echo "📋 Next steps:"
echo "1. Update your .env file with the generated configuration"
echo "2. Update lib/firebase_options.dart with your project details"
echo "3. Test the app with: flutter run"
echo ""
echo "🔧 Useful commands:"
echo "- Start emulators: firebase emulators:start"
echo "- Deploy all: firebase deploy"
echo "- View logs: firebase functions:log"
echo ""
echo "📚 Documentation: https://firebase.flutter.dev/"
