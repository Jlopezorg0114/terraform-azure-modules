# -----------------------------------------------------------------------------
# outputs.tf: values this module hands back.
#
# On purpose, there are NO outputs for access keys or connection strings.
# Those are secrets: anyone who has them can read and delete all the data.
# Access is granted with role assignments instead (e.g. "Storage Blob Data
# Reader" on this account's id).
# -----------------------------------------------------------------------------

# Used as the scope for role assignments, e.g. "Storage Blob Data Contributor".
output "id" {
  description = "The resource ID of the storage account. Use it as the scope for role assignments."
  value       = azurerm_storage_account.this.id
}

output "name" {
  description = "The name of the storage account."
  value       = azurerm_storage_account.this.name
}

# The web address for blob storage, e.g. https://stappdev001.blob.core.windows.net/
output "primary_blob_endpoint" {
  description = "The URL of the account's blob service."
  value       = azurerm_storage_account.this.primary_blob_endpoint
}
