# Production Infrastructure for Flaire
# This Terraform configuration sets up the complete production infrastructure

terraform {
  required_version = ">= 1.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 4.0"
    }
    google-beta = {
      source  = "hashicorp/google-beta"
      version = "~> 4.0"
    }
  }
  
  backend "gcs" {
    bucket = "flaire-terraform-state"
    prefix = "production"
  }
}

# Variables
variable "project_id" {
  description = "The GCP project ID"
  type        = string
}

variable "region" {
  description = "The GCP region"
  type        = string
  default     = "us-central1"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "production"
}

variable "app_name" {
  description = "Application name"
  type        = string
  default     = "flaire"
}

# Configure providers
provider "google" {
  project = var.project_id
  region  = var.region
}

provider "google-beta" {
  project = var.project_id
  region  = var.region
}

# Enable required APIs
resource "google_project_service" "apis" {
  for_each = toset([
    "container.googleapis.com",
    "cloudbuild.googleapis.com",
    "artifactregistry.googleapis.com",
    "run.googleapis.com",
    "firebase.googleapis.com",
    "firestore.googleapis.com",
    "storage.googleapis.com",
    "cloudfunctions.googleapis.com",
    "cloudmessaging.googleapis.com",
    "identitytoolkit.googleapis.com",
    "monitoring.googleapis.com",
    "logging.googleapis.com",
    "cloudsql.googleapis.com",
    "redis.googleapis.com",
    "pubsub.googleapis.com",
    "cloudscheduler.googleapis.com",
    "compute.googleapis.com",
    "dns.googleapis.com",
    "certificatemanager.googleapis.com",
  ])
  
  service = each.value
  disable_on_destroy = false
}

# Create Artifact Registry repository
resource "google_artifact_registry_repository" "flaire_repo" {
  location      = var.region
  repository_id = "${var.app_name}-repo"
  description   = "Docker repository for ${var.app_name}"
  format        = "DOCKER"
  
  depends_on = [google_project_service.apis]
}

# Create VPC network
resource "google_compute_network" "flaire_vpc" {
  name                    = "${var.app_name}-vpc"
  auto_create_subnetworks = false
  mtu                     = 1460
  
  depends_on = [google_project_service.apis]
}

# Create subnets
resource "google_compute_subnetwork" "flaire_subnet" {
  name          = "${var.app_name}-subnet"
  ip_cidr_range = "10.0.0.0/24"
  region        = var.region
  network       = google_compute_network.flaire_vpc.id
  
  private_ip_google_access = true
}

# Create Cloud Router
resource "google_compute_router" "flaire_router" {
  name    = "${var.app_name}-router"
  region  = var.region
  network = google_compute_network.flaire_vpc.id
}

# Create NAT Gateway
resource "google_compute_router_nat" "flaire_nat" {
  name                               = "${var.app_name}-nat"
  router                            = google_compute_router.flaire_router.name
  region                            = var.region
  nat_ip_allocate_option            = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
  
  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}

# Create Cloud SQL instance
resource "google_sql_database_instance" "flaire_db" {
  name             = "${var.app_name}-db"
  database_version = "POSTGRES_14"
  region           = var.region
  
  settings {
    tier = "db-f1-micro"
    
    backup_configuration {
      enabled                        = true
      start_time                     = "03:00"
      point_in_time_recovery_enabled = true
      transaction_log_retention_days = 7
      backup_retention_settings {
        retained_backups = 30
        retention_unit   = "COUNT"
      }
    }
    
    ip_configuration {
      ipv4_enabled    = false
      private_network = google_compute_network.flaire_vpc.id
      require_ssl     = true
    }
    
    maintenance_window {
      day          = 7
      hour         = 3
      update_track = "stable"
    }
    
    disk_autoresize = true
    disk_size       = 100
    disk_type       = "PD_SSD"
    
    database_flags {
      name  = "log_statement"
      value = "all"
    }
    
    database_flags {
      name  = "log_min_duration_statement"
      value = "1000"
    }
  }
  
  deletion_protection = true
  
  depends_on = [google_project_service.apis]
}

# Create database
resource "google_sql_database" "flaire_database" {
  name     = "${var.app_name}_db"
  instance = google_sql_database_instance.flaire_db.name
}

