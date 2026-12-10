output "server_fqdn" {
  description = "Private host name of the server; resolves only inside linked VNets."
  value       = azurerm_postgresql_flexible_server.main.fqdn
}

output "administrator_login" {
  description = "Administrator user name of the server."
  value       = local.administrator_login
}

output "administrator_password" {
  description = "Generated administrator password."
  value       = random_password.administrator.result
  sensitive   = true
}
