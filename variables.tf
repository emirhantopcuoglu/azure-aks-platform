variable "project_name" {
  description = "Short project name used in every resource name."
  type        = string
  default     = "aks-platform"

  validation {
    condition     = can(regex("^[a-z0-9-]{3,20}$", var.project_name))
    error_message = "project_name must be 3-20 characters: lowercase letters, digits and hyphens."
  }
}

variable "environment" {
  description = "Deployment environment; becomes part of resource names and tags."
  type        = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be \"dev\" or \"prod\"."
  }
}

variable "location" {
  description = "Azure region for all resources."
  type        = string
  default     = "swedencentral"
}

variable "vnet_address_space" {
  description = "Address range of the virtual network in CIDR notation, e.g. 10.10.0.0/16."
  type        = string

  validation {
    condition     = can(cidrhost(var.vnet_address_space, 0))
    error_message = "vnet_address_space must be a valid CIDR block, e.g. 10.10.0.0/16."
  }
}

variable "aks_subnet_prefix" {
  description = "Address range of the AKS subnet; must sit inside vnet_address_space."
  type        = string

  validation {
    condition     = can(cidrhost(var.aks_subnet_prefix, 0))
    error_message = "aks_subnet_prefix must be a valid CIDR block, e.g. 10.10.1.0/24."
  }
}

variable "db_subnet_prefix" {
  description = "Address range of the database subnet; must sit inside vnet_address_space."
  type        = string

  validation {
    condition     = can(cidrhost(var.db_subnet_prefix, 0))
    error_message = "db_subnet_prefix must be a valid CIDR block, e.g. 10.10.2.0/24."
  }
}

variable "aks_node_vm_size" {
  description = "VM size of the AKS system node pool; needs at least 2 vCPUs and 4 GB memory."
  type        = string
}

variable "aks_node_count" {
  description = "Number of nodes in the AKS system node pool."
  type        = number

  validation {
    condition     = var.aks_node_count >= 1
    error_message = "aks_node_count must be at least 1: the system node pool cannot be empty."
  }
}

variable "aks_user_node_pools" {
  description = "Extra AKS user node pools keyed by pool name; an empty map means only the system pool exists."
  type = map(object({
    vm_size    = string
    node_count = number
  }))

  # Azure rejects an invalid pool name only at apply time, after the cluster already exists
  validation {
    condition     = alltrue([for name in keys(var.aks_user_node_pools) : can(regex("^[a-z][a-z0-9]{0,11}$", name))])
    error_message = "Each aks_user_node_pools key must be 1-12 characters: a lowercase letter, then lowercase letters or digits."
  }

  validation {
    condition     = alltrue([for pool in values(var.aks_user_node_pools) : pool.node_count >= 0])
    error_message = "node_count of every aks_user_node_pools entry must be 0 or more."
  }
}

variable "enable_database" {
  description = "Create the PostgreSQL server and its private DNS zone; the database subnet exists either way."
  type        = bool
}

variable "db_sku_name" {
  description = "PostgreSQL Flexible Server SKU: tier prefix (B, GP, MO) plus VM size, e.g. B_Standard_B1ms."
  type        = string

  validation {
    condition     = can(regex("^(B|GP|MO)_Standard_", var.db_sku_name))
    error_message = "db_sku_name must start with B_Standard_, GP_Standard_ or MO_Standard_."
  }
}

variable "extra_tags" {
  description = "Additional tags merged into the common tags."
  type        = map(string)
  default     = {}
}
