# -----------------------------------------------------------------------------
# main.tf: what this module creates.
#
# One Azure storage account: Azure's service for storing files (blobs), file
# shares, queues and tables. Secure by default:
#   - HTTPS only, TLS 1.2 or newer
#   - no anonymous (public) access to blobs
#   - shared keys (master passwords) off unless the caller turns them on
#   - firewall denies traffic by default
#   - deleted data can be restored for a few days (soft delete)
#
# Note: this is NOT the account that stores Terraform state. That one is
# created once by hand (bootstrap), because Terraform needs it before it
# can run at all.
# -----------------------------------------------------------------------------

locals {
  tags = merge(
    { managed_by = "terraform" },
    var.tags
  )
}

# TFLint suggests lifecycle { prevent_destroy = true } for resources that hold
# data. It isn't used here: lifecycle settings can't be variables, so every
# environment would be undeletable, and this project destroys environments
# that aren't in use. Soft delete (below) protects against accidents instead.
# tflint-ignore: azurerm_resources_missing_prevent_destroy
resource "azurerm_storage_account" "this" {
  name                     = var.name
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_kind             = "StorageV2" # The standard, general-purpose kind
  account_tier             = var.account_tier
  account_replication_type = var.account_replication_type

  # --- Fixed security settings (not inputs on purpose) ---
  https_traffic_only_enabled       = true     # Refuse unencrypted http://
  min_tls_version                  = "TLS1_2" # Refuse old, weak encryption
  allow_nested_items_to_be_public  = false    # No anonymous blob access, ever
  cross_tenant_replication_enabled = false    # Data can't be copied to other tenants
  default_to_oauth_authentication  = true     # Portal uses Entra ID, not keys
  shared_access_key_enabled        = var.shared_access_key_enabled

  # Firewall. Always present, so the default is never "open to the internet"
  # by accident.
  network_rules {
    default_action             = var.network_default_action
    bypass                     = ["AzureServices"] # Trusted Azure services (e.g. backup) still get in
    ip_rules                   = var.allowed_ip_ranges
    virtual_network_subnet_ids = var.allowed_subnet_ids
  }

  # Soft delete for blobs and containers: a safety net for accidents.
  blob_properties {
    delete_retention_policy {
      days = var.soft_delete_retention_days
    }

    container_delete_retention_policy {
      days = var.soft_delete_retention_days
    }
  }

  tags = local.tags

  lifecycle {
    # Premium storage only supports copies inside one region (LRS or ZRS).
    # This checks TWO inputs together, so it is a precondition.
    precondition {
      condition     = var.account_tier == "Standard" || contains(["LRS", "ZRS"], var.account_replication_type)
      error_message = "Premium storage accounts only support LRS or ZRS replication, not ${var.account_replication_type}."
    }
  }
}
