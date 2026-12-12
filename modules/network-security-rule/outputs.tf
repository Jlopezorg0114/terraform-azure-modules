# -----------------------------------------------------------------------------
# outputs.tf: values this module hands back to whoever uses it.
# -----------------------------------------------------------------------------

output "id" {
  description = "The ID of the security rule."
  value       = azurerm_network_security_rule.this.id
}

output "name" {
  description = "The name of the security rule."
  value       = azurerm_network_security_rule.this.name
}

# Handy when reviewing or documenting rule order.
output "priority" {
  description = "The priority of the security rule."
  value       = azurerm_network_security_rule.this.priority
}
