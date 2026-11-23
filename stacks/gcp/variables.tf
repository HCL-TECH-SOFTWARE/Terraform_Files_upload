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

variable "gcp_project_id" {
  type = string
}

variable "gcp_region" {
  type    = string
  default = "us-central1"
}

variable "cluster_name" {
  type    = string
  default = "autopilot-cluster-1"
}

variable "cluster_mode" {
  type    = string
  default = "AUTOPILOT"
}

variable "network_name" {
  type = string
}

variable "subnetwork_name" {
  type = string
}

variable "node_locations" {
  type    = list(string)
  default = ["us-central1-a", "us-central1-b", "us-central1-c", "us-central1-f"]
}

variable "cluster_secondary_range_name" {
  type    = string
  default = null
}

variable "services_secondary_range_name" {
  type    = string
  default = null
}

variable "cluster_ipv4_cidr_block" {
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

variable "filestore_zone" {
  type    = string
  default = "us-central1-a"
}

variable "filestore_capacity_gb" {
  type    = number
  default = 1024
}

variable "filestore_share_name" {
  type    = string
  default = "shared-storage"
}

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
  default   = null
  sensitive = true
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

variable "enable_bootstrap" {
  type    = bool
  default = true
}

variable "enable_istio" {
  type    = bool
  default = true
}

variable "enable_traefik" {
  type    = bool
  default = false
}

variable "cert_manager_version" {
  type    = string
  default = "v1.16.3"
}

variable "istio_version" {
  type    = string
  default = "1.23.4"
}

variable "traefik_version" {
  type    = string
  default = "41.1.1"
}

variable "filestore_pv_capacity" {
  type    = string
  default = "30Gi"
}

variable "filestore_pv_name" {
  type    = string
  default = "standard-pv"
}
