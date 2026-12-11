# -----------------------------------------------------------------------------
# variables.tf: the inputs the caller must fill in.
# No environment-specific defaults. dev and prod pass their own values.
# -----------------------------------------------------------------------------

# The VNet's name, e.g. "vnet-lopez-dev".
variable "name" {
  description = "Name of the virtual network. 2-64 characters: letters, numbers, periods, underscores and hyphens. Must start with a letter or number and end with a letter, number or underscore."
  type        = string

  validation {
    # Regex breakdown (Azure's VNet naming rules):
    #   ^[a-zA-Z0-9]         first character: a letter or number
    #   [a-zA-Z0-9._-]{0,62} middle: up to 62 allowed characters
    #   [a-zA-Z0-9_]$        last character: a letter, number or underscore
    # Total length: 2 to 64 characters.
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9._-]{0,62}[a-zA-Z0-9_]$", var.name))
    error_message = "The name must be 2-64 characters, use only letters, numbers, periods, underscores or hyphens, start with a letter or number, and end with a letter, number or underscore."
  }
}

# The resource group to create the VNet in. In terraform-azure-live this comes
# from the resource-group module's "name" output, not typed by hand.
variable "resource_group_name" {
  description = "Name of the existing resource group to create the virtual network in."
  type        = string

  validation {
    # Same rule as the resource-group module: 1-90 characters, not ending in a period.
    condition     = can(regex("^[a-zA-Z0-9._()-]{0,89}[a-zA-Z0-9_()-]$", var.resource_group_name))
    error_message = "The resource group name must be 1-90 characters, use only letters, numbers, periods, underscores, hyphens or parentheses, and must not end with a period."
  }
}

# The Azure region, e.g. "eastus2". Must match the region where the
# subnets' resources (like AKS) will be created.
variable "location" {
  description = "Azure region for the virtual network, in short form (e.g. eastus2)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+$", var.location))
    error_message = "Use the short region name in lowercase with no spaces, e.g. \"eastus2\", not \"East US 2\"."
  }
}

# The private IP range(s) for the whole network, e.g. ["10.10.0.0/16"].
# Subnets are carved out of this range later.
variable "address_space" {
  description = "List of address ranges for the virtual network in CIDR notation, e.g. [\"10.10.0.0/16\"]."
  type        = list(string)

  # Rule 1: at least one range is required.
  validation {
    condition     = length(var.address_space) > 0
    error_message = "Provide at least one address range, e.g. [\"10.10.0.0/16\"]."
  }

  # Rule 2: every entry must be a valid network address in CIDR form.
  # cidrsubnet(cidr, 0, 0) returns the network address of the range:
  #   - "10.10.0.0/16"  -> "10.10.0.0/16"   (same, so it's valid)
  #   - "10.10.5.0/16"  -> "10.10.0.0/16"   (different: the address isn't the start of the range)
  #   - "10.10.0.0"     -> error            (no /prefix, so try() returns false)
  validation {
    condition = alltrue([
      for cidr in var.address_space : try(cidrsubnet(cidr, 0, 0) == cidr, false)
    ])
    error_message = "Each address range must be a valid network address in CIDR notation, e.g. \"10.10.0.0/16\" (not \"10.10.5.0/16\" or \"10.10.0.0\")."
  }
}

# Optional custom DNS servers. Empty means Azure's own DNS, which is what
# you want unless you run your own DNS servers.
variable "dns_servers" {
  description = "Optional list of custom DNS server IP addresses. Leave empty to use Azure-provided DNS."
  type        = list(string)
  default     = []

  validation {
    # cidrnetmask() only works on a valid IPv4 address, so wrapping it in
    # can() is a simple way to check each entry is a real IPv4 address.
    condition     = alltrue([for ip in var.dns_servers : can(cidrnetmask("${ip}/32"))])
    error_message = "Each DNS server must be a valid IPv4 address, e.g. \"10.10.0.4\"."
  }
}

# Labels attached to the VNet.
variable "tags" {
  description = "Tags to apply to the virtual network. A managed_by = \"terraform\" tag is always added."
  type        = map(string)
  default     = {}
}
