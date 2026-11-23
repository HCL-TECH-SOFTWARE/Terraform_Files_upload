# Copyright 2026 HCL America, Inc.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

data "google_client_config" "default" {}

terraform {
  required_version = ">= 1.2"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.0"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.9"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
  }
}

provider "google" {
  project = var.gcp_project_id
  region  = var.gcp_region
}

# =========================
# Variables
# =========================
variable "gcp_project_id" { type = string }
variable "gcp_region" {
  type    = string
  default = "us-central1"
}
variable "cluster_name" {
  type    = string
  default = "autopilot-cluster-1"

  validation {
    condition     = can(regex("^[a-z]([-a-z0-9]*[a-z0-9])?$", var.cluster_name))
    error_message = "cluster_name must start with a lowercase letter, use only lowercase letters/numbers/hyphens, and end with a letter or number."
  }
}
variable "cluster_mode" {
  type    = string
  default = "AUTOPILOT"

  validation {
    condition     = contains(["AUTOPILOT", "STANDARD"], upper(var.cluster_mode))
    error_message = "cluster_mode must be either AUTOPILOT or STANDARD."
  }
}
variable "network_name" { type = string }
variable "subnetwork_name" { type = string }

variable "node_locations" {
  type    = list(string)
  default = ["us-central1-a", "us-central1-b", "us-central1-c", "us-central1-f"]
}

variable "cluster_ipv4_cidr_block" {
  type    = string
  default = null
}
variable "cluster_secondary_range_name" {
  type    = string
  default = null
}
variable "services_secondary_range_name" {
  type    = string
  default = null
}
variable "services_ipv4_cidr_block" {
  type    = string
  default = null
}

variable "bucket_name" {
  type    = string
  default = "storage-bucket"
}
variable "enable_bucket" {
  type    = bool
  default = false
}

# Filestore optional
variable "enable_filestore" {
  type    = bool
  default = false
}
variable "filestore_name" {
  type    = string
  default = "filestore-instance"
}
variable "filestore_tier" {
  type    = string
  default = "STANDARD"
}
variable "filestore_capacity_gb" {
  type    = number
  default = 1024
}
variable "filestore_zone" {
  type    = string
  default = "us-central1-a"

  validation {
    condition     = can(regex("^[a-z]+-[a-z]+[0-9]-[a-z]$", var.filestore_zone))
    error_message = "filestore_zone must be a valid GCP zone, for example us-central1-a."
  }
}
variable "filestore_share_name" {
  type    = string
  default = "shared-storage"
}

# Cloud SQL optional
variable "enable_cloud_sql" {
  type    = bool
  default = false
}
variable "cloud_sql_instance_name" {
  type    = string
  default = "asocdev-sql"
}
variable "cloud_sql_database_version" {
  type    = string
  default = "POSTGRES_15"
}
variable "cloud_sql_tier" {
  type    = string
  default = "db-custom-1-3840"
}
variable "cloud_sql_availability_type" {
  type    = string
  default = "ZONAL"
}
variable "cloud_sql_disk_type" {
  type    = string
  default = "PD_SSD"
}
variable "cloud_sql_disk_size" {
  type    = number
  default = 20
}
variable "cloud_sql_deletion_protection" {
  type    = bool
  default = true
}
variable "cloud_sql_root_password" {
  type      = string
  sensitive = true
  default   = null
}

variable "standard_node_pool_name" {
  type    = string
  default = "primary-node-pool"
}
variable "standard_node_machine_type" {
  type    = string
  default = "e2-standard-2"
}
variable "standard_node_disk_type" {
  type    = string
  default = "pd-standard"
}
variable "standard_node_disk_size_gb" {
  type    = number
  default = 50
}
variable "standard_node_count" {
  type    = number
  default = 1
}
variable "standard_node_labels" {
  type    = map(string)
  default = {}
}

