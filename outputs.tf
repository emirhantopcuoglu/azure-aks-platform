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

output "database_fqdn" {
  description = "Private host name of the PostgreSQL server."
  value       = module.database.server_fqdn
}
