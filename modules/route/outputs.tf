# -----------------------------------------------------------------------------
# outputs.tf: values this module hands back to whoever uses it.
# -----------------------------------------------------------------------------

output "id" {
  description = "The ID of the route."
  value       = azurerm_route.this.id
}

output "name" {
  description = "The name of the route."
  value       = azurerm_route.this.name
}
