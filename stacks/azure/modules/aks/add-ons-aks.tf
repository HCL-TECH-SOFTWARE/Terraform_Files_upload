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
# AKS Add-ons: cert-manager,gateway api crd, Istio, Storage Class, Secrets, and PersistentVolume
# ==============================================================================

# --- cert-manager Add-on (Native Helm Release) ---
resource "kubernetes_namespace_v1" "cert_manager" {
  count = var.install_cert_manager ? 1 : 0
  metadata {
    name = "cert-manager"
  }

  depends_on = [azurerm_kubernetes_cluster.aks, local_file.kubeconfig]
}

resource "helm_release" "cert_manager" {
  count            = var.install_cert_manager ? 1 : 0
  name             = "cert-manager"
  repository       = "https://charts.jetstack.io"
  chart            = "cert-manager"
  version          = "v1.12.2"
  namespace        = kubernetes_namespace_v1.cert_manager[0].metadata[0].name
  create_namespace = false

  values = [
    yamlencode({
      installCRDs = true
    })
  ]

  depends_on = [kubernetes_namespace_v1.cert_manager, local_file.kubeconfig]
}

# --- Kubernetes Gateway API CRDs ---
# Installed from official GitHub release manifests:
# https://github.com/kubernetes-sigs/gateway-api/releases/download/<version>/standard-install.yaml
resource "null_resource" "gateway_api_crds" {
  count = var.install_gateway_api ? 1 : 0

  triggers = {
    cluster_id = try(azurerm_kubernetes_cluster.aks[0].id, "")
    version    = var.gateway_api_version
    channel    = var.gateway_api_channel
  }

  provisioner "local-exec" {
    command = "kubectl apply --kubeconfig=\"${local.kubeconfig_file}\" -f https://github.com/kubernetes-sigs/gateway-api/releases/download/${var.gateway_api_version}/${var.gateway_api_channel == "experimental" ? "experimental-install.yaml" : "standard-install.yaml"}"
  }

  depends_on = [azurerm_kubernetes_cluster.aks, local_file.kubeconfig]
}

# --- Istio Add-on (Native Helm Releases) ---
resource "kubernetes_namespace_v1" "istio_system" {
  count = var.install_istio ? 1 : 0
  metadata {
    name = "istio-system"
  }

  depends_on = [azurerm_kubernetes_cluster.aks, local_file.kubeconfig, null_resource.gateway_api_crds]
}

resource "helm_release" "istio_base" {
  count      = var.install_istio ? 1 : 0
  name       = "istio-base"
  repository = "https://istio-release.storage.googleapis.com/charts"
  chart      = "base"
  namespace  = kubernetes_namespace_v1.istio_system[0].metadata[0].name

  depends_on = [kubernetes_namespace_v1.istio_system, local_file.kubeconfig]
}

resource "helm_release" "istiod" {
  count      = var.install_istio ? 1 : 0
  name       = "istiod"
  repository = "https://istio-release.storage.googleapis.com/charts"
  chart      = "istiod"
  namespace  = kubernetes_namespace_v1.istio_system[0].metadata[0].name

  depends_on = [helm_release.istio_base]
}

resource "helm_release" "istio_ingress" {
  count      = var.install_istio ? 1 : 0
  name       = "istio-ingress"
  repository = "https://istio-release.storage.googleapis.com/charts"
  chart      = "gateway"
  namespace  = kubernetes_namespace_v1.istio_system[0].metadata[0].name

  depends_on = [helm_release.istiod]
}

# --- Azure File CSI StorageClass, Secret, and PV ---
locals {
  create_pv = var.create_pv && var.pv_storage_account != null && var.pv_storage_account != ""
}

data "azurerm_storage_account" "pv_storage" {
  count               = local.create_pv ? 1 : 0
  name                = var.pv_storage_account
  resource_group_name = var.pv_resource_group
}

data "azurerm_subscription" "current" {}

resource "kubernetes_secret_v1" "azure_storage_secret" {
  count = local.create_pv ? 1 : 0
  metadata {
    name      = "azure-storage-secret-${var.pv_storage_account}"
    namespace = var.pv_namespace
  }

  data = {
    azurestorageaccountname = var.pv_storage_account
    azurestorageaccountkey  = var.pv_storage_account_key != "" ? var.pv_storage_account_key : (length(data.azurerm_storage_account.pv_storage) > 0 ? data.azurerm_storage_account.pv_storage[0].primary_access_key : "")
  }

  depends_on = [azurerm_kubernetes_cluster.aks, local_file.kubeconfig]
}

resource "kubernetes_storage_class_v1" "nfs_premium" {
  count = local.create_pv ? 1 : 0
  metadata {
    name = var.pv_storage_class
  }

  storage_provisioner    = "file.csi.azure.com"
  reclaim_policy         = "Retain"
  allow_volume_expansion = true
  volume_binding_mode    = "Immediate"

  parameters = {
    skuName  = "Premium_LRS"
    protocol = "nfs"
  }

  mount_options = [
    "nconnect=4",
    "noresvport",
    "actimeo=30"
  ]

  depends_on = [azurerm_kubernetes_cluster.aks, local_file.kubeconfig]
}

resource "kubernetes_persistent_volume_v1" "azurefile_pv" {
  count = local.create_pv ? 1 : 0
  metadata {
    name = var.pv_name
  }

  spec {
    capacity = {
      storage = var.pv_capacity
    }
    access_modes                     = ["ReadWriteMany"]
    persistent_volume_reclaim_policy = "Retain"
    storage_class_name               = length(kubernetes_storage_class_v1.nfs_premium) > 0 ? kubernetes_storage_class_v1.nfs_premium[0].metadata[0].name : var.pv_storage_class

    persistent_volume_source {
      csi {
        driver        = "file.csi.azure.com"
        volume_handle = "/subscriptions/${data.azurerm_subscription.current.subscription_id}/resourceGroups/${var.pv_resource_group}/providers/Microsoft.Storage/storageAccounts/${var.pv_storage_account}/fileServices/default/shares/${var.pv_share_name}"

        volume_attributes = {
          shareName      = var.pv_share_name
          protocol       = "nfs"
          resourceGroup  = var.pv_resource_group
          storageAccount = var.pv_storage_account
        }

        node_stage_secret_ref {
          name      = length(kubernetes_secret_v1.azure_storage_secret) > 0 ? kubernetes_secret_v1.azure_storage_secret[0].metadata[0].name : ""
          namespace = length(kubernetes_secret_v1.azure_storage_secret) > 0 ? kubernetes_secret_v1.azure_storage_secret[0].metadata[0].namespace : ""
        }
      }
    }
  }

  depends_on = [
    kubernetes_storage_class_v1.nfs_premium,
    kubernetes_secret_v1.azure_storage_secret
  ]
}
