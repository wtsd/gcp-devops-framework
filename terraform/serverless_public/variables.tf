variable "project_id" { type = string }
variable "region" { type = string }
variable "project_name" { type = string  default = "serverless-web" }

variable "serverless_subnet_cidr" { type = string  default = "10.90.0.0/28" }

variable "container_image" { type = string  default = "us-docker.pkg.dev/cloudrun/container/hello" }
variable "container_port"  { type = number  default = 8080 }

variable "db_name"      { type = string default = "appdb" }
variable "db_username"  { type = string default = "appuser" }
variable "db_password"  { type = string }
variable "db_tier"      { type = string default = "db-custom-1-3840" }
