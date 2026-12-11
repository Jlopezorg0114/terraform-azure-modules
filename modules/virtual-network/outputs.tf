# -----------------------------------------------------------------------------
# outputs.tf: values this module hands back to whoever uses it.
# -----------------------------------------------------------------------------

# Full Azure ID of the VNet. Used for role assignments and peering.
output "id" {
  description = "The ID of the virtual network."
  value       = azurerm_virtual_network.this.id
}

# The subnet module needs this to know which VNet to create subnets in.
output "name" {
  description = "The name of the virtual network."
  value       = azurerm_virtual_network.this.name
}

# Passed through so the subnet module can use the same resource group
# without you typing it again.
output "resource_group_name" {
  description = "The name of the resource group the virtual network is in."
  value       = azurerm_virtual_network.this.resource_group_name
}

output "location" {
  description = "The Azure region of the virtual network."
  value       = azurerm_virtual_network.this.location
}

# Useful to check that subnet ranges fit inside the VNet's range.
output "address_space" {
  description = "The address ranges of the virtual network."
  value       = azurerm_virtual_network.this.address_space
}
