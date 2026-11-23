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

locals {
  create_storage = var.create_storage_account && var.storage_account_name != null && var.storage_account_name != ""
}

# storage account resource
resource "azurerm_storage_account" "storage_acc" {
  count                    = local.create_storage ? 1 : 0
  name                     = var.storage_account_name
  resource_group_name      = var.resource_group_name
  location                 = var.storage_account_location
  account_kind             = var.storage_account_kind
  account_tier             = var.storage_account_tier
  account_replication_type = var.storage_account_replication_type

  min_tls_version          = "TLS1_2"
  large_file_share_enabled = true
  # public_network_access_enabled = true
  https_traffic_only_enabled = false

  network_rules {
    bypass                     = ["None"]
    default_action             = "Deny"
    ip_rules                   = []
    virtual_network_subnet_ids = var.virtual_network_subnet_ids
  }

  tags = var.tags
}

# NFS File Share resource
resource "azurerm_storage_share" "nfs_share" {
  count              = local.create_storage ? 1 : 0
  name               = var.file_share_name
  storage_account_id = azurerm_storage_account.storage_acc[0].id
  quota              = 100

  enabled_protocol = "NFS"
  access_tier      = "Premium"

  depends_on = [azurerm_storage_account.storage_acc]
}

# output 
output "storage_account_name" {
  description = "The name of the storage account"
  value       = [for sa in azurerm_storage_account.storage_acc : sa.name]
}

output "storage_account_id" {
  description = "The ID of the storage account"
  value       = [for sa in azurerm_storage_account.storage_acc : sa.id]
}
# # output the storage account values
output "primary_access_key" { value = [for sa in azurerm_storage_account.storage_acc : sa.primary_access_key] } #azurerm_storage_account.storage_acc[*].primary_access_key }
