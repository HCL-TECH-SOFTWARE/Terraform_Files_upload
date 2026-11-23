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
# Root Input Variables
# ==============================================================================

variable "resource_group_name" {
  type        = string
  description = "The name of the resource group for general resources"
}

variable "location" {
  type        = string
  description = "Azure region where resources will be created"
  default     = "eastus2"
}

variable "tags" {
  type        = map(string)
  description = "Tags applied to all deployed resources"
  default     = {}
}

variable "vnet_id" {
  type        = string
  description = "Virtual network resource ID"
}

variable "create_storage_account" {
  type        = bool
  description = "Whether to create the Storage Account"
  default     = true
}

variable "storage_account_name" {
  type        = string
  description = "Name of the storage account"
  default     = ""
}

variable "storage_account_location" {
  type        = string
  description = "Location for the storage account"
  default     = "eastus2"
}

variable "aks_subnet_id" {
  type        = string
  description = "Subnet ID for the AKS cluster"
}

variable "file_share_name" {
  type        = string
  description = "Name of the NFS file share"
}

variable "virtual_network_subnet_ids" {
  type        = list(string)
  description = "Subnets permitted network access to the storage account"
  default     = []
}

variable "db_type" {
  type        = string
  description = "Type of database to deploy: 'postgresql' or 'mssql'"
  default     = "postgresql"
}

variable "database_server_name" {
  type        = string
  description = "Name of the database server"
}

variable "database_name" {
  type        = string
  description = "Name of the database"
}

variable "database_admin_username" {
  type        = string
  description = "Administrator login for database"
}

variable "database_admin_password" {
  type        = string
  description = "Administrator password for database"
  sensitive   = true
}

variable "pg_version" {
  type        = string
  description = "PostgreSQL engine version"
  default     = "17"
}

variable "mssql_version" {
  type        = string
  description = "MSSQL Server version"
  default     = "12.0"
}

variable "sku_name" {
  type        = string
  description = "Database SKU tier"
}

variable "storage_mb" {
  type        = number
  description = "Database storage allocation in MB"
}

variable "database_subnet_id" {
  type        = string
  description = "Subnet ID for database private endpoint"
  default     = ""
}

variable "database_backup_retention_days" {
  type        = number
  description = "Backup retention days"
  default     = 7
}

variable "public_network_access_enabled" {
  type        = bool
  description = "Allow public network access to the database"
  default     = true
}

variable "availability_zone" {
  type        = string
  description = "Availability zone for database server ('1', '2', '3')"
  default     = "1"
}

variable "enable_private_endpoint" {
  type        = bool
  description = "Create private endpoint and private DNS zone for database"
  default     = false
}

variable "create_aks_cluster" {
  type        = bool
  description = "Whether to create the AKS cluster"
  default     = true
}

variable "cluster_name" {
  type        = string
  description = "Name of the AKS cluster"
}

variable "dns_prefix" {
  type        = string
  description = "DNS prefix for the AKS cluster"
  default     = "aks"
}

variable "kubernetes_version" {
  type        = string
  description = "Kubernetes control plane version"
  default     = "1.35"
}

variable "sku_tier" {
  type        = string
  description = "SKU tier (Free, Standard, Premium)"
  default     = "Free"
}

variable "node_count" {
  type        = number
  description = "Initial node pool count"
  default     = 2
}

variable "node_min_count" {
  type        = number
  description = "Minimum node count for autoscaling"
  default     = 1
}

variable "node_max_count" {
  type        = number
  description = "Maximum node count for autoscaling"
  default     = 4
}

variable "vm_size" {
  type        = string
  description = "VM size for cluster agent nodes"
  default     = "Standard_D16s_v5"
}

variable "os_disk_size_gb" {
  type        = number
  description = "OS disk size in GB"
  default     = 128
}

variable "admin_username" {
  type        = string
  description = "Linux administrator username for cluster nodes"
  default     = "azureuser"
}

variable "ssh_public_key_path" {
  type        = string
  description = "Path to SSH public key for cluster authentication"
}

variable "dns_service_ip" {
  type        = string
  description = "IP address within Kubernetes service CIDR for DNS service"
  default     = "10.0.0.10"
}

variable "service_cidr" {
  type        = string
  description = "CIDR range for Kubernetes service IPs"
  default     = "10.0.0.0/16"
}

variable "aks_zones" {
  type        = list(string)
  description = "Availability zones for AKS agent nodes"
  default     = ["1"]
}

variable "kubeconfig_path" {
  type        = string
  description = "Path where the generated kubeconfig is saved and read"
  default     = ""
}

variable "install_cert_manager" {
  type        = bool
  description = "Install cert-manager Helm release on AKS"
  default     = true
}

variable "install_istio" {
  type        = bool
  description = "Install Istio service mesh Helm releases on AKS"
  default     = true
}

variable "install_gateway_api" {
  type        = bool
  description = "Install Kubernetes Gateway API CRDs on AKS from the upstream release manifest"
  default     = true
}

variable "gateway_api_channel" {
  type        = string
  description = "Gateway API release channel to install: standard or experimental"
  default     = "standard"

  validation {
    condition     = contains(["standard", "experimental"], var.gateway_api_channel)
    error_message = "gateway_api_channel must be either \"standard\" or \"experimental\"."
  }
}

variable "gateway_api_version" {
  type        = string
  description = "Gateway API release version tag, for example v1.4.0"
  default     = "v1.4.0"
}

variable "create_pv" {
  type        = bool
  description = "Create static CSI PersistentVolume and storage secret"
  default     = true
}

variable "pv_storage_account_key" {
  type        = string
  description = "Access key for the PV storage account"
  default     = ""
  sensitive   = true
}

variable "pv_share_name" {
  type        = string
  description = "Share name for the PV"
  default     = "nfs-fileshare"
}

variable "pv_name" {
  type        = string
  description = "Name of the PersistentVolume"
  default     = "pv-nfs"
}

variable "pv_storage_class" {
  type        = string
  description = "Name of the StorageClass for the PV"
  default     = "azurefile-nfs"
}

variable "pv_capacity" {
  type        = string
  description = "Storage capacity allocated to the PV"
  default     = "100Gi"
}

variable "pv_namespace" {
  type        = string
  description = "Namespace where storage secret is created"
  default     = "default"
}
