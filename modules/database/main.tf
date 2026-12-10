locals {
  administrator_login = "psqladmin"
  postgresql_version  = "17"

  # 32 GB is the smallest storage size and maps to the cheapest disk tier (P4)
  storage_mb = 32768

  # Audit logging and per-IP throttling after repeated login failures (CIS Azure benchmark);
  # connection_throttle.enable is off by default on Flexible Server
  server_parameters = {
    "log_connections"            = "on"
    "log_checkpoints"            = "on"
    "connection_throttle.enable" = "on"
  }
}

# Letters and digits only: special characters would need escaping in connection strings,
# and 32 characters from three character classes still meet the Azure password policy
resource "random_password" "administrator" {
  length      = 32
  special     = false
  min_upper   = 1
  min_lower   = 1
  min_numeric = 1
}

# A server inside a VNet has no public DNS record; this zone answers its name
# with the private IP, and only for VNets linked to it
resource "azurerm_private_dns_zone" "postgresql" {
  name                = "${var.name_suffix}.private.postgres.database.azure.com"
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "postgresql" {
  name                = "link-${var.name_suffix}"
  private_dns_zone_id = azurerm_private_dns_zone.postgresql.id
  virtual_network_id  = var.vnet_id
  tags                = var.tags
}

resource "azurerm_postgresql_flexible_server" "main" {
  name                          = "psql-${var.name_suffix}"
  resource_group_name           = var.resource_group_name
  location                      = var.location
  version                       = local.postgresql_version
  sku_name                      = var.sku_name
  storage_mb                    = local.storage_mb
  delegated_subnet_id           = var.subnet_id
  private_dns_zone_id           = azurerm_private_dns_zone.postgresql.id
  public_network_access_enabled = false
  administrator_login           = local.administrator_login
  administrator_password        = random_password.administrator.result
  tags                          = var.tags

  # Azure rejects the server if its DNS zone is not linked to the VNet yet
  depends_on = [azurerm_private_dns_zone_virtual_network_link.postgresql]
}

resource "azurerm_postgresql_flexible_server_configuration" "main" {
  for_each = local.server_parameters

  name      = each.key
  server_id = azurerm_postgresql_flexible_server.main.id
  value     = each.value
}
