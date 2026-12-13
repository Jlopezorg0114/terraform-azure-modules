# -----------------------------------------------------------------------------
# outputs.tf: values this module hands back. None of them are secrets.
# -----------------------------------------------------------------------------

# The role assignment's own resource ID. Other components can depend on it to
# make sure the permission exists BEFORE they are built (for example, AKS
# should only be created once it is allowed to use its subnet).
output "id" {
  description = "The resource ID of the role assignment."
  value       = azurerm_role_assignment.this.id
}

output "scope" {
  description = "The scope the role was granted on."
  value       = azurerm_role_assignment.this.scope
}

output "role_definition_name" {
  description = "The name of the role that was granted."
  value       = azurerm_role_assignment.this.role_definition_name
}

output "principal_id" {
  description = "The object ID of the identity that received the role."
  value       = azurerm_role_assignment.this.principal_id
}
