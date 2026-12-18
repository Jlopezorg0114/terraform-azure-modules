# -----------------------------------------------------------------------------
# main.tf: what this module creates.
#
# A user-assigned managed identity: an identity in Entra ID that Azure manages
# for you, with NO password or secret to store, rotate or leak.
#
# "User-assigned" means it is its own resource, so it can be created and given
# permissions BEFORE the resource that uses it (AKS) exists, and it survives
# if that resource is deleted and rebuilt.
# -----------------------------------------------------------------------------

locals {
  # Same tagging rule as every module: always mark resources as Terraform-managed.
  tags = merge(
    { managed_by = "terraform" },
    var.tags
  )
}

resource "azurerm_user_assigned_identity" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = local.tags

  # Note: this resource creates the identity only. It has NO permissions yet.
  # Permissions are granted separately by the role-assignment module, using
  # the principal_id output (least privilege: grant only what is needed).
}

# Trust for outside workloads (optional): e.g. GitHub Actions jobs in ONE
# environment of ONE repository may sign in as this identity, with no secret.
# The token's issuer, subject and audience must all match exactly.
resource "azurerm_federated_identity_credential" "this" {
  for_each = var.federated_credentials

  name                      = each.key
  user_assigned_identity_id = azurerm_user_assigned_identity.this.id
  issuer                    = each.value.issuer
  subject                   = each.value.subject
  audience                  = each.value.audiences
}
