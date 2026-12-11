# -----------------------------------------------------------------------------
# outputs.tf: values this module hands back to whoever uses it.
#
# In terraform-azure-live, other components read these through Terragrunt
# "dependency" blocks. For example, the VNet reads resource_group_name below
# instead of you typing the name twice.
# -----------------------------------------------------------------------------

# Full Azure ID, e.g. /subscriptions/<id>/resourceGroups/rg-lopez-dev.
# Role assignments use IDs to say "grant this permission ON this thing".
output "id" {
  description = "The ID of the resource group."
  value       = azurerm_resource_group.this.id
}

# The name, as created in Azure. Most other resources need it.
output "name" {
  description = "The name of the resource group."
  value       = azurerm_resource_group.this.name
}

# The region, so resources placed in this group can use the same one.
output "location" {
  description = "The Azure region of the resource group."
  value       = azurerm_resource_group.this.location
}
