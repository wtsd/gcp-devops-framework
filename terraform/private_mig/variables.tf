variable "project_id" { type = string }
variable "region" { type = string }
variable "zones"  { type = list(string) }

variable "project_name" { type = string default = "private-mig" }

variable "subnet_cidr_1" { type = string default = "10.100.10.0/24" }
variable "subnet_cidr_2" { type = string default = "10.100.20.0/24" }

variable "machine_type" { type = string default = "e2-micro" }
variable "desired_size" { type = number default = 1 }

variable "db_name"     { type = string default = "appdb" }
variable "db_username" { type = string default = "appuser" }
variable "db_password" { type = string }
variable "db_tier"     { type = string default = "db-custom-1-3840" }

# Optional: set to a DNS name you control in a Cloud DNS zone
variable "domain_name" { type = string default = "" }
