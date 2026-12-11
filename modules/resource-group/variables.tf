# -----------------------------------------------------------------------------
# variables.tf: the inputs ("blanks") the caller must fill in.
#
# None of these have environment-specific defaults. dev and prod pass their
# own values from terraform-azure-live.
# -----------------------------------------------------------------------------

# The resource group's name, e.g. "rg-lopez-dev".
variable "name" {
  description = "Name of the resource group. 1-90 characters: letters, numbers, periods, underscores, hyphens and parentheses. Cannot end with a period."
  type        = string

  # Validation runs BEFORE Terraform calls Azure, so a bad name fails
  # immediately with a clear message instead of a confusing Azure error.
  validation {
    # Regex breakdown:
    #   ^                    start of the name
    #   [a-zA-Z0-9._()-]{0,89}  up to 89 allowed characters (period allowed here)
    #   [a-zA-Z0-9_()-]      one final character that is NOT a period
    #   $                    end of the name
    # Total length: 1 to 90 characters, matching Azure's rules.
    condition     = can(regex("^[a-zA-Z0-9._()-]{0,89}[a-zA-Z0-9_()-]$", var.name))
    error_message = "The name must be 1-90 characters, use only letters, numbers, periods, underscores, hyphens or parentheses, and must not end with a period."
  }
}

# The Azure region, e.g. "eastus2".
variable "location" {
  description = "Azure region for the resource group, in short form (e.g. eastus2, westeurope)."
  type        = string

  validation {
    # Short region names are lowercase letters and numbers only.
    # This rejects display names like "East US 2", so every module
    # uses one consistent form.
    condition     = can(regex("^[a-z0-9]+$", var.location))
    error_message = "Use the short region name in lowercase with no spaces, e.g. \"eastus2\", not \"East US 2\"."
  }
}

# Labels attached to the resource group (environment, owner, cost center...).
variable "tags" {
  description = "Tags to apply to the resource group. A managed_by = \"terraform\" tag is always added."
  type        = map(string) # Key/value pairs of text, e.g. { environment = "dev" }
  default     = {}          # Optional: if the caller passes nothing, use an empty map
}
