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

variable "resource_group_name" {
  type        = string
  description = "Resource Group Name"
  default     = ""
}

variable "location" {
  type        = string
  description = "Azure location"
  default     = "eastus2"
}

variable "cluster_name" {
  type        = string
  description = "AKS Cluster name"
  default     = "pscan-cluster"
}


variable "dns_prefix" {
  type        = string
  description = "DNS prefix for the cluster"
  default     = "aks"
}

variable "kubernetes_version" {
  type        = string
  description = "Kubernetes Version"
  default     = "1.35"
}

variable "sku_tier" {
  type        = string
  description = "SKU tier (Free, Standard, Premium)"
  default     = "Free"
}

variable "node_count" {
  type        = number
  description = "Default node pool count"
  default     = 2
}

variable "vm_size" {
  type = string
}

variable "os_disk_size_gb" {
  type        = number
  description = "OS disk size in GB"
  default     = 128
}

# variable "max_pods" {
#   type        = number
#   description = "Maximum pods per node"
#   default     = 40
# }

variable "vnet_subnet_id" {
  type        = string
  description = "Subnet ID for agent pool nodes"
  default     = ""
}

variable "admin_username" {
  type        = string
  description = "Linux admin username"
  default     = "azureuser"
}

variable "ssh_public_key_path" {
  type        = string
  description = "Path to the SSH public key for Linux profile"
}

variable "dns_service_ip" {
  type        = string
  description = "DNS service IP"
}

variable "service_cidr" {
  type        = string
  description = "Service CIDR"
  default     = "10.0.0.0/16"
}

variable "tags" {
  type        = map(string)
  description = "Resource tags"
  default     = {}
}

variable "create_aks_cluster" {
  type        = bool
  description = "Whether to create the AKS cluster"
  default     = true
}

variable "node_min_count" {
  type        = number
  description = "Minimum node count for the default node pool"
  default     = 1
}

variable "node_max_count" {
  type        = number
  description = "Maximum node count for the default node pool"
  default     = 4
}
variable "aks_zones" {
  type        = list(string)
  description = "Availability zones for the AKS cluster"
  default     = ["1", "2", "3"]
}

variable "pod_cidr" {
  type        = string
  description = "Pod CIDR for the AKS cluster"
  default     = "10.244.0.0/16"
}

variable "install_cert_manager" {
  type        = bool
  description = "Whether to install cert-manager in the AKS cluster"
  default     = true
}

variable "kubeconfig_path" {
  type        = string
  description = "Path where the kubeconfig file should be written and referenced. Defaults to 'kubeconfig' in the current working directory from where terraform is run."
  default     = ""
}

variable "install_istio" {
  type        = bool
  description = "Whether to install Istio in the AKS cluster"
  default     = true
}

variable "install_gateway_api" {
  type        = bool
  description = "Whether to install Kubernetes Gateway API CRDs"
  default     = true
}

variable "gateway_api_version" {
  type        = string
  description = "Version of the Kubernetes Gateway API release from https://github.com/kubernetes-sigs/gateway-api/releases/download/"
  default     = "v1.4.0"
}

variable "gateway_api_channel" {
  type        = string
  description = "Gateway API CRD channel: 'standard' or 'experimental'"
  default     = "standard"
}

variable "create_pv" {
  type        = bool
  description = "Whether to create a static Azure File CSI PersistentVolume"
  default     = true
}

variable "pv_resource_group" {
  type        = string
  description = "Resource group of the existing storage account for the PV"
  default     = ""
}

variable "pv_storage_account" {
  type        = string
  description = "Name of the existing storage account for the PV"
  default     = ""
}

variable "pv_share_name" {
  type        = string
  description = "Name of the Azure File share for the PV"
  default     = "nfs-fileshare"
}

variable "pv_name" {
  type        = string
  description = "Name of the PersistentVolume"
  default     = "pv-nfs"
}

variable "pv_storage_class" {
  type        = string
  description = "Storage class for the PersistentVolume"
  default     = "azurefile-nfs"
}

variable "pv_capacity" {
  type        = string
  description = "Capacity of the PersistentVolume"
  default     = "100Gi"
}

variable "pv_namespace" {
  type        = string
  description = "Namespace where the PersistentVolume will be created"
  default     = "default"
}

variable "pv_storage_account_key" {
  type        = string
  description = "Access key for the storage account (optional; retrieved via data source if empty)"
  default     = ""
  sensitive   = true
}
