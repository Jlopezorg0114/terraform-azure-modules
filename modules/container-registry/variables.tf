# -----------------------------------------------------------------------------
# variables.tf: the inputs the caller must fill in.
# The registry admin account (a shared username + password) is NOT an input:
# it is always off (see main.tf).
# -----------------------------------------------------------------------------

# The registry name. It becomes its web address: <name>.azurecr.io, so it must
# be unique across ALL of Azure.
variable "name" {
  description = "Name of the container registry. 5-50 letters and numbers only (no hyphens). Must be globally unique. Becomes <name>.azurecr.io."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9]{5,50}$", var.name))
    error_message = "The name must be 5-50 characters and use only letters and numbers (no hyphens), e.g. \"acrlopezdev001\"."
  }
}

# In terraform-azure-live this comes from the resource-group module's output.
variable "resource_group_name" {
  description = "Name of the existing resource group to create the registry in."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9._()-]{0,89}[a-zA-Z0-9_()-]$", var.resource_group_name))
    error_message = "The resource group name must be 1-90 characters, use only letters, numbers, periods, underscores, hyphens or parentheses, and must not end with a period."
  }
}

# Keep the registry in the same region as AKS: pulling images within one
# region is faster and has no data transfer charge.
variable "location" {
  description = "Azure region for the registry, in short form (e.g. eastus2). Use the same region as AKS."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+$", var.location))
    error_message = "Use the short region name in lowercase with no spaces, e.g. \"eastus2\", not \"East US 2\"."
  }
}

# Pricing tier:
#   Basic     cheapest (~$5/month), 10 GB included: right for learning
#   Standard  more storage and speed (~$20/month)
#   Premium   private networking, geo-replication (~$50/month)
variable "sku" {
  description = "Pricing tier: Basic (cheapest), Standard or Premium."
  type        = string
  default     = "Basic"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.sku)
    error_message = "sku must be exactly Basic, Standard or Premium (case-sensitive)."
  }
}

# Whether the registry can be reached from the internet. Turning it off
# requires Premium plus a private endpoint, so it stays on for Basic.
variable "public_network_access_enabled" {
  description = "Allow access from public networks. Setting false requires the Premium tier."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags to apply to the registry. A managed_by = \"terraform\" tag is always added."
  type        = map(string)
  default     = {}
}
