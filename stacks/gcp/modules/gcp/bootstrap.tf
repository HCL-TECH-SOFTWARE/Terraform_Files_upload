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

# =========================
# Bootstrap Variables
# =========================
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

# =========================
# Infra Wait Gate
# =========================
# Each provisioner is a separate shell invocation — no platform-specific command chaining needed.
resource "null_resource" "wait_for_infra" {
  count = (var.enable_bootstrap || var.enable_filestore) ? 1 : 0

  triggers = {
    cluster_id        = google_container_cluster.gke_cluster.id
    helm_repositories = "jetstack-istio-traefik-v1"
  }

  lifecycle {
    precondition {
      condition     = !var.enable_bootstrap || var.enable_istio != var.enable_traefik
      error_message = "Exactly one of enable_istio or enable_traefik must be true when enable_bootstrap is true."
    }
  }

  provisioner "local-exec" {
    command = "gcloud container clusters get-credentials ${var.cluster_name} --region ${var.gcp_region} --project ${var.gcp_project_id}"
  }
  # Patch kubeconfig to skip TLS verification — GKE's self-signed CA is not in the local OS trust store.
  provisioner "local-exec" {
    command = "kubectl config set-cluster gke_${var.gcp_project_id}_${var.gcp_region}_${var.cluster_name} --insecure-skip-tls-verify=true"
  }
  provisioner "local-exec" {
    command = "helm repo add jetstack https://charts.jetstack.io"
  }
  provisioner "local-exec" {
    command = "helm repo add istio https://istio-release.storage.googleapis.com/charts"
  }
  provisioner "local-exec" {
    command = "helm repo add traefik https://traefik.github.io/charts"
  }
  provisioner "local-exec" {
    command = "helm repo update"
  }

  depends_on = [
    google_container_cluster.gke_cluster,
    google_container_node_pool.standard_node_pool,
    google_filestore_instance.filestore,
    google_sql_database_instance.cloud_sql,
  ]
}

# =========================
# 30-Second Settle Wait
# =========================
resource "time_sleep" "wait_30s" {
  count           = (var.enable_bootstrap || var.enable_filestore) ? 1 : 0
  depends_on      = [null_resource.wait_for_infra]
  create_duration = "30s"
}

# =========================
# Cert-Manager
# =========================
resource "null_resource" "install_cert_manager" {
  count = var.enable_bootstrap ? 1 : 0

  triggers = {
    version    = var.cert_manager_version
    cluster_id = google_container_cluster.gke_cluster.id
  }

  provisioner "local-exec" {
    command = "helm upgrade --install cert-manager jetstack/cert-manager --namespace cert-manager --create-namespace --set installCRDs=true --set startupapicheck.enabled=false --version ${var.cert_manager_version} --timeout 2m"
  }

  depends_on = [time_sleep.wait_30s]
}

resource "time_sleep" "wait_for_cert_manager" {
  count = var.enable_bootstrap ? 1 : 0

  depends_on = [
    null_resource.install_cert_manager
  ]

  create_duration = "40s"
}

# =========================
# Istio Base (CRDs + cluster-scoped resources)
# =========================
resource "null_resource" "install_istio_base" {
  count = var.enable_bootstrap && var.enable_istio ? 1 : 0

  triggers = {
    release    = "istio-base"
    namespace  = "istio-system"
    version    = var.istio_version
    cluster_id = google_container_cluster.gke_cluster.id
  }

  provisioner "local-exec" {
    command = "helm upgrade --install istio-base istio/base --namespace istio-system --create-namespace --version ${var.istio_version}"
  }

  provisioner "local-exec" {
    when       = destroy
    command    = "helm uninstall istio-base --namespace istio-system --ignore-not-found"
    on_failure = continue
  }

  depends_on = [time_sleep.wait_for_cert_manager]
}

# =========================
# Istiod values (written as a local file to avoid shell quoting issues)
# =========================
resource "local_file" "istiod_values_yaml" {
  count    = var.enable_bootstrap && var.enable_istio ? 1 : 0
  filename = "${path.module}/.generated/istiod-values.yaml"
  content  = <<-YAML
    global:
      proxy:
        autoInject: disabled
    resources:
      requests:
        cpu: 10m
        memory: 64Mi
      limits:
        cpu: 100m
        memory: 256Mi
    autoscaleEnabled: false
    env:
      PILOT_ENABLE_ALPHA_GATEWAY_API: "true"
    telemetry:
      enabled: false
    YAML
}

