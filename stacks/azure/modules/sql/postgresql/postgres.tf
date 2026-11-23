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

resource "azurerm_postgresql_flexible_server" "pg_server" {
  count                  = lower(var.db_type) == "postgresql" ? 1 : 0
  name                   = var.database_server_name
  resource_group_name    = var.resource_group_name
  location               = var.location
  administrator_login    = var.database_admin_username
  administrator_password = var.database_admin_password
  version                = var.pg_version
  sku_name               = var.sku_name
  storage_mb             = var.storage_mb

  zone = var.availability_zone != "" ? var.availability_zone : null

  backup_retention_days         = try(var.database_backup_retention_days, 7)
  public_network_access_enabled = var.public_network_access_enabled
  # private_dns_zone_id           =  azurerm_private_dns_zone.pg_dns_zone[count.index].id 

  depends_on = [azurerm_private_dns_zone_virtual_network_link.pg_dns_link]

  lifecycle {
    create_before_destroy = false
  }

  tags = var.tags
}

resource "azurerm_postgresql_flexible_server_database" "pg_app_db" {
  count     = lower(var.db_type) == "postgresql" ? 1 : 0
  name      = var.database_name
  server_id = azurerm_postgresql_flexible_server.pg_server[count.index].id
  collation = "en_US.utf8"
  charset   = "utf8"

  depends_on = [
    azurerm_postgresql_flexible_server.pg_server,
    azurerm_private_endpoint.private_endpoint
  ]
}

resource "azurerm_postgresql_flexible_server_configuration" "azure_extensions" {
  count     = lower(var.db_type) == "postgresql" ? 1 : 0
  name      = "azure.extensions"
  server_id = azurerm_postgresql_flexible_server.pg_server[count.index].id
  value     = "CITEXT,UUID-OSSP"

  depends_on = [
    azurerm_postgresql_flexible_server_database.pg_app_db,
    azurerm_private_endpoint.private_endpoint
  ]

  timeouts {
    create = "15m"
    update = "15m"
    delete = "15m"
  }
}

resource "azurerm_private_dns_zone" "pg_dns_zone" {
  count               = lower(var.db_type) == "postgresql" ? 1 : 0
  name                = "privatelink.postgres.database.azure.com"
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "pg_dns_link" {
  count                = lower(var.db_type) == "postgresql" ? 1 : 0
  name                 = "${var.database_server_name}-postgres-vnet-link"
  private_dns_zone_id  = azurerm_private_dns_zone.pg_dns_zone[0].id
  virtual_network_id   = var.vnet_id
  registration_enabled = false
  tags                 = var.tags

  depends_on = [azurerm_private_dns_zone.pg_dns_zone]
}

resource "azurerm_private_endpoint" "private_endpoint" {
  count               = lower(var.db_type) == "postgresql" ? 1 : 0
  name                = "${var.database_server_name}-pg-privateendpoint"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.database_subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "${var.database_server_name}-psc"
    private_connection_resource_id = azurerm_postgresql_flexible_server.pg_server[0].id
    subresource_names              = ["postgresqlServer"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name = "postgres-dns-zone-group"
    private_dns_zone_ids = [
      azurerm_private_dns_zone.pg_dns_zone[count.index].id
    ]
  }

  depends_on = [azurerm_postgresql_flexible_server.pg_server]
}

# Output 
output "postgres_server_id" {
  description = "The ID of the PostgreSQL Flexible Server"
  value       = try(azurerm_postgresql_flexible_server.pg_server[0].id, "")
}

output "postgres_server_name" {
  description = "The name of the PostgreSQL Flexible Server"
  value       = try(azurerm_postgresql_flexible_server.pg_server[0].name, "")
}

output "postgres_server_fqdn" {
  description = "The FQDN of the PostgreSQL Flexible Server"
  value       = try(azurerm_postgresql_flexible_server.pg_server[0].fqdn, "")
}

output "postgres_database_name" {
  description = "The name of the PostgreSQL database"
  value       = try(azurerm_postgresql_flexible_server_database.pg_app_db[0].name, "")
}

output "private_endpoint_id" {
  description = "The ID of the PostgreSQL Private Endpoint"
  value       = try(azurerm_private_endpoint.private_endpoint[0].id, "")
}
