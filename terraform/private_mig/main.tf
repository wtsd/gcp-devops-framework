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

# ------- APIs -------
resource "google_project_service" "services" {
  for_each = toset([
    "compute.googleapis.com",
    "sqladmin.googleapis.com",
    "servicenetworking.googleapis.com"
  ])
  project = var.project_id
  service = each.value
  disable_on_destroy = false
}

# ------- Network, Subnets -------
resource "google_compute_network" "vpc" {
  name                    = "${var.project_name}-vpc"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "subnet1" {
  name          = "${var.project_name}-subnet-a"
  ip_cidr_range = var.subnet_cidr_1
  region        = var.region
  network       = google_compute_network.vpc.id
  private_ip_google_access = true
}

resource "google_compute_subnetwork" "subnet2" {
  name          = "${var.project_name}-subnet-b"
  ip_cidr_range = var.subnet_cidr_2
  region        = var.region
  network       = google_compute_network.vpc.id
  private_ip_google_access = true
}

# ------- Cloud Router + NAT -------
resource "google_compute_router" "router" {
  name    = "${var.project_name}-router"
  region  = var.region
  network = google_compute_network.vpc.id
}

resource "google_compute_router_nat" "nat" {
  name                               = "${var.project_name}-nat"
  router                             = google_compute_router.router.name
  region                             = var.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"
  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }
}

# ------- Private Service Connect for Cloud SQL -------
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

# ------- Cloud SQL (PostgreSQL) Private IP -------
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

# ------- Instance Template (NGINX) -------
resource "google_compute_instance_template" "tmpl" {
  name_prefix = "${var.project_name}-tmpl-"
  machine_type = var.machine_type
  region       = var.region

  tags = ["${var.project_name}-web"]

  disk {
    source_image = "projects/debian-cloud/global/images/family/debian-12"
    auto_delete  = true
    boot         = true
  }

  network_interface {
    subnetwork = google_compute_subnetwork.subnet1.id
    # No external IP
  }

  metadata_startup_script = <<-EOT
    #!/bin/bash
    set -euo pipefail
    apt-get update -y
    apt-get install -y nginx
    echo "<h1>${var.project_name} - $(hostname)</h1>" > /var/www/html/index.html
    systemctl enable nginx
    systemctl restart nginx
  EOT
}

# ------- Zonal MIGs (two zones) -------
resource "google_compute_instance_group_manager" "mig_a" {
  name               = "${var.project_name}-mig-a"
  base_instance_name = "${var.project_name}-a"
  zone               = var.zones[0]
  version {
    instance_template = google_compute_instance_template.tmpl.self_link
  }
  target_size = var.desired_size
}

resource "google_compute_instance_group_manager" "mig_b" {
  name               = "${var.project_name}-mig-b"
  base_instance_name = "${var.project_name}-b"
  zone               = var.zones[1]
  version {
    instance_template = google_compute_instance_template.tmpl.self_link
  }
  target_size = var.desired_size
}

# Attach named port 'http' to both instance groups
resource "google_compute_instance_group_named_port" "np_a" {
  group = google_compute_instance_group_manager.mig_a.instance_group
  name  = "http"
  port  = 80
  zone  = var.zones[0]
}

resource "google_compute_instance_group_named_port" "np_b" {
  group = google_compute_instance_group_manager.mig_b.instance_group
  name  = "http"
  port  = 80
  zone  = var.zones[1]
}

# ------- Firewall (LB/HC source ranges) -------
resource "google_compute_firewall" "allow_lb_hc" {
  name    = "${var.project_name}-allow-lb-hc"
  network = google_compute_network.vpc.name
  allows {
    protocol = "tcp"
    ports    = ["80"]
  }
  source_ranges = ["130.211.0.0/22", "35.191.0.0/16"]
  target_tags   = ["${var.project_name}-web"]
}

# ------- Health Check -------
resource "google_compute_health_check" "hc" {
  name               = "${var.project_name}-hc"
  check_interval_sec = 5
  timeout_sec        = 5
  healthy_threshold  = 2
  unhealthy_threshold = 2

  http_health_check {
    port = 80
    request_path = "/"
  }
}

# ------- Backend Service (global) -------
resource "google_compute_backend_service" "backend" {
  name                  = "${var.project_name}-backend"
  protocol              = "HTTP"
  port_name             = "http"
  timeout_sec           = 30
  health_checks         = [google_compute_health_check.hc.id]

  backend {
    group = google_compute_instance_group_manager.mig_a.instance_group
  }
  backend {
    group = google_compute_instance_group_manager.mig_b.instance_group
  }
}

# ------- URL Map -------
resource "google_compute_url_map" "urlmap" {
  name            = "${var.project_name}-urlmap"
  default_service = google_compute_backend_service.backend.id
}

# ------- SSL Cert (optional) -------
resource "google_compute_managed_ssl_certificate" "cert" {
  count = var.domain_name == "" ? 0 : 1
  name  = "${var.project_name}-cert"
  managed {
    domains = [var.domain_name]
  }
}

# ------- Target Proxies & Forwarding Rules -------
resource "google_compute_target_http_proxy" "http_proxy" {
  name    = "${var.project_name}-http-proxy"
  url_map = google_compute_url_map.urlmap.id
}

resource "google_compute_global_forwarding_rule" "http_rule" {
  name                  = "${var.project_name}-http"
  port_range            = "80"
  target                = google_compute_target_http_proxy.http_proxy.id
  load_balancing_scheme = "EXTERNAL"
  ip_protocol           = "TCP"
}

resource "google_compute_target_https_proxy" "https_proxy" {
  count   = var.domain_name == "" ? 0 : 1
  name    = "${var.project_name}-https-proxy"
  url_map = google_compute_url_map.urlmap.id
  ssl_certificates = [google_compute_managed_ssl_certificate.cert[0].id]
}

resource "google_compute_global_address" "lb_ip" {
  name = "${var.project_name}-lb-ip"
}

resource "google_compute_global_forwarding_rule" "https_rule" {
  count                = var.domain_name == "" ? 0 : 1
  name                 = "${var.project_name}-https"
  port_range           = "443"
  target               = google_compute_target_https_proxy.https_proxy[0].id
  load_balancing_scheme = "EXTERNAL"
  ip_protocol          = "TCP"
  ip_address           = google_compute_global_address.lb_ip.address
}

# ------- Outputs -------
output "lb_ip" {
  value = google_compute_global_address.lb_ip.address
}

output "http_url" {
  value = "http://${google_compute_global_address.lb_ip.address}"
}

output "db_private_ip" {
  value = google_sql_database_instance.db.private_ip_address
}
