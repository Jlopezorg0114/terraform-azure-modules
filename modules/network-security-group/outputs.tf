# -----------------------------------------------------------------------------
# outputs.tf: values this module hands back to whoever uses it.
# -----------------------------------------------------------------------------

# The NSG's full Azure ID. The subnet-nsg-association module uses it to
# attach this NSG to a subnet.
output "id" {
  description = "The ID of the network security group."
  value       = azurerm_network_security_group.this.id
}

# The network-security-rule module needs the NSG's name...
output "name" {
  description = "The name of the network security group."
  value       = azurerm_network_security_group.this.name
}

# ...and its resource group, to know which NSG to add a rule to.
output "resource_group_name" {
  description = "The name of the resource group the network security group is in."
  value       = azurerm_network_security_group.this.resource_group_name
}

output "location" {
  description = "The Azure region of the network security group."
  value       = azurerm_network_security_group.this.location
}
