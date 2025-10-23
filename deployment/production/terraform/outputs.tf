# Outputs for Flaire Production Infrastructure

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

output "web_service_url" {
  description = "Web service URL"
  value       = "https://${var.domain}"
}

output "api_service_url" {
  description = "API service URL"
  value       = "https://api.${var.domain}"
}

output "monitoring_dashboard_url" {
  description = "Monitoring dashboard URL"
  value       = "https://console.cloud.google.com/monitoring"
}

output "artifact_registry_url" {
  description = "Artifact Registry URL"
  value       = google_artifact_registry_repository.flaire_repo.name
}

