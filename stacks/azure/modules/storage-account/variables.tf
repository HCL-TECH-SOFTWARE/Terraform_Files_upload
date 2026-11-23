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

variable "storage_account_name" {
  description = "The name of the storage account."
  type        = string
  default     = ""
}

variable "resource_group_name" {
  description = "Resource group name where storage account resides"
  type        = string
}

variable "storage_account_tier" {
  description = "Tier for storage account (Standard or Premium)"
  type        = string
  default     = "Premium"
}

variable "storage_account_location" {
  description = "The location of the storage account."
  type        = string
}

variable "storage_account_replication_type" {
  description = "The replication type of the storage account (LRS, GRS)."
  type        = string
  default     = "LRS"
}

variable "file_share_name" {
  description = "The name of the NFS file share."
  type        = string
}

variable "storage_account_kind" {
  description = "The kind of the storage account (FileStorage, StorageV2)."
  type        = string
  default     = "FileStorage"
}

variable "virtual_network_subnet_ids" {
  description = "A list of virtual network subnet IDs allowed to access the storage account."
  type        = list(string)
  default     = []
}

variable "create_storage_account" {
  description = "Flag to indicate whether to create the storage account."
  type        = bool
  default     = true
}

variable "tags" {
  description = "A map of tags to assign to the storage account."
  type        = map(string)
  default     = {}
}
