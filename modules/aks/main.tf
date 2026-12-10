locals {
  # 32 GB maps to the smallest managed disk tier (P4); the AKS default of 128 GB costs about 4x more
  os_disk_size_gb = 32

  # With Azure CNI Overlay pod addresses exist only inside the cluster, so this range
  # uses no subnet addresses but must not overlap the VNet
  pod_cidr = "10.244.0.0/16"
}

resource "azurerm_kubernetes_cluster" "main" {
  name                = "aks-${var.name_suffix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  dns_prefix          = var.name_suffix
  sku_tier            = "Free"
  tags                = var.tags

  role_based_access_control_enabled = true

  default_node_pool {
    name            = "system"
    vm_size         = var.node_vm_size
    node_count      = var.node_count
    vnet_subnet_id  = var.subnet_id
    os_disk_type    = "Managed"
    os_disk_size_gb = local.os_disk_size_gb
  }

  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    pod_cidr            = local.pod_cidr
    network_data_plane  = "cilium"
    network_policy      = "cilium"
    load_balancer_sku   = "standard"
    outbound_type       = "loadBalancer"
  }

  # Node pools are sized by hand in this project; automatic node provisioning stays off
  node_provisioning_profile {
    mode = "Manual"
  }
}

# The subnet lives outside the cluster's own resource group, so the cluster identity
# needs explicit rights on it to attach nodes and manage load balancer configuration
resource "azurerm_role_assignment" "subnet_network_contributor" {
  scope                = var.subnet_id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_kubernetes_cluster.main.identity[0].principal_id
}

# for_each keys each pool by its name, so removing one entry from the map destroys
# only that pool; with count, the pools after it would shift index and be recreated
resource "azurerm_kubernetes_cluster_node_pool" "user" {
  for_each = var.user_node_pools

  name                  = each.key
  kubernetes_cluster_id = azurerm_kubernetes_cluster.main.id
  mode                  = "User"
  vm_size               = each.value.vm_size
  node_count            = each.value.node_count
  vnet_subnet_id        = var.subnet_id
  os_disk_type          = "Managed"
  os_disk_size_gb       = local.os_disk_size_gb
  tags                  = var.tags
}
