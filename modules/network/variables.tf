variable "name_suffix" {
  description = "Suffix shared by every resource name, e.g. aks-platform-dev."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group the network resources are created in."
  type        = string
}

variable "location" {
  description = "Azure region for the network resources."
  type        = string
}

variable "address_space" {
  description = "Address range of the virtual network in CIDR notation."
  type        = string
}

variable "aks_subnet_prefix" {
  description = "Address range of the subnet that hosts the AKS nodes."
  type        = string
}

variable "db_subnet_prefix" {
  description = "Address range of the subnet reserved for PostgreSQL Flexible Server."
  type        = string
}

variable "tags" {
  description = "Tags applied to every network resource that supports them."
  type        = map(string)
  default     = {}
}
