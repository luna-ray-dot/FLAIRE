#!/bin/bash

# Production Deployment Script for Flaire
# This script handles the complete deployment process for production

set -e  # Exit on any error

# Configuration
APP_NAME="flaire"
ENVIRONMENT="production"
REGION="us-central1"
PROJECT_ID="flaire-production"
SERVICE_ACCOUNT="flaire-deploy@flaire-production.iam.gserviceaccount.com"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging function
log() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
    exit 1
}

success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

# Check prerequisites
check_prerequisites() {
    log "Checking prerequisites..."
    
    # Check if required tools are installed
    command -v gcloud >/dev/null 2>&1 || error "gcloud CLI is not installed"
    command -v docker >/dev/null 2>&1 || error "Docker is not installed"
    command -v kubectl >/dev/null 2>&1 || error "kubectl is not installed"
    command -v helm >/dev/null 2>&1 || error "Helm is not installed"
    command -v terraform >/dev/null 2>&1 || error "Terraform is not installed"
    
    # Check if user is authenticated
    gcloud auth list --filter=status:ACTIVE --format="value(account)" | grep -q . || error "Not authenticated with gcloud"
    
    success "Prerequisites check passed"
}

# Set up environment
setup_environment() {
    log "Setting up environment..."
    
    # Set project
    gcloud config set project $PROJECT_ID
    
    # Enable required APIs
    gcloud services enable \
        container.googleapis.com \
        cloudbuild.googleapis.com \
        artifactregistry.googleapis.com \
        run.googleapis.com \
        firebase.googleapis.com \
        firestore.googleapis.com \
        storage.googleapis.com \
        cloudfunctions.googleapis.com \
        cloudmessaging.googleapis.com \
        identitytoolkit.googleapis.com
    
    success "Environment setup complete"
}

# Build and push Docker images
build_and_push_images() {
    log "Building and pushing Docker images..."
    
    # Build Flutter web app
    log "Building Flutter web app..."
    cd ../../
    flutter build web --release --web-renderer html
    cd deployment/production/
    
    # Build Docker images
    log "Building Docker images..."
    docker build -t gcr.io/$PROJECT_ID/$APP_NAME-web:latest -f Dockerfile.web .
    docker build -t gcr.io/$PROJECT_ID/$APP_NAME-api:latest -f Dockerfile.api .
    docker build -t gcr.io/$PROJECT_ID/$APP_NAME-worker:latest -f Dockerfile.worker .
    
    # Push to Google Container Registry
    log "Pushing images to GCR..."
    docker push gcr.io/$PROJECT_ID/$APP_NAME-web:latest
    docker push gcr.io/$PROJECT_ID/$APP_NAME-api:latest
    docker push gcr.io/$PROJECT_ID/$APP_NAME-worker:latest
    
    success "Images built and pushed successfully"
}

# Deploy infrastructure with Terraform
deploy_infrastructure() {
    log "Deploying infrastructure with Terraform..."
    
    cd terraform/
    
    # Initialize Terraform
    terraform init
    
    # Plan deployment
    terraform plan -var="project_id=$PROJECT_ID" -var="region=$REGION"
    
    # Apply deployment
    terraform apply -var="project_id=$PROJECT_ID" -var="region=$REGION" -auto-approve
    
    cd ../
    
    success "Infrastructure deployed successfully"
}

# Deploy to Google Cloud Run
deploy_cloud_run() {
    log "Deploying to Google Cloud Run..."
    
    # Deploy web service
    gcloud run deploy $APP_NAME-web \
        --image gcr.io/$PROJECT_ID/$APP_NAME-web:latest \
        --platform managed \
        --region $REGION \
        --allow-unauthenticated \
        --memory 1Gi \
        --cpu 1 \
        --max-instances 10 \
        --min-instances 1 \
        --port 8080
    
    # Deploy API service
    gcloud run deploy $APP_NAME-api \
        --image gcr.io/$PROJECT_ID/$APP_NAME-api:latest \
        --platform managed \
        --region $REGION \
        --allow-unauthenticated \
        --memory 2Gi \
        --cpu 2 \
        --max-instances 20 \
        --min-instances 2 \
        --port 8080 \
        --set-env-vars="ENVIRONMENT=$ENVIRONMENT,PROJECT_ID=$PROJECT_ID"
    
    # Deploy worker service
    gcloud run deploy $APP_NAME-worker \
        --image gcr.io/$PROJECT_ID/$APP_NAME-worker:latest \
        --platform managed \
        --region $REGION \
        --no-allow-unauthenticated \
        --memory 4Gi \
        --cpu 2 \
        --max-instances 5 \
        --min-instances 1 \
        --port 8080 \
        --set-env-vars="ENVIRONMENT=$ENVIRONMENT,PROJECT_ID=$PROJECT_ID"
    
    success "Cloud Run services deployed successfully"
}

# Deploy to Google Kubernetes Engine
deploy_gke() {
    log "Deploying to Google Kubernetes Engine..."
    
    # Get cluster credentials
    gcloud container clusters get-credentials $APP_NAME-cluster --region $REGION
    
    # Deploy with Helm
    helm upgrade --install $APP_NAME ./helm-chart \
        --set image.repository=gcr.io/$PROJECT_ID/$APP_NAME \
        --set image.tag=latest \
        --set environment=$ENVIRONMENT \
        --set projectId=$PROJECT_ID \
        --namespace $APP_NAME \
        --create-namespace
    
    success "GKE deployment completed successfully"
}

