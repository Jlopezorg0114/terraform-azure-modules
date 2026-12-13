# -----------------------------------------------------------------------------
# variables.tf: the inputs the caller must fill in.
#
# A role assignment answers three questions:
#   WHO       gets the permission   -> principal_id
#   WHAT      permission            -> role_definition_name
#   WHERE     it applies            -> scope
# -----------------------------------------------------------------------------

# WHERE: the Azure resource ID the permission applies to. It also applies to
# everything inside it (a resource group scope covers every resource in it).
# Use the smallest scope that works: one resource is better than a whole
# resource group, which is better than the whole subscription.
variable "scope" {
  description = "Resource ID the role applies to: a subscription (/subscriptions/<id>), a resource group (/subscriptions/<id>/resourceGroups/<rg>) or a single resource (.../providers/<type>/<name>)."
  type        = string

  validation {
    # Regex breakdown:
    #   ^/subscriptions/[^/]+                 a subscription (always required)
    #   (/resourceGroups/[^/]+                optionally a resource group...
    #     (/providers/[^/]+/.+[^/])?          ...and optionally a resource in it
    #   )?$
    # Case-sensitive ("resourceGroups"), and no slash at the end.
    condition     = can(regex("^/subscriptions/[^/]+(/resourceGroups/[^/]+(/providers/[^/]+/.+[^/])?)?$", var.scope))
    error_message = "scope must be a full Azure resource ID starting with /subscriptions/<id> (optionally followed by /resourceGroups/<rg> and /providers/...), not a name, and must not end with a slash."
  }
}

# WHAT: the name of a built-in or custom Azure role, e.g. "AcrPull",
# "Network Contributor", "Reader".
variable "role_definition_name" {
  description = "Name of the Azure role to grant, e.g. \"AcrPull\" or \"Network Contributor\"."
  type        = string

  validation {
    condition     = length(trimspace(var.role_definition_name)) > 0
    error_message = "role_definition_name must not be empty."
  }
}

# WHO: the object ID of the identity in Entra ID. For a managed identity this
# comes from the managed-identity module's "principal_id" output.
variable "principal_id" {
  description = "Object (principal) ID in Entra ID of the user, group or identity that gets the role. A GUID, e.g. 00000000-0000-0000-0000-000000000000."
  type        = string

  validation {
    # A GUID: 8-4-4-4-12 hexadecimal characters. Catches the common mistake of
    # passing a name ("id-aks-dev") or a resource ID instead of the object ID.
    condition     = can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.principal_id))
    error_message = "principal_id must be a GUID (the identity's object ID), not a name or a resource ID."
  }
}

# What kind of principal it is. Managed identities and the GitHub Actions
# identity are both "ServicePrincipal". Telling Azure the type up front avoids
# a "principal not found" error when the identity was created seconds ago.
variable "principal_type" {
  description = "Type of the principal: ServicePrincipal (also used for managed identities), User or Group."
  type        = string
  default     = "ServicePrincipal"

  validation {
    condition     = contains(["ServicePrincipal", "User", "Group"], var.principal_type)
    error_message = "principal_type must be exactly one of: ServicePrincipal, User, Group (case-sensitive)."
  }
}

# Optional note shown in the Azure Portal, e.g. "AKS pulls images from ACR".
variable "description" {
  description = "Optional description of why this role assignment exists."
  type        = string
  default     = null
}

# Safety switch. Roles that can grant permissions to others (Owner, User Access
# Administrator, Role Based Access Control Administrator) are refused unless
# the caller turns this on on purpose. See the precondition in main.tf.
variable "allow_privileged_role" {
  description = "Set to true to allow roles that can grant access to others (Owner, User Access Administrator, Role Based Access Control Administrator). Default false (least privilege)."
  type        = bool
  default     = false
}
