output "cluster_name" {
  description = "Name of the AKS cluster, used by az aks get-credentials."
  value       = azurerm_kubernetes_cluster.main.name
}

output "node_resource_group" {
  description = "Resource group AKS creates for the node VMs, load balancer and disks."
  value       = azurerm_kubernetes_cluster.main.node_resource_group
}
