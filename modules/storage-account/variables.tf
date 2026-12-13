# -----------------------------------------------------------------------------
# variables.tf: the inputs the caller must fill in.
# Security settings that should NEVER change (HTTPS only, TLS 1.2, no public
# blobs) are not inputs at all: they are fixed in main.tf.
# -----------------------------------------------------------------------------

# The account name. It becomes part of a web address
# (https://<name>.blob.core.windows.net), so it must be unique across ALL of
# Azure, not just your subscription.
variable "name" {
  description = "Name of the storage account. 3-24 characters, lowercase letters and numbers only. Must be globally unique in Azure."
  type        = string

  validation {
    # No hyphens, no capitals: Azure's rule for storage account names.
    condition     = can(regex("^[a-z0-9]{3,24}$", var.name))
    error_message = "The name must be 3-24 characters and use only lowercase letters and numbers (no hyphens or capitals), e.g. \"stappdev001\"."
  }
}

# In terraform-azure-live this comes from the resource-group module's output.
variable "resource_group_name" {
  description = "Name of the existing resource group to create the storage account in."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9._()-]{0,89}[a-zA-Z0-9_()-]$", var.resource_group_name))
    error_message = "The resource group name must be 1-90 characters, use only letters, numbers, periods, underscores, hyphens or parentheses, and must not end with a period."
  }
}

variable "location" {
  description = "Azure region for the storage account, in short form (e.g. eastus2)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+$", var.location))
    error_message = "Use the short region name in lowercase with no spaces, e.g. \"eastus2\", not \"East US 2\"."
  }
}

# Performance tier. Standard (hard disks behind the scenes) is the cheapest
# and is right for almost everything. Premium (SSD) costs much more.
variable "account_tier" {
  description = "Performance tier: Standard (cheapest) or Premium."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Standard", "Premium"], var.account_tier)
    error_message = "account_tier must be exactly Standard or Premium (case-sensitive)."
  }
}

# How many copies Azure keeps, and where:
#   LRS   3 copies in one datacenter                (cheapest)
#   ZRS   3 copies across 3 datacenters in a region
#   GRS   LRS + 3 more copies in a second region
#   GZRS  ZRS + 3 more copies in a second region
#   RA-   same as GRS/GZRS, and you can READ the second region's copy
variable "account_replication_type" {
  description = "Replication: LRS (cheapest), ZRS, GRS, RAGRS, GZRS or RAGZRS."
  type        = string
  default     = "LRS"

  validation {
    condition     = contains(["LRS", "ZRS", "GRS", "RAGRS", "GZRS", "RAGZRS"], var.account_replication_type)
    error_message = "account_replication_type must be exactly one of: LRS, ZRS, GRS, RAGRS, GZRS, RAGZRS."
  }
}

# Shared keys are like a master password for the whole account. Turned OFF by
# default, so access must go through Entra ID (identities + role
# assignments), which can be audited and limited.
variable "shared_access_key_enabled" {
  description = "Allow access with the account's shared keys (a master password). Default false: use Entra ID instead."
  type        = bool
  default     = false
}

# Firewall: what happens to traffic that matches no rule below.
#   Deny  (default) only the allowed IPs/subnets and trusted Azure services
#   Allow           anyone on the internet who has permission
variable "network_default_action" {
  description = "Firewall default for traffic that matches no rule: Deny (default) or Allow."
  type        = string
  default     = "Deny"

  validation {
    condition     = contains(["Deny", "Allow"], var.network_default_action)
    error_message = "network_default_action must be exactly Deny or Allow (case-sensitive)."
  }
}

# Public IP addresses allowed through the firewall, e.g. ["203.0.113.10"] or
# ["203.0.113.0/24"]. Azure does not accept /31 or /32 here: write a single
# address without the "/32".
variable "allowed_ip_ranges" {
  description = "Public IPv4 addresses or CIDR ranges allowed through the firewall, e.g. [\"203.0.113.10\", \"198.51.100.0/24\"]. No /31 or /32."
  type        = list(string)
  default     = []

  validation {
    condition = alltrue([
      for r in var.allowed_ip_ranges :
      # A valid address or range (checked by cidrhost), and not /31 or /32.
      can(cidrhost(strcontains(r, "/") ? r : "${r}/32", 0)) && !can(regex("/3[12]$", r))
    ])
    error_message = "Each entry must be an IPv4 address (e.g. 203.0.113.10) or CIDR range up to /30 (e.g. 198.51.100.0/24). Write a single address without /32."
  }
}

# Subnets allowed through the firewall. The subnet must have the
# "Microsoft.Storage" service endpoint turned on (subnet module input).
variable "allowed_subnet_ids" {
  description = "IDs of subnets allowed through the firewall. Each subnet needs the Microsoft.Storage service endpoint."
  type        = list(string)
  default     = []

  validation {
    condition = alltrue([
      for id in var.allowed_subnet_ids :
      can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.Network/virtualNetworks/[^/]+/subnets/[^/]+$", id))
    ])
    error_message = "Each entry must be a full subnet resource ID (/subscriptions/.../resourceGroups/.../providers/Microsoft.Network/virtualNetworks/.../subnets/...)."
  }
}

# Soft delete: deleted blobs and containers can be restored for this many days.
variable "soft_delete_retention_days" {
  description = "Days that deleted blobs and containers can still be restored (1-365)."
  type        = number
  default     = 7

  validation {
    condition     = var.soft_delete_retention_days >= 1 && var.soft_delete_retention_days <= 365 && floor(var.soft_delete_retention_days) == var.soft_delete_retention_days
    error_message = "soft_delete_retention_days must be a whole number from 1 to 365."
  }
}

variable "tags" {
  description = "Tags to apply to the storage account. A managed_by = \"terraform\" tag is always added."
  type        = map(string)
  default     = {}
}