# =========================
# GKE Cluster
# =========================
resource "google_container_cluster" "gke_cluster" {
  name                     = var.cluster_name
  location                 = var.gcp_region
  project                  = var.gcp_project_id
  enable_autopilot         = upper(var.cluster_mode) == "AUTOPILOT" ? true : null
  remove_default_node_pool = upper(var.cluster_mode) == "STANDARD" ? true : null
  initial_node_count       = upper(var.cluster_mode) == "STANDARD" ? var.standard_node_count : null

  network           = var.network_name
  subnetwork        = var.subnetwork_name
  networking_mode   = "VPC_NATIVE"
  datapath_provider = "ADVANCED_DATAPATH"

  node_locations = var.node_locations

  # Switch between secondary-range mode and CIDR mode without calling functions on nulls.
  # Secondary-range mode is enabled only when both names are non-null and non-empty.
  ip_allocation_policy {
    cluster_secondary_range_name  = var.cluster_secondary_range_name != null && var.cluster_secondary_range_name != "" && var.services_secondary_range_name != null && var.services_secondary_range_name != "" ? var.cluster_secondary_range_name : null
    services_secondary_range_name = var.cluster_secondary_range_name != null && var.cluster_secondary_range_name != "" && var.services_secondary_range_name != null && var.services_secondary_range_name != "" ? var.services_secondary_range_name : null
    cluster_ipv4_cidr_block       = var.cluster_secondary_range_name != null && var.cluster_secondary_range_name != "" && var.services_secondary_range_name != null && var.services_secondary_range_name != "" ? null : var.cluster_ipv4_cidr_block
    services_ipv4_cidr_block      = var.cluster_secondary_range_name != null && var.cluster_secondary_range_name != "" && var.services_secondary_range_name != null && var.services_secondary_range_name != "" ? null : var.services_ipv4_cidr_block
    stack_type                    = "IPV4"
    pod_cidr_overprovision_config {
      disabled = false
    }
  }

  dns_config {
    cluster_dns        = "CLOUD_DNS"
    cluster_dns_domain = "cluster.local"
    cluster_dns_scope  = "CLUSTER_SCOPE"
  }

  gateway_api_config {
    channel = "CHANNEL_STANDARD"
  }

  private_cluster_config {
    enable_private_endpoint = false
    enable_private_nodes    = false
    master_global_access_config {
      enabled = false
    }
  }

  release_channel {
    channel = "REGULAR"
  }

  addons_config {
    gce_persistent_disk_csi_driver_config { enabled = true }
    dns_cache_config { enabled = upper(var.cluster_mode) == "STANDARD" }
    gcp_filestore_csi_driver_config { enabled = var.enable_filestore }
    gcs_fuse_csi_driver_config { enabled = true }
    gke_backup_agent_config { enabled = false }
    http_load_balancing { disabled = false }
    ray_operator_config { enabled = false }
  }

  cluster_autoscaling {
    autoscaling_profile = "OPTIMIZE_UTILIZATION"
  }

  logging_config {
    enable_components = ["SYSTEM_COMPONENTS", "WORKLOADS"]
  }

  monitoring_config {
    enable_components = [
      "SYSTEM_COMPONENTS", "STORAGE", "HPA", "POD",
      "DAEMONSET", "DEPLOYMENT", "STATEFULSET",
      "CADVISOR", "KUBELET", "DCGM", "JOBSET"
    ]
    advanced_datapath_observability_config {
      enable_metrics = true
      enable_relay   = false
    }
    managed_prometheus {
      enabled = true
    }
  }

  master_auth {
    client_certificate_config {
      issue_client_certificate = false
    }
  }

  workload_identity_config {
    workload_pool = "${var.gcp_project_id}.svc.id.goog"
  }

  binary_authorization {
    evaluation_mode = "DISABLED"
  }

  security_posture_config {
    mode               = "BASIC"
    vulnerability_mode = "VULNERABILITY_DISABLED"
  }

  database_encryption {
    state = "DECRYPTED"
  }

  vertical_pod_autoscaling { enabled = true }

  default_snat_status { disabled = false }

  service_external_ips_config { enabled = false }

  notification_config {
    pubsub { enabled = false }
  }

  resource_labels     = {}
  deletion_protection = false #true
}

resource "google_container_node_pool" "standard_node_pool" {
  count    = upper(var.cluster_mode) == "STANDARD" ? 1 : 0
  name     = var.standard_node_pool_name
  project  = var.gcp_project_id
  location = var.gcp_region
  cluster  = google_container_cluster.gke_cluster.name

  node_count     = var.standard_node_count
  node_locations = var.node_locations

  node_config {
    machine_type = var.standard_node_machine_type
    disk_type    = var.standard_node_disk_type
    disk_size_gb = var.standard_node_disk_size_gb
    labels       = var.standard_node_labels

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }
}

# =========================
# Cloud Storage
# =========================
resource "google_storage_bucket" "bucket" {
  count         = var.enable_bucket ? 1 : 0
  name          = "${var.gcp_project_id}-${var.bucket_name}"
  location      = var.gcp_region
  force_destroy = false
  project       = var.gcp_project_id

  uniform_bucket_level_access = true

  versioning {
    enabled = true
  }
}

# =========================
# Filestore (optional)
# =========================
resource "google_filestore_instance" "filestore" {
  count    = var.enable_filestore ? 1 : 0
  name     = var.filestore_name
  location = var.filestore_zone
  tier     = var.filestore_tier
  project  = var.gcp_project_id

  file_shares {
    capacity_gb = var.filestore_capacity_gb
    name        = var.filestore_share_name
  }

  networks {
    network = var.network_name
    modes   = ["MODE_IPV4"]
  }
}

# =========================
# Cloud SQL (optional)
# =========================
resource "google_sql_database_instance" "cloud_sql" {
  count               = var.enable_cloud_sql ? 1 : 0
  name                = var.cloud_sql_instance_name
  project             = var.gcp_project_id
  region              = var.gcp_region
  database_version    = var.cloud_sql_database_version
  deletion_protection = var.cloud_sql_deletion_protection
  root_password       = var.cloud_sql_root_password

  lifecycle {
    precondition {
      condition     = !startswith(upper(var.cloud_sql_database_version), "SQLSERVER_") || try(length(trimspace(var.cloud_sql_root_password)) > 0, false)
      error_message = "cloud_sql_root_password must be supplied when creating a SQL Server instance. Set it securely with the TF_VAR_cloud_sql_root_password environment variable."
    }
  }

  settings {
    tier              = var.cloud_sql_tier
    availability_type = var.cloud_sql_availability_type
    disk_type         = var.cloud_sql_disk_type
    disk_size         = var.cloud_sql_disk_size
    disk_autoresize   = true

    ip_configuration {
      ipv4_enabled = true
    }
  }
}

# =========================
# Outputs
# =========================
output "cluster_name" {
  value = google_container_cluster.gke_cluster.name
}

output "cluster_endpoint" {
  value = google_container_cluster.gke_cluster.endpoint
}

output "bucket_name" {
  value = try(google_storage_bucket.bucket[0].name, null)
}

output "filestore_ip_address" {
  value = try(google_filestore_instance.filestore[0].networks[0].ip_addresses[0], null)
}

output "cloud_sql_connection_name" {
  value = try(google_sql_database_instance.cloud_sql[0].connection_name, null)
}

output "cloud_sql_first_ip" {
  value = try(google_sql_database_instance.cloud_sql[0].first_ip_address, null)
}
