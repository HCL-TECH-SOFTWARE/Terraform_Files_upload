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
  #is_mssql    = lower(var.db_type) == "mssql" || lower(var.db_type) == "sql"
  max_size_gb = ceil(var.storage_mb / 1024) > 0 ? ceil(var.storage_mb / 1024) : 32
}

# 1. MSSQL Logical Server
resource "azurerm_mssql_server" "mssql_server" {
  count                        = lower(var.db_type) == "mssql" ? 1 : 0
  name                         = var.database_server_name
  resource_group_name          = var.resource_group_name
  location                     = var.location
  version                      = var.mssql_version
  administrator_login          = var.database_admin_username
  administrator_login_password = var.database_admin_password
  minimum_tls_version          = var.min_tls_version

  public_network_access_enabled = var.public_network_access_enabled

  tags = var.tags
}

# 2. MSSQL Database
resource "azurerm_mssql_database" "mssql_db" {
  count                       = lower(var.db_type) == "mssql" ? 1 : 0
  name                        = var.database_name
  server_id                   = azurerm_mssql_server.mssql_server[0].id
  collation                   = var.collation
  sku_name                    = var.sku_name
  min_capacity                = 0.5
  auto_pause_delay_in_minutes = 60
  max_size_gb                 = local.max_size_gb
  zone_redundant              = var.zone_redundant

  tags = var.tags

  depends_on = [azurerm_mssql_server.mssql_server]
}

# 3. Private DNS Zone for MSSQL (Azure Private Link for SQL)
resource "azurerm_private_dns_zone" "mssql_dns_zone" {
  count               = lower(var.db_type) == "mssql" && var.enable_private_endpoint ? 1 : 0
  name                = "privatelink.database.windows.net"
  resource_group_name = var.resource_group_name

  tags = var.tags
}

# 4. Link Private DNS Zone to the Virtual Network
resource "azurerm_private_dns_zone_virtual_network_link" "mssql_dns_link" {
  count = lower(var.db_type) == "mssql" && var.enable_private_endpoint ? 1 : 0 #local.is_mssql && var.enable_private_endpoint ? 1 : 0
  name  = "${var.database_server_name}-mssql-vnet-link"
  #   resource_group_name   = var.resource_group_name
  #   private_dns_zone_name = azurerm_private_dns_zone.mssql_dns_zone[0].name
  virtual_network_id   = var.vnet_id
  private_dns_zone_id  = azurerm_private_dns_zone.mssql_dns_zone[0].id
  registration_enabled = false

  depends_on = [azurerm_private_dns_zone.mssql_dns_zone]
}

# 5. Private Endpoint linking Subnet to MSSQL Server
resource "azurerm_private_endpoint" "mssql_private_endpoint" {
  count               = lower(var.db_type) == "mssql" && var.enable_private_endpoint ? 1 : 0 #local.is_mssql && var.enable_private_endpoint ? 1 : 0
  name                = "${var.database_server_name}-mssql-privateendpoint"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.database_subnet_id

  private_service_connection {
    name                           = "${var.database_server_name}-psc"
    private_connection_resource_id = azurerm_mssql_server.mssql_server[0].id
    subresource_names              = ["sqlServer"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name = "mssql-dns-zone-group"
    private_dns_zone_ids = [
      azurerm_private_dns_zone.mssql_dns_zone[0].id
    ]
  }

  depends_on = [
    azurerm_mssql_server.mssql_server,
    azurerm_private_dns_zone_virtual_network_link.mssql_dns_link
  ]
}

# Optional Firewall Rule to allow Azure Services if public access is enabled without private endpoint
resource "azurerm_mssql_firewall_rule" "allow_azure_services" {
  count            = lower(var.db_type) == "mssql" && var.public_network_access_enabled && !var.enable_private_endpoint ? 1 : 0 #local.is_mssql && var.public_network_access_enabled && !var.enable_private_endpoint ? 1 : 0
  name             = "AllowAzureServices"
  server_id        = azurerm_mssql_server.mssql_server[0].id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"

  depends_on = [azurerm_mssql_server.mssql_server]
}


# output
output "server_id" {
  description = "The ID of the MSSQL Server"
  value       = try(azurerm_mssql_server.mssql_server[0].id, "")
}

output "server_name" {
  description = "The name of the MSSQL Server"
  value       = try(azurerm_mssql_server.mssql_server[0].name, "")
}

output "server_fqdn" {
  description = "The fully qualified domain name (FQDN) of the MSSQL Server"
  value       = try(azurerm_mssql_server.mssql_server[0].fully_qualified_domain_name, "")
}

output "database_id" {
  description = "The ID of the MSSQL Database"
  value       = try(azurerm_mssql_database.mssql_db[0].id, "")
}

output "database_name" {
  description = "The name of the MSSQL Database"
  value       = try(azurerm_mssql_database.mssql_db[0].name, "")
}