# Configure Firebase
configure_firebase() {
    log "Configuring Firebase..."
    
    # Deploy Firebase functions
    cd ../../functions/
    npm install
    firebase deploy --only functions --project $PROJECT_ID
    cd ../deployment/production/
    
    # Deploy Firestore security rules
    firebase deploy --only firestore:rules --project $PROJECT_ID
    
    # Deploy Firebase hosting
    firebase deploy --only hosting --project $PROJECT_ID
    
    success "Firebase configuration complete"
}

# Set up monitoring and alerting
setup_monitoring() {
    log "Setting up monitoring and alerting..."
    
    # Create monitoring dashboard
    gcloud monitoring dashboards create --config-from-file=monitoring/dashboard.json
    
    # Create alerting policies
    gcloud alpha monitoring policies create --policy-from-file=monitoring/alert-policy.json
    
    # Set up log-based metrics
    gcloud logging metrics create $APP_NAME-error-rate \
        --description="Error rate for $APP_NAME" \
        --log-filter="resource.type=\"cloud_run_revision\" AND severity>=ERROR" \
        --metric-type="counter"
    
    success "Monitoring and alerting configured"
}

# Run health checks
run_health_checks() {
    log "Running health checks..."
    
    # Get service URLs
    WEB_URL=$(gcloud run services describe $APP_NAME-web --region=$REGION --format="value(status.url)")
    API_URL=$(gcloud run services describe $APP_NAME-api --region=$REGION --format="value(status.url)")
    
    # Check web service
    if curl -f -s "$WEB_URL/health" > /dev/null; then
        success "Web service health check passed"
    else
        error "Web service health check failed"
    fi
    
    # Check API service
    if curl -f -s "$API_URL/health" > /dev/null; then
        success "API service health check passed"
    else
        error "API service health check failed"
    fi
    
    success "All health checks passed"
}

# Set up SSL certificates
setup_ssl() {
    log "Setting up SSL certificates..."
    
    # Create managed SSL certificate
    gcloud compute ssl-certificates create $APP_NAME-ssl-cert \
        --domains=$APP_NAME.com,www.$APP_NAME.com,api.$APP_NAME.com \
        --global
    
    # Create load balancer
    gcloud compute url-maps create $APP_NAME-lb \
        --default-service $APP_NAME-backend-service
    
    success "SSL certificates configured"
}

# Deploy database migrations
deploy_migrations() {
    log "Deploying database migrations..."
    
    # Run Firestore migrations
    gcloud firestore import gs://$PROJECT_ID-migrations/firestore-export
    
    # Run Cloud SQL migrations
    gcloud sql import sql $APP_NAME-db gs://$PROJECT_ID-migrations/sql-migrations.sql
    
    success "Database migrations completed"
}

# Set up backup and disaster recovery
setup_backup() {
    log "Setting up backup and disaster recovery..."
    
    # Create Firestore backup
    gcloud firestore export gs://$PROJECT_ID-backups/firestore-$(date +%Y%m%d)
    
    # Create Cloud SQL backup
    gcloud sql backups create --instance=$APP_NAME-db
    
    # Set up automated backups
    gcloud scheduler jobs create http $APP_NAME-backup-job \
        --schedule="0 2 * * *" \
        --uri="https://$REGION-$PROJECT_ID.cloudfunctions.net/backup-function" \
        --http-method=POST
    
    success "Backup and disaster recovery configured"
}

# Main deployment function
main() {
    log "Starting production deployment for $APP_NAME..."
    
    # Parse command line arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            --skip-build)
                SKIP_BUILD=true
                shift
                ;;
            --skip-infrastructure)
                SKIP_INFRASTRUCTURE=true
                shift
                ;;
            --skip-monitoring)
                SKIP_MONITORING=true
                shift
                ;;
            --help)
                echo "Usage: $0 [options]"
                echo "Options:"
                echo "  --skip-build          Skip Docker image building"
                echo "  --skip-infrastructure Skip Terraform deployment"
                echo "  --skip-monitoring     Skip monitoring setup"
                echo "  --help               Show this help message"
                exit 0
                ;;
            *)
                error "Unknown option: $1"
                ;;
        esac
    done
    
    # Run deployment steps
    check_prerequisites
    setup_environment
    
    if [ "$SKIP_BUILD" != true ]; then
        build_and_push_images
    fi
    
    if [ "$SKIP_INFRASTRUCTURE" != true ]; then
        deploy_infrastructure
    fi
    
    deploy_cloud_run
    configure_firebase
    setup_ssl
    deploy_migrations
    setup_backup
    
    if [ "$SKIP_MONITORING" != true ]; then
        setup_monitoring
    fi
    
    run_health_checks
    
    success "Production deployment completed successfully!"
    log "Web URL: https://$APP_NAME.com"
    log "API URL: https://api.$APP_NAME.com"
    log "Monitoring: https://console.cloud.google.com/monitoring"
}

# Run main function
main "$@"