# =========================
# Istiod (control plane)
# =========================
resource "null_resource" "install_istiod" {
  count = var.enable_bootstrap && var.enable_istio ? 1 : 0

  triggers = {
    release    = "istiod"
    namespace  = "istio-system"
    version    = var.istio_version
    values     = local_file.istiod_values_yaml[0].content
    cluster_id = google_container_cluster.gke_cluster.id
  }

  provisioner "local-exec" {
    command = "helm upgrade --install istiod istio/istiod --namespace istio-system --version ${var.istio_version} -f \"${path.module}/.generated/istiod-values.yaml\""
  }

  provisioner "local-exec" {
    when       = destroy
    command    = "helm uninstall istiod --namespace istio-system --ignore-not-found"
    on_failure = continue
  }

  depends_on = [null_resource.install_istio_base, local_file.istiod_values_yaml]

}

# =========================
# Traefik ingress controller
# =========================
resource "null_resource" "install_traefik" {
  count = var.enable_bootstrap && var.enable_traefik ? 1 : 0

  triggers = {
    release    = "traefik"
    namespace  = "traefik"
    version    = var.traefik_version
    cluster_id = google_container_cluster.gke_cluster.id
  }

  provisioner "local-exec" {
    command = "helm upgrade --install traefik traefik/traefik --namespace traefik --create-namespace --version ${var.traefik_version} --timeout 5m"
  }

  provisioner "local-exec" {
    when       = destroy
    command    = "helm uninstall traefik --namespace traefik --ignore-not-found"
    on_failure = continue
  }

  depends_on = [time_sleep.wait_for_cert_manager]
}

# =========================
# Filestore StorageClass manifest
# =========================
resource "local_file" "filestore_sc_yaml" {
  count    = var.enable_filestore ? 1 : 0
  filename = "${path.module}/.generated/filestore-sc.yaml"
  content  = <<-YAML
    apiVersion: storage.k8s.io/v1
    kind: StorageClass
    metadata:
      name: filestore-sc
    provisioner: filestore.csi.storage.gke.io
    volumeBindingMode: Immediate
    reclaimPolicy: Retain
    parameters:
      tier: ${lower(var.filestore_tier)}
      network: ${var.network_name}
    YAML
}

resource "null_resource" "apply_filestore_sc" {
  count = var.enable_filestore ? 1 : 0

  triggers = {
    content    = local_file.filestore_sc_yaml[0].content
    cluster_id = google_container_cluster.gke_cluster.id
  }

  provisioner "local-exec" {
    command = "kubectl apply -f \"${path.module}/.generated/filestore-sc.yaml\""
  }

  depends_on = [local_file.filestore_sc_yaml, time_sleep.wait_30s]
}

# =========================
# Filestore PersistentVolume manifest
# =========================
resource "local_file" "filestore_pv_yaml" {
  count    = var.enable_filestore ? 1 : 0
  filename = "${path.module}/.generated/filestore-pv.yaml"
  # volumeHandle pattern: modeInstance/<zone>/<instance>/<share>
  content = <<-YAML
    apiVersion: v1
    kind: PersistentVolume
    metadata:
      name: ${var.filestore_pv_name}
    spec:
      capacity:
        storage: ${var.filestore_pv_capacity}
      accessModes:
        - ReadWriteMany
      persistentVolumeReclaimPolicy: Retain
      storageClassName: filestore-sc
      csi:
        driver: filestore.csi.storage.gke.io
        volumeHandle: "modeInstance/${var.filestore_zone}/${var.filestore_name}/${var.filestore_share_name}"
        volumeAttributes:
          ip: ${google_filestore_instance.filestore[0].networks[0].ip_addresses[0]}
          volume: ${var.filestore_share_name}
    YAML
}

resource "null_resource" "apply_filestore_pv" {
  count = var.enable_filestore ? 1 : 0

  triggers = {
    content    = local_file.filestore_pv_yaml[0].content
    cluster_id = google_container_cluster.gke_cluster.id
  }

  provisioner "local-exec" {
    # PV spec.persistentvolumesource is immutable; delete first if it exists, then apply
    command = "kubectl delete pv ${var.filestore_pv_name} --ignore-not-found && kubectl apply -f \"${path.module}/.generated/filestore-pv.yaml\""
  }

  depends_on = [
    local_file.filestore_pv_yaml,
    null_resource.apply_filestore_sc,
    google_filestore_instance.filestore,
  ]
}

# =========================
# Bootstrap Outputs
# =========================
output "cert_manager_status" {
  value = length(null_resource.install_cert_manager) > 0 ? "installed" : null
}

output "istiod_status" {
  value = length(null_resource.install_istiod) > 0 ? "installed" : null
}

output "traefik_status" {
  value = length(null_resource.install_traefik) > 0 ? "installed" : null
}

output "filestore_storage_class_name" {
  value = var.enable_filestore ? "filestore-sc" : null
}

output "filestore_pv_name_out" {
  value = var.enable_filestore ? var.filestore_pv_name : null
}


