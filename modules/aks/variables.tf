variable "name_suffix" {
  description = "Suffix shared by every resource name, e.g. aks-platform-dev."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group the cluster is created in."
  type        = string
}

variable "location" {
  description = "Azure region for the cluster."
  type        = string
}

variable "subnet_id" {
  description = "ID of the subnet the cluster nodes join."
  type        = string
}

variable "node_vm_size" {
  description = "VM size of the system node pool, e.g. Standard_D2pls_v6."
  type        = string
}

variable "node_count" {
  description = "Number of nodes in the system node pool."
  type        = number
}

variable "user_node_pools" {
  description = "Extra user node pools keyed by pool name; an empty map creates none."
  type = map(object({
    vm_size    = string
    node_count = number
  }))
}

variable "tags" {
  description = "Tags applied to the cluster."
  type        = map(string)
  default     = {}
}