# Create database user
resource "google_sql_user" "flaire_user" {
  name     = "${var.app_name}_user"
  instance = google_sql_database_instance.flaire_db.name
  password = var.db_password
}

# Create Redis instance
resource "google_redis_instance" "flaire_redis" {
  name           = "${var.app_name}-redis"
  tier           = "STANDARD_HA"
  memory_size_gb = 1
  region         = var.region
  
  location_id             = "${var.region}-a"
  alternative_location_id = "${var.region}-b"
  
  authorized_network = google_compute_network.flaire_vpc.id
  connect_mode       = "PRIVATE_SERVICE_ACCESS"
  
  redis_version     = "REDIS_6_X"
  display_name      = "Flaire Redis Cache"
  
  depends_on = [google_project_service.apis]
}

# Create Pub/Sub topics
resource "google_pubsub_topic" "flaire_events" {
  name = "${var.app_name}-events"
  
  message_retention_duration = "604800s" # 7 days
  
  depends_on = [google_project_service.apis]
}

resource "google_pubsub_topic" "flaire_notifications" {
  name = "${var.app_name}-notifications"
  
  message_retention_duration = "604800s" # 7 days
  
  depends_on = [google_project_service.apis]
}

# Create Pub/Sub subscriptions
resource "google_pubsub_subscription" "flaire_events_sub" {
  name  = "${var.app_name}-events-sub"
  topic = google_pubsub_topic.flaire_events.name
  
  ack_deadline_seconds = 20
  
  retry_policy {
    minimum_backoff = "10s"
    maximum_backoff = "600s"
  }
  
  dead_letter_policy {
    dead_letter_topic = google_pubsub_topic.flaire_events.name
    max_delivery_attempts = 5
  }
}

# Create Cloud Scheduler jobs
resource "google_cloud_scheduler_job" "flaire_backup" {
  name        = "${var.app_name}-backup"
  description = "Daily backup job for Flaire"
  schedule    = "0 2 * * *"
  time_zone   = "UTC"
  
  http_target {
    http_method = "POST"
    uri         = "https://${var.region}-${var.project_id}.cloudfunctions.net/backup-function"
    
    headers = {
      "Content-Type" = "application/json"
    }
    
    body = base64encode(jsonencode({
      "backup_type" = "full"
      "retention_days" = 30
    }))
  }
  
  depends_on = [google_project_service.apis]
}

# Create monitoring workspace
resource "google_monitoring_workspace" "flaire_workspace" {
  display_name = "Flaire Monitoring"
  
  depends_on = [google_project_service.apis]
}

# Create log-based metrics
resource "google_logging_metric" "flaire_error_rate" {
  name   = "${var.app_name}_error_rate"
  filter = "resource.type=\"cloud_run_revision\" AND severity>=ERROR"
  
  metric_descriptor {
    metric_kind = "GAUGE"
    value_type  = "INT64"
  }
  
  value_extractor = "EXTRACT(jsonPayload.error_count)"
  
  depends_on = [google_project_service.apis]
}

# Create alerting policies
resource "google_monitoring_alert_policy" "flaire_high_error_rate" {
  display_name = "High Error Rate"
  combiner     = "OR"
  
  conditions {
    display_name = "Error rate is high"
    
    condition_threshold {
      filter          = "resource.type=\"cloud_run_revision\" AND metric.type=\"logging.googleapis.com/user/${google_logging_metric.flaire_error_rate.name}\""
      duration        = "300s"
      comparison      = "COMPARISON_GREATER_THAN"
      threshold_value = 10
      
      aggregations {
        alignment_period   = "60s"
        per_series_aligner = "ALIGN_RATE"
      }
    }
  }
  
  notification_channels = [google_monitoring_notification_channel.email.id]
  
  depends_on = [google_project_service.apis]
}

# Create notification channel
resource "google_monitoring_notification_channel" "email" {
  display_name = "Email Notifications"
  type         = "email"
  
  labels = {
    email_address = "alerts@${var.app_name}.com"
  }
  
  depends_on = [google_project_service.apis]
}

