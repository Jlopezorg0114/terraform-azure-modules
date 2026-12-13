# -----------------------------------------------------------------------------
# main.tf: what this module creates.
#
# One Azure role assignment (Azure RBAC): it gives ONE identity ONE role on
# ONE scope. Examples in this project:
#   - AKS's kubelet identity gets "AcrPull" on the container registry, so AKS
#     can pull images WITHOUT a registry password.
#   - AKS's identity gets "Network Contributor" on its subnet, so it can
#     attach nodes and load balancers to your network.
#
# Role assignments have no tags and no cost.
# -----------------------------------------------------------------------------

locals {
  # Roles that let the holder give permissions to others (including
  # themselves). Granting them by accident is a serious security risk.
  # Compared in lowercase so "owner" is caught as well as "Owner".
  privileged_roles = [
    "owner",
    "user access administrator",
    "role based access control administrator",
  ]

  is_privileged_role = contains(local.privileged_roles, lower(var.role_definition_name))
}

resource "azurerm_role_assignment" "this" {
  scope                = var.scope
  role_definition_name = var.role_definition_name
  principal_id         = var.principal_id
  principal_type       = var.principal_type
  description          = var.description

  lifecycle {
    # A precondition can look at TWO inputs at once (role name AND the
    # safety switch), which a single variable validation can't do on
    # Terraform 1.5. It runs before anything is sent to Azure.
    precondition {
      condition     = !local.is_privileged_role || var.allow_privileged_role
      error_message = "\"${var.role_definition_name}\" can grant permissions to others. Use a narrower role, or set allow_privileged_role = true if this is really intended."
    }
  }
}
