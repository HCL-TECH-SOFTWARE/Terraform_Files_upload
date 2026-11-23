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

# ==============================================================================
# terraform required providers and configuration
# ==============================================================================

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 3.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = ">= 3.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 3.0"
    }
  }
  required_version = "= 1.6.6"
}

provider "azurerm" {
  features {
    postgresql_flexible_server {
      restart_server_on_configuration_value_change = false
    }
  }
}

locals {
  default_kubeconfig_path   = path.cwd
  kubeconfig_file_candidate = var.kubeconfig_path != "" ? var.kubeconfig_path : local.default_kubeconfig_path
  resolved_kubeconfig_path  = try(fileexists(local.kubeconfig_file_candidate), false) ? local.kubeconfig_file_candidate : null
}

provider "kubernetes" {
  config_path            = local.resolved_kubeconfig_path
  host                   = local.resolved_kubeconfig_path == null ? try(module.aks.host, null) : null
  client_certificate     = local.resolved_kubeconfig_path == null ? (try(module.aks.client_certificate, "") != "" ? base64decode(module.aks.client_certificate) : null) : null
  client_key             = local.resolved_kubeconfig_path == null ? (try(module.aks.client_key, "") != "" ? base64decode(module.aks.client_key) : null) : null
  cluster_ca_certificate = local.resolved_kubeconfig_path == null ? (try(module.aks.cluster_ca_certificate, "") != "" ? base64decode(module.aks.cluster_ca_certificate) : null) : null
}

provider "helm" {
  kubernetes = {
    config_path            = local.resolved_kubeconfig_path
    host                   = local.resolved_kubeconfig_path == null ? try(module.aks.host, null) : null
    client_certificate     = local.resolved_kubeconfig_path == null ? (try(module.aks.client_certificate, "") != "" ? base64decode(module.aks.client_certificate) : null) : null
    client_key             = local.resolved_kubeconfig_path == null ? (try(module.aks.client_key, "") != "" ? base64decode(module.aks.client_key) : null) : null
    cluster_ca_certificate = local.resolved_kubeconfig_path == null ? (try(module.aks.cluster_ca_certificate, "") != "" ? base64decode(module.aks.cluster_ca_certificate) : null) : null
  }
}

# ==============================================================================
# Root Infrastructure Orchestration
# ==============================================================================

module "storage_account" {
  source                     = "./modules/storage-account"
  create_storage_account     = var.create_storage_account
  storage_account_name       = var.storage_account_name
  resource_group_name        = var.resource_group_name
  storage_account_location   = var.location
  file_share_name            = var.file_share_name
  virtual_network_subnet_ids = [var.aks_subnet_id]
  tags                       = var.tags
}

module "sql" {
  source                         = "./modules/sql/postgresql"
  database_server_name           = var.database_server_name
  database_admin_username        = var.database_admin_username
  database_admin_password        = var.database_admin_password
  database_name                  = var.database_name
  resource_group_name            = var.resource_group_name
  db_type                        = var.db_type
  pg_version                     = var.pg_version
  sku_name                       = var.sku_name
  storage_mb                     = var.storage_mb
  database_subnet_id             = var.database_subnet_id
  vnet_id                        = var.vnet_id
  database_backup_retention_days = var.database_backup_retention_days
  location                       = var.location
  public_network_access_enabled  = var.public_network_access_enabled
  availability_zone              = var.availability_zone
  tags                           = var.tags
}

module "aks" {
  source              = "./modules/aks"
  create_aks_cluster  = var.create_aks_cluster
  location            = var.location
  resource_group_name = var.resource_group_name
  cluster_name        = var.cluster_name
  dns_prefix          = var.dns_prefix
  kubernetes_version  = var.kubernetes_version
  sku_tier            = var.sku_tier
  node_count          = var.node_count
  node_min_count      = var.node_min_count
  node_max_count      = var.node_max_count
  vm_size             = var.vm_size
  os_disk_size_gb     = var.os_disk_size_gb
  vnet_subnet_id      = var.aks_subnet_id
  admin_username      = var.admin_username
  ssh_public_key_path = var.ssh_public_key_path
  dns_service_ip      = var.dns_service_ip
  service_cidr        = var.service_cidr
  aks_zones           = var.aks_zones
  kubeconfig_path     = var.kubeconfig_path
  tags                = var.tags

  install_cert_manager = var.install_cert_manager
  install_istio        = var.install_istio
  install_gateway_api  = var.install_gateway_api
  gateway_api_channel  = var.gateway_api_channel
  gateway_api_version  = var.gateway_api_version
  create_pv            = var.create_pv && var.storage_account_name != null && var.storage_account_name != ""
  pv_resource_group    = var.resource_group_name
  pv_storage_account   = try(module.storage_account.storage_account_name[0], "")
  pv_share_name        = var.pv_share_name
  pv_name              = var.pv_name
  pv_storage_class     = var.pv_storage_class
  pv_capacity          = var.pv_capacity
  pv_namespace         = var.pv_namespace

  depends_on = [module.storage_account]
}






# ==============================================================================
# Root Outputs
# ==============================================================================

output "aks_cluster_name" {
  description = "Name of the provisioned AKS cluster"
  value       = module.aks.cluster_name
}

output "aks_cluster_id" {
  description = "Resource ID of the provisioned AKS cluster"
  value       = module.aks.cluster_id
}

output "aks_kubeconfig_path" {
  description = "Path where the cluster kubeconfig file was written"
  value       = module.aks.kubeconfig_path
}

output "storage_account_name" {
  description = "Name of the provisioned storage account"
  value       = module.storage_account.storage_account_name
}

output "database_server_name" {
  description = "Name of the database server"
  value       = module.sql.postgres_server_name
}

output "database_server_fqdn" {
  description = "Fully qualified domain name of the database server"
  value       = module.sql.postgres_server_fqdn
}

output "database_name" {
  description = "Name of the database"
  value       = module.sql.postgres_database_name
}
