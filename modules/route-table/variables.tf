# -----------------------------------------------------------------------------
# variables.tf: the inputs the caller must fill in.
# No environment-specific defaults. dev and prod pass their own values.
# -----------------------------------------------------------------------------

# The route table's name, e.g. "rt-aks-dev".
variable "name" {
  description = "Name of the route table. 1-80 characters: letters, numbers, periods, underscores and hyphens. Must start with a letter or number and end with a letter, number or underscore."
  type        = string

  validation {
    # Same naming rule as subnets and NSGs.
    condition     = can(regex("^[a-zA-Z0-9]([a-zA-Z0-9._-]{0,78}[a-zA-Z0-9_])?$", var.name))
    error_message = "The name must be 1-80 characters, use only letters, numbers, periods, underscores or hyphens, start with a letter or number, and end with a letter, number or underscore."
  }
}

# The resource group to create the route table in. In terraform-azure-live
# this comes from the resource-group module's "name" output.
variable "resource_group_name" {
  description = "Name of the existing resource group to create the route table in."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9._()-]{0,89}[a-zA-Z0-9_()-]$", var.resource_group_name))
    error_message = "The resource group name must be 1-90 characters, use only letters, numbers, periods, underscores, hyphens or parentheses, and must not end with a period."
  }
}

# The Azure region. Must be the same region as the subnet it will be attached to.
variable "location" {
  description = "Azure region for the route table, in short form (e.g. eastus2). Must match the region of the subnet it will be attached to."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+$", var.location))
    error_message = "Use the short region name in lowercase with no spaces, e.g. \"eastus2\", not \"East US 2\"."
  }
}

# Whether routes learned over BGP (from a VPN or ExpressRoute connection to a
# company network) are added to subnets using this table.
#   true  = accept them (Azure's default)
#   false = ignore them, e.g. to force all traffic through a firewall
variable "bgp_route_propagation_enabled" {
  description = "Whether routes learned via BGP (VPN/ExpressRoute gateways) are propagated to subnets using this route table. Defaults to true, Azure's default."
  type        = bool
  default     = true
}

# Labels attached to the route table.
variable "tags" {
  description = "Tags to apply to the route table. A managed_by = \"terraform\" tag is always added."
  type        = map(string)
  default     = {}
}
