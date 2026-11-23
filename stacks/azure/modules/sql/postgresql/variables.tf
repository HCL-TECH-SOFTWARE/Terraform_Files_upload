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

variable "pg_version" {
  type = string
}

variable "availability_zone" {
  type        = string
  description = "Optional availability zone for PostgreSQL Flexible Server ('1', '2', '3')"
  default     = "1"
}

variable "database_backup_retention_days" {
  type        = number
  description = "The backup retention period for the database in days"
  default     = 7
}


variable "resource_group_name" {
  type        = string
  description = "The name of the resource group in which to create the MSSQL Server"
}

variable "location" {
  type        = string
  description = "The Azure region where the MSSQL Server should be created"
}

variable "database_server_name" {
  type        = string
  description = "The name of the MSSQL Logical Server"
}

variable "database_admin_username" {
  type        = string
  description = "Administrator login name for the MSSQL Server"
}

variable "database_admin_password" {
  type        = string
  description = "Administrator login password for the MSSQL Server"
  sensitive   = true
}

variable "database_name" {
  type        = string
  description = "The name of the MSSQL database to create"
}

variable "sku_name" {
  type        = string
  description = "The SKU/pricing tier for the database (e.g. S0, GP_Gen5_2, Basic)"
  default     = "S0"
}

variable "storage_mb" {
  type        = number
  description = "The storage size for the database in MB"
  default     = 32768
}

variable "database_subnet_id" {
  type        = string
  description = "Subnet ID where the Private Endpoint will be created"
  default     = ""
}

variable "vnet_id" {
  type        = string
  description = "Virtual Network ID to link the Private DNS Zone"
  default     = ""
}

variable "db_type" {
  type        = string
  description = "Database type selector ('mssql' or 'sql')"
  default     = ""
}

variable "enable_private_endpoint" {
  type        = bool
  description = "When true, create Private Endpoint and Private DNS resources for MSSQL Server"
  default     = true
}

variable "public_network_access_enabled" {
  type        = bool
  description = "Whether public network access is enabled for the MSSQL Server"
  default     = true
}

variable "mssql_version" {
  type        = string
  description = "The version of the MSSQL Server"
  default     = "12.0"
}

variable "min_tls_version" {
  type        = string
  description = "The minimum TLS version supported by the server"
  default     = "1.2"
}

variable "collation" {
  type        = string
  description = "The collation setting for the database"
  default     = "SQL_Latin1_General_CP1_CI_AS"
}

variable "zone_redundant" {
  type        = bool
  description = "Whether the database is zone redundant"
  default     = false
}

variable "tags" {
  type        = map(string)
  description = "A mapping of tags to assign to the resources"
  default     = {}
}
