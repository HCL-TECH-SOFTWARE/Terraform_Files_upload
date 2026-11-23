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

resource "azurerm_kubernetes_cluster" "aks" {
  count               = var.create_aks_cluster ? 1 : 0
  name                = var.cluster_name
  location            = var.location
  resource_group_name = var.resource_group_name
  dns_prefix          = var.dns_prefix
  kubernetes_version  = var.kubernetes_version
  sku_tier            = var.sku_tier

  node_provisioning_profile {
    mode = "Manual"
  }


  default_node_pool {
    name                 = "agentpool"
    node_count           = var.node_count
    vm_size              = var.vm_size
    min_count            = var.node_min_count
    max_count            = var.node_max_count
    auto_scaling_enabled = true
    vnet_subnet_id       = var.vnet_subnet_id
    os_disk_size_gb      = var.os_disk_size_gb
    os_disk_type         = "Managed"
    os_sku               = "Ubuntu"
    zones                = var.aks_zones
    # max_pods             = var.max_pods
    type = "VirtualMachineScaleSets"
    # enable_auto_scaling   = false
    # enable_node_public_ip = false
    # kubelet_disk_type = "OS"
  }

  identity {
    type = "SystemAssigned"
  }

  linux_profile {
    admin_username = var.admin_username

    ssh_key {
      key_data = file(var.ssh_public_key_path)
    }
  }

  network_profile {
    # network_plugin_mode = "overlay" #overlay
    # pod_cidr          = var.pod_cidr
    network_plugin    = "azure"
    network_policy    = "azure"
    dns_service_ip    = var.dns_service_ip
    service_cidr      = var.service_cidr
    load_balancer_sku = "standard"
    outbound_type     = "loadBalancer"
    ip_versions = [
      "IPv4"
    ]
  }

  oidc_issuer_enabled               = true
  role_based_access_control_enabled = true

  storage_profile {
    disk_driver_enabled         = true
    file_driver_enabled         = true
    snapshot_controller_enabled = true
  }

  workload_autoscaler_profile {
    keda_enabled                    = true
    vertical_pod_autoscaler_enabled = false
  }

  # # -------------------------------------------------------
  # # Automatic upgrade
  # # -------------------------------------------------------

  #  automatic_upgrade_channel = "stable"
  #  node_os_upgrade_channel = "NodeImage"

  # # -------------------------------------------------------
  # # Maintenance
  # # -------------------------------------------------------

  # maintenance_window_auto_upgrade {
  #   frequency = "Weekly"
  #   interval = 1
  #   duration = 4
  #   day_of_week = "Sunday"
  #   start_time = "01:00"
  #   utc_offset = "+00:00"
  # }

  tags = var.tags
}

locals {
  kubeconfig_file = var.kubeconfig_path != "" ? var.kubeconfig_path : "${path.cwd}/kubeconfig"
}

data "azurerm_kubernetes_cluster" "test_cluster" {
  count               = var.create_aks_cluster ? 1 : 0
  name                = azurerm_kubernetes_cluster.aks[0].name
  resource_group_name = var.resource_group_name

  depends_on = [azurerm_kubernetes_cluster.aks]
}

resource "local_file" "kubeconfig" {
  count    = var.create_aks_cluster ? 1 : 0
  content  = try(data.azurerm_kubernetes_cluster.test_cluster[0].kube_config_raw, azurerm_kubernetes_cluster.aks[0].kube_config_raw)
  filename = local.kubeconfig_file

  depends_on = [azurerm_kubernetes_cluster.aks, data.azurerm_kubernetes_cluster.test_cluster]
}

output "cluster_id" {
  description = "The ID of the AKS cluster"
  value       = try(azurerm_kubernetes_cluster.aks[0].id, "")
}

output "cluster_name" {
  description = "The name of the AKS cluster"
  value       = try(azurerm_kubernetes_cluster.aks[0].name, "")
}

output "kube_config_raw" {
  description = "Raw Kubernetes config"
  value       = try(azurerm_kubernetes_cluster.aks[0].kube_config_raw, "")
  sensitive   = true
}

output "host" {
  description = "Kubernetes API Server Host"
  value       = try(azurerm_kubernetes_cluster.aks[0].kube_config[0].host, "")
  sensitive   = true
}

output "client_certificate" {
  description = "Base64 encoded client certificate"
  value       = try(azurerm_kubernetes_cluster.aks[0].kube_config[0].client_certificate, "")
  sensitive   = true
}

output "client_key" {
  description = "Base64 encoded client key"
  value       = try(azurerm_kubernetes_cluster.aks[0].kube_config[0].client_key, "")
  sensitive   = true
}

output "cluster_ca_certificate" {
  description = "Base64 encoded cluster CA certificate"
  value       = try(azurerm_kubernetes_cluster.aks[0].kube_config[0].cluster_ca_certificate, "")
  sensitive   = true
}

output "kubeconfig_path" {
  description = "Path to the generated kubeconfig file"
  value       = local.kubeconfig_file
}
