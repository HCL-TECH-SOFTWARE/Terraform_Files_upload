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

terraform {
  required_version = "= 1.6.6"
}

module "gcp" {
  source = "./modules/gcp"

  gcp_project_id  = var.gcp_project_id
  gcp_region      = var.gcp_region
  cluster_name    = var.cluster_name
  cluster_mode    = var.cluster_mode
  network_name    = var.network_name
  subnetwork_name = var.subnetwork_name

  node_locations = var.node_locations

  cluster_secondary_range_name  = var.cluster_secondary_range_name
  services_secondary_range_name = var.services_secondary_range_name
  cluster_ipv4_cidr_block       = var.cluster_ipv4_cidr_block
  services_ipv4_cidr_block      = var.services_ipv4_cidr_block

  bucket_name   = var.bucket_name
  enable_bucket = var.enable_bucket

  enable_filestore      = var.enable_filestore
  filestore_name        = var.filestore_name
  filestore_tier        = var.filestore_tier
  filestore_zone        = var.filestore_zone
  filestore_capacity_gb = var.filestore_capacity_gb
  filestore_share_name  = var.filestore_share_name

  enable_cloud_sql              = var.enable_cloud_sql
  cloud_sql_instance_name       = var.cloud_sql_instance_name
  cloud_sql_database_version    = var.cloud_sql_database_version
  cloud_sql_tier                = var.cloud_sql_tier
  cloud_sql_availability_type   = var.cloud_sql_availability_type
  cloud_sql_disk_type           = var.cloud_sql_disk_type
  cloud_sql_disk_size           = var.cloud_sql_disk_size
  cloud_sql_deletion_protection = var.cloud_sql_deletion_protection
  cloud_sql_root_password       = var.cloud_sql_root_password

  standard_node_pool_name    = var.standard_node_pool_name
  standard_node_machine_type = var.standard_node_machine_type
  standard_node_disk_type    = var.standard_node_disk_type
  standard_node_disk_size_gb = var.standard_node_disk_size_gb
  standard_node_count        = var.standard_node_count
  standard_node_labels       = var.standard_node_labels

  enable_bootstrap      = var.enable_bootstrap
  enable_istio          = var.enable_istio
  enable_traefik        = var.enable_traefik
  cert_manager_version  = var.cert_manager_version
  istio_version         = var.istio_version
  traefik_version       = var.traefik_version
  filestore_pv_capacity = var.filestore_pv_capacity
  filestore_pv_name     = var.filestore_pv_name
}

output "cluster_name" {
  value = module.gcp.cluster_name
}

output "cluster_endpoint" {
  value = module.gcp.cluster_endpoint
}

output "bucket_name" {
  value = module.gcp.bucket_name
}

output "filestore_ip_address" {
  value = module.gcp.filestore_ip_address
}

output "cloud_sql_connection_name" {
  value = module.gcp.cloud_sql_connection_name
}

output "cloud_sql_first_ip" {
  value = module.gcp.cloud_sql_first_ip
}

output "cert_manager_status" {
  value = module.gcp.cert_manager_status
}

output "istiod_status" {
  value = module.gcp.istiod_status
}

output "traefik_status" {
  value = module.gcp.traefik_status
}

output "filestore_storage_class_name" {
  value = module.gcp.filestore_storage_class_name
}

output "filestore_pv_name_out" {
  value = module.gcp.filestore_pv_name_out
}
