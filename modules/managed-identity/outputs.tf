# -----------------------------------------------------------------------------
# outputs.tf: values this module hands back to whoever uses it.
#
# None of these are secrets: they are identifiers, like a username without a
# password. A managed identity has no password at all.
# -----------------------------------------------------------------------------

# The Azure resource ID. AKS uses it to say "run as this identity".
output "id" {
  description = "The resource ID of the managed identity. Used by resources that run as this identity (e.g. AKS)."
  value       = azurerm_user_assigned_identity.this.id
}

output "name" {
  description = "The name of the managed identity."
  value       = azurerm_user_assigned_identity.this.name
}

# The identity's object ID in Entra ID. Role assignments use it to say
# "give THIS identity a permission".
output "principal_id" {
  description = "The principal (object) ID of the identity in Entra ID. Used by role assignments to grant it permissions."
  value       = azurerm_user_assigned_identity.this.principal_id
}

# The application (client) ID. Used by applications that sign in as this
# identity, e.g. with Kubernetes workload identity.
output "client_id" {
  description = "The client (application) ID of the identity. Used by applications that sign in as this identity."
  value       = azurerm_user_assigned_identity.this.client_id
}

# The Entra ID tenant (directory) the identity belongs to.
output "tenant_id" {
  description = "The ID of the Entra ID tenant the identity belongs to."
  value       = azurerm_user_assigned_identity.this.tenant_id
}

# The names of the federated credentials (empty if none were requested).
output "federated_credential_names" {
  description = "Names of the federated identity credentials created on the identity."
  value       = keys(azurerm_federated_identity_credential.this)
}
