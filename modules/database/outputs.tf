output "server_fqdn" {
  description = "Private host name of the server; resolves only inside linked VNets."
  value       = azurerm_postgresql_flexible_server.main.fqdn
}
