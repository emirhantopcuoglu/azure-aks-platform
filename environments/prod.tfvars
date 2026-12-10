environment = "prod"
location    = "swedencentral"

# A range that does not overlap dev keeps the two VNets peerable later
vnet_address_space = "10.20.0.0/16"
aks_subnet_prefix  = "10.20.1.0/24"
db_subnet_prefix   = "10.20.2.0/24"

# Two system nodes so the cluster survives the loss of one
aks_node_vm_size = "Standard_D2pls_v6"
aks_node_count   = 2

aks_user_node_pools = {
  apps  = { vm_size = "Standard_D2pls_v6", node_count = 2 }
  batch = { vm_size = "Standard_D2pls_v6", node_count = 1 }
}

enable_database = true
db_sku_name     = "GP_Standard_D2ds_v5"
