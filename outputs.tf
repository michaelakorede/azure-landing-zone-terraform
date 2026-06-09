output "resource_group_name" {
  description = "Landing zone resource group name."
  value       = azurerm_resource_group.landing_zone.name
}

output "hub_virtual_network_id" {
  description = "Hub virtual network resource ID."
  value       = azurerm_virtual_network.hub.id
}

output "subnet_ids" {
  description = "Map of subnet names to resource IDs."
  value       = { for name, subnet in azurerm_subnet.hub : name => subnet.id }
}

output "log_analytics_workspace_id" {
  description = "Log Analytics workspace resource ID."
  value       = azurerm_log_analytics_workspace.platform.id
}

output "key_vault_uri" {
  description = "Key Vault URI."
  value       = azurerm_key_vault.platform.vault_uri
}

output "key_vault_name" {
  description = "Key Vault name."
  value       = azurerm_key_vault.platform.name
}

output "bastion_host_id" {
  description = "Azure Bastion host resource ID when enabled."
  value       = try(azurerm_bastion_host.platform[0].id, null)
}

output "terraform_next_steps" {
  description = "Suggested next commands after deployment."
  value = {
    resource_group = azurerm_resource_group.landing_zone.name
    vnet_name      = azurerm_virtual_network.hub.name
    key_vault_name = azurerm_key_vault.platform.name
    workspace_name = azurerm_log_analytics_workspace.platform.name
  }
}
