# -----------------------------------------------------------------------------
# outputs.tf: values this module hands back to whoever uses it.
# -----------------------------------------------------------------------------

# The association's ID. In Azure this is the same as the subnet's ID.
output "id" {
  description = "The ID of the subnet-route table association (the same as the subnet ID)."
  value       = azurerm_subnet_route_table_association.this.id
}

# Passed through so other components can depend on "the subnet, once its
# routing is in place" instead of just "the subnet". For example, AKS can
# read the subnet ID from here, so it is only built after the route table
# is attached.
output "subnet_id" {
  description = "The ID of the subnet the route table is attached to."
  value       = azurerm_subnet_route_table_association.this.subnet_id
}

output "route_table_id" {
  description = "The ID of the attached route table."
  value       = azurerm_subnet_route_table_association.this.route_table_id
}
