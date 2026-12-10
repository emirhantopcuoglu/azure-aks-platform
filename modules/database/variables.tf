variable "name_suffix" {
  description = "Suffix shared by every resource name, e.g. aks-platform-dev."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group the database resources are created in."
  type        = string
}

variable "location" {
  description = "Azure region for the database server."
  type        = string
}

variable "vnet_id" {
  description = "ID of the VNet linked to the private DNS zone."
  type        = string
}

variable "subnet_id" {
  description = "ID of the subnet delegated to PostgreSQL Flexible Server."
  type        = string
}

variable "sku_name" {
  description = "Server SKU, e.g. B_Standard_B1ms."
  type        = string
}

variable "tags" {
  description = "Tags applied to the database resources."
  type        = map(string)
  default     = {}
}
