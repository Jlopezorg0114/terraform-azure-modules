# -----------------------------------------------------------------------------
# outputs.tf: values this module hands back to whoever uses it.
# -----------------------------------------------------------------------------

# The association's ID. In Azure this is the same as the subnet's ID.
output "id" {
  description = "The ID of the subnet-NSG association (the same as the subnet ID)."
  value       = azurerm_subnet_network_security_group_association.this.id
}

# Passed through so other components can depend on "the subnet, once it is
# protected" instead of just "the subnet". For example, AKS can read the
# subnet ID from here, so it is only built after the NSG is attached.
output "subnet_id" {
  description = "The ID of the subnet the NSG is attached to."
  value       = azurerm_subnet_network_security_group_association.this.subnet_id
}

output "network_security_group_id" {
  description = "The ID of the attached network security group."
  value       = azurerm_subnet_network_security_group_association.this.network_security_group_id
}