# Create Cloud Storage buckets
resource "google_storage_bucket" "flaire_uploads" {
  name          = "${var.project_id}-uploads"
  location      = var.region
  force_destroy = false
  
  uniform_bucket_level_access = true
  
  versioning {
    enabled = true
  }
  
  lifecycle_rule {
    condition {
      age = 365
    }
    action {
      type = "Delete"
    }
  }
  
  lifecycle_rule {
    condition {
      age = 30
    }
    action {
      type = "SetStorageClass"
      storage_class = "NEARLINE"
    }
  }
  
  depends_on = [google_project_service.apis]
}

resource "google_storage_bucket" "flaire_backups" {
  name          = "${var.project_id}-backups"
  location      = var.region
  force_destroy = false
  
  uniform_bucket_level_access = true
  
  versioning {
    enabled = true
  }
  
  lifecycle_rule {
    condition {
      age = 90
    }
    action {
      type = "Delete"
    }
  }
  
  depends_on = [google_project_service.apis]
}

# Create IAM service account
resource "google_service_account" "flaire_deploy" {
  account_id   = "${var.app_name}-deploy"
  display_name = "Flaire Deployment Service Account"
  description  = "Service account for Flaire deployment"
}

# Create IAM roles
resource "google_project_iam_member" "flaire_deploy_roles" {
  for_each = toset([
    "roles/run.admin",
    "roles/cloudsql.client",
    "roles/storage.admin",
    "roles/pubsub.admin",
    "roles/monitoring.metricWriter",
    "roles/logging.logWriter",
    "roles/cloudfunctions.admin",
    "roles/firebase.admin",
  ])
  
  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.flaire_deploy.email}"
}

# Create DNS zone
resource "google_dns_managed_zone" "flaire_zone" {
  name        = "${var.app_name}-zone"
  dns_name    = "${var.app_name}.com."
  description = "DNS zone for ${var.app_name}"
  
  depends_on = [google_project_service.apis]
}

# Create SSL certificate
resource "google_compute_managed_ssl_certificate" "flaire_ssl" {
  name = "${var.app_name}-ssl-cert"
  
  managed {
    domains = ["${var.app_name}.com", "www.${var.app_name}.com", "api.${var.app_name}.com"]
  }
  
  depends_on = [google_dns_managed_zone.flaire_zone]
}

# Create load balancer
resource "google_compute_global_address" "flaire_ip" {
  name = "${var.app_name}-ip"
}

resource "google_compute_backend_service" "flaire_backend" {
  name        = "${var.app_name}-backend"
  protocol    = "HTTP"
  port_name   = "http"
  timeout_sec = 30
  
  health_checks = [google_compute_health_check.flaire_health.id]
}

resource "google_compute_health_check" "flaire_health" {
  name               = "${var.app_name}-health"
  check_interval_sec = 5
  timeout_sec        = 5
  healthy_threshold  = 2
  unhealthy_threshold = 3
  
  http_health_check {
    request_path = "/health"
    port         = "8080"
  }
}

resource "google_compute_url_map" "flaire_lb" {
  name            = "${var.app_name}-lb"
  default_service = google_compute_backend_service.flaire_backend.id
}

resource "google_compute_target_https_proxy" "flaire_proxy" {
  name             = "${var.app_name}-proxy"
  url_map          = google_compute_url_map.flaire_lb.id
  ssl_certificates = [google_compute_managed_ssl_certificate.flaire_ssl.id]
}

resource "google_compute_global_forwarding_rule" "flaire_forwarding" {
  name       = "${var.app_name}-forwarding"
  target     = google_compute_target_https_proxy.flaire_proxy.id
  port_range = "443"
  ip_address = google_compute_global_address.flaire_ip.address
}

# Outputs
output "project_id" {
  description = "The GCP project ID"
  value       = var.project_id
}

output "region" {
  description = "The GCP region"
  value       = var.region
}

output "database_connection_name" {
  description = "Cloud SQL connection name"
  value       = google_sql_database_instance.flaire_db.connection_name
}

output "redis_host" {
  description = "Redis instance host"
  value       = google_redis_instance.flaire_redis.host
}

output "load_balancer_ip" {
  description = "Load balancer IP address"
  value       = google_compute_global_address.flaire_ip.address
}

output "dns_zone_name" {
  description = "DNS zone name"
  value       = google_dns_managed_zone.flaire_zone.name
}

output "dns_name_servers" {
  description = "DNS name servers"
  value       = google_dns_managed_zone.flaire_zone.name_servers
}

