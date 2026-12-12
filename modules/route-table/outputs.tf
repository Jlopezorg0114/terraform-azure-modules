# -----------------------------------------------------------------------------
# outputs.tf: values this module hands back to whoever uses it.
# -----------------------------------------------------------------------------

# The route table's full Azure ID. The subnet-route-table-association module
# uses it to attach this table to a subnet.
output "id" {
  description = "The ID of the route table."
  value       = azurerm_route_table.this.id
}

# The route module needs the table's name...
output "name" {
  description = "The name of the route table."
  value       = azurerm_route_table.this.name
}

# ...and its resource group, to know which table to add a route to.
output "resource_group_name" {
  description = "The name of the resource group the route table is in."
  value       = azurerm_route_table.this.resource_group_name
}

output "location" {
  description = "The Azure region of the route table."
  value       = azurerm_route_table.this.location
}
