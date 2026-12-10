environment = "dev"
location    = "swedencentral"

vnet_address_space = "10.10.0.0/16"
aks_subnet_prefix  = "10.10.1.0/24"
db_subnet_prefix   = "10.10.2.0/24"

aks_node_vm_size = "Standard_D2pls_v6"
aks_node_count   = 1

aks_user_node_pools = {}

enable_database = false
db_sku_name     = "B_Standard_B1ms"
