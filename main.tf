resource "azurerm_resource_group" "main" {
  name     = "rg-${local.name_suffix}"
  location = var.location
  tags     = local.common_tags
}

module "network" {
  source = "./modules/network"

  name_suffix         = local.name_suffix
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  address_space       = var.vnet_address_space
  aks_subnet_prefix   = var.aks_subnet_prefix
  db_subnet_prefix    = var.db_subnet_prefix
  tags                = local.common_tags
}

module "aks" {
  source = "./modules/aks"

  name_suffix         = local.name_suffix
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  subnet_id           = module.network.aks_subnet_id
  node_vm_size        = var.aks_node_vm_size
  node_count          = var.aks_node_count
  user_node_pools     = var.aks_user_node_pools
  tags                = local.common_tags
}

module "database" {
  source = "./modules/database"
  count  = var.enable_database ? 1 : 0

  name_suffix         = local.name_suffix
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  vnet_id             = module.network.vnet_id
  subnet_id           = module.network.db_subnet_id
  sku_name            = var.db_sku_name
  tags                = local.common_tags
}
