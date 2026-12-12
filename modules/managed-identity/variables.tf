# -----------------------------------------------------------------------------
# variables.tf: the inputs the caller must fill in.
# No environment-specific defaults. dev and prod pass their own values.
# -----------------------------------------------------------------------------

# The identity's name, e.g. "id-aks-dev".
variable "name" {
  description = "Name of the user-assigned managed identity. 3-128 characters: letters, numbers, hyphens and underscores. Must start with a letter or number."
  type        = string

  validation {
    # Regex breakdown (Azure's naming rules for user-assigned identities):
    #   ^[a-zA-Z0-9]          first character: a letter or number
    #   [a-zA-Z0-9_-]{2,127}  then 2-127 letters, numbers, hyphens or underscores
    # Total length: 3 to 128 characters. Periods are NOT allowed.
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9_-]{2,127}$", var.name))
    error_message = "The name must be 3-128 characters, use only letters, numbers, hyphens or underscores, and start with a letter or number."
  }
}

# The resource group to create the identity in. In terraform-azure-live this
# comes from the resource-group module's "name" output.
variable "resource_group_name" {
  description = "Name of the existing resource group to create the managed identity in."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9._()-]{0,89}[a-zA-Z0-9_()-]$", var.resource_group_name))
    error_message = "The resource group name must be 1-90 characters, use only letters, numbers, periods, underscores, hyphens or parentheses, and must not end with a period."
  }
}

# The Azure region, e.g. "eastus2". Keep it in the same region as the
# resources that use it (AKS).
variable "location" {
  description = "Azure region for the managed identity, in short form (e.g. eastus2)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+$", var.location))
    error_message = "Use the short region name in lowercase with no spaces, e.g. \"eastus2\", not \"East US 2\"."
  }
}

# Labels attached to the identity.
variable "tags" {
  description = "Tags to apply to the managed identity. A managed_by = \"terraform\" tag is always added."
  type        = map(string)
  default     = {}
}
