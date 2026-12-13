# -----------------------------------------------------------------------------
# outputs.tf: values this module hands back. None of them are secrets.
# There is no admin username/password output, because the admin account is
# always off.
# -----------------------------------------------------------------------------

# Used as the scope for role assignments (AcrPull for AKS, AcrPush for the
# app pipeline).
output "id" {
  description = "The resource ID of the registry. Use it as the scope for AcrPull / AcrPush role assignments."
  value       = azurerm_container_registry.this.id
}

output "name" {
  description = "The name of the registry. Used by 'az acr login --name <name>'."
  value       = azurerm_container_registry.this.name
}

# The address images are pushed to and pulled from, e.g. acrlopezdev001.azurecr.io.
# A full image name looks like: <login_server>/python-demo-app:<git-sha>
output "login_server" {
  description = "The registry's address, e.g. <name>.azurecr.io. Image names start with it."
  value       = azurerm_container_registry.this.login_server
}
