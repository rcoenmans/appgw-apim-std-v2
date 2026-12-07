output "application_gateway_id" {
  description = "Application Gateway resource ID."
  value       = azapi_resource.gateway.id
}
output "public_ip_address" {
  description = "Gateway public IP, or null for a private-only frontend."
  value       = try(azapi_resource.public_ip[0].output.properties.ipAddress, null)
}
output "api_management_id" {
  description = "APIM resource ID. Public access remains enabled in this baseline."
  value       = azapi_resource.apim.id
}
output "api_management_gateway_url" {
  description = "APIM default gateway URL."
  value       = "https://${local.apim_name}.azure-api.net"
}
output "virtual_network_id" {
  description = "Virtual network resource ID."
  value       = azapi_resource.vnet.id
}
output "log_analytics_workspace_id" {
  description = "Log Analytics workspace resource ID."
  value       = azapi_resource.workspace.id
}
