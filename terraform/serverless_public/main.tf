terraform {
  required_version = ">= 1.5.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 5.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

# ------- Enable required APIs -------
resource "google_project_service" "services" {
  for_each = toset([
    "compute.googleapis.com",
    "run.googleapis.com",
    "vpcaccess.googleapis.com",
    "sqladmin.googleapis.com",
    "servicenetworking.googleapis.com"
  ])
  project = var.project_id
  service = each.value
  disable_on_destroy = false
}

# ------- Network + Subnet for Serverless VPC Connector -------
resource "google_compute_network" "vpc" {
  name                    = "${var.project_name}-vpc"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "serverless" {
  name          = "${var.project_name}-serverless-subnet"
  ip_cidr_range = var.serverless_subnet_cidr
  region        = var.region
  network       = google_compute_network.vpc.id
}

resource "google_vpc_access_connector" "connector" {
  name   = "${var.project_name}-connector"
  region = var.region
  network = google_compute_network.vpc.name
  subnet  = google_compute_subnetwork.serverless.name
  depends_on = [google_project_service.services]
}

# ------- Private Service Connect for Cloud SQL (Private IP) -------
resource "google_compute_global_address" "private_ip" {
  name          = "${var.project_name}-psc"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = google_compute_network.vpc.id
}

resource "google_service_networking_connection" "private_vpc_connection" {
  network                 = google_compute_network.vpc.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_ip.name]
  depends_on              = [google_project_service.services]
}

# ------- Cloud SQL (PostgreSQL) with Private IP -------
resource "google_sql_database_instance" "db" {
  name             = "${var.project_name}-pg"
  database_version = "POSTGRES_15"
  region           = var.region

  settings {
    tier = var.db_tier
    ip_configuration {
      ipv4_enabled    = false
      private_network = google_compute_network.vpc.id
    }
  }
  depends_on = [google_service_networking_connection.private_vpc_connection]
}

resource "google_sql_user" "dbuser" {
  name     = var.db_username
  instance = google_sql_database_instance.db.name
  password = var.db_password
}

resource "google_sql_database" "appdb" {
  name     = var.db_name
  instance = google_sql_database_instance.db.name
}

# ------- Cloud Run (v2) -------
resource "google_cloud_run_v2_service" "app" {
  name     = "${var.project_name}-app"
  location = var.region

  template {
    containers {
      image = var.container_image
      ports { container_port = var.container_port }
      env {
        name  = "DB_HOST"
        value = google_sql_database_instance.db.private_ip_address
      }
      env { name = "DB_NAME"  value = var.db_name }
      env { name = "DB_USER"  value = var.db_username }
      env { name = "DB_PASS"  value = var.db_password }
    }
    vpc_access {
      connector = google_vpc_access_connector.connector.id
      egress    = "ALL_TRAFFIC"
    }
  }

  ingress = "INGRESS_TRAFFIC_ALL"
  depends_on = [google_project_service.services]
}

# Allow unauthenticated
resource "google_cloud_run_v2_service_iam_member" "invoker" {
  name     = google_cloud_run_v2_service.app.name
  location = google_cloud_run_v2_service.app.location
  role     = "roles/run.invoker"
  member   = "allUsers"
}

output "cloud_run_url" {
  value = google_cloud_run_v2_service.app.uri
}

output "db_private_ip" {
  value = google_sql_database_instance.db.private_ip_address
}

output "vpc_name" {
  value = google_compute_network.vpc.name
}
