# -----------------------------------------------------------------------------
# outputs.tf: values this module hands back to whoever uses it.
# -----------------------------------------------------------------------------

# The subnet's full Azure ID. This is the most important output: AKS takes it
# as an input (to place its nodes here), and the NSG and route table
# association modules use it to know which subnet to attach to.
output "id" {
  description = "The ID of the subnet."
  value       = azurerm_subnet.this.id
}

output "name" {
  description = "The name of the subnet."
  value       = azurerm_subnet.this.name
}

# Useful for NSG rules that should only apply to traffic from this subnet.
output "address_prefixes" {
  description = "The address ranges of the subnet."
  value       = azurerm_subnet.this.address_prefixes
}
