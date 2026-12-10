output "resource_group_name" {
  description = "Name of the environment's resource group."
  value       = azurerm_resource_group.main.name
}

output "location" {
  description = "Azure region the environment is deployed to."
  value       = azurerm_resource_group.main.location
}

output "aks_cluster_name" {
  description = "Name of the AKS cluster, used by az aks get-credentials."
  value       = module.aks.cluster_name
}

# With count the database module is a list of zero or one instance; one() returns
# the single value, or null when enable_database is false
output "database_fqdn" {
  description = "Private host name of the PostgreSQL server; null when the database is disabled."
  value       = one(module.database[*].server_fqdn)
}

output "database_administrator_login" {
  description = "Administrator user name of the PostgreSQL server."
  value       = one(module.database[*].administrator_login)
}

# Hidden in plan and apply output only; the value is still stored in plain text in the
# state file and is printed by terraform output -raw database_administrator_password
output "database_administrator_password" {
  description = "Administrator password of the PostgreSQL server."
  value       = one(module.database[*].administrator_password)
  sensitive   = true
}
