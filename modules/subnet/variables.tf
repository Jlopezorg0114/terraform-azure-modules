# -----------------------------------------------------------------------------
# variables.tf: the inputs the caller must fill in.
# No environment-specific defaults. dev and prod pass their own values.
# -----------------------------------------------------------------------------

# The subnet's name, e.g. "snet-aks".
variable "name" {
  description = "Name of the subnet. 1-80 characters: letters, numbers, periods, underscores and hyphens. Must start with a letter or number and end with a letter, number or underscore."
  type        = string

  validation {
    # Regex breakdown (Azure's subnet naming rules):
    #   ^[a-zA-Z0-9]              first character: a letter or number
    #   (                         then, optionally (for names longer than 1):
    #     [a-zA-Z0-9._-]{0,78}      up to 78 allowed characters
    #     [a-zA-Z0-9_]              a last character that is a letter, number or underscore
    #   )?$
    # Total length: 1 to 80 characters.
    condition     = can(regex("^[a-zA-Z0-9]([a-zA-Z0-9._-]{0,78}[a-zA-Z0-9_])?$", var.name))
    error_message = "The name must be 1-80 characters, use only letters, numbers, periods, underscores or hyphens, start with a letter or number, and end with a letter, number or underscore."
  }
}

# The resource group the VNet is in. In terraform-azure-live this comes from
# the virtual-network module's "resource_group_name" output.
variable "resource_group_name" {
  description = "Name of the resource group that contains the virtual network."
  type        = string

  validation {
    # Same rule as the resource-group module: 1-90 characters, not ending in a period.
    condition     = can(regex("^[a-zA-Z0-9._()-]{0,89}[a-zA-Z0-9_()-]$", var.resource_group_name))
    error_message = "The resource group name must be 1-90 characters, use only letters, numbers, periods, underscores, hyphens or parentheses, and must not end with a period."
  }
}

# The VNet to create the subnet in. In terraform-azure-live this comes from
# the virtual-network module's "name" output, so you never type it twice.
variable "virtual_network_name" {
  description = "Name of the existing virtual network to create the subnet in."
  type        = string

  validation {
    # Same rule as the virtual-network module's name.
    condition     = can(regex("^[a-zA-Z0-9][a-zA-Z0-9._-]{0,62}[a-zA-Z0-9_]$", var.virtual_network_name))
    error_message = "The virtual network name must be 2-64 characters, use only letters, numbers, periods, underscores or hyphens, start with a letter or number, and end with a letter, number or underscore."
  }
}

# The subnet's address range(s), e.g. ["10.10.0.0/22"].
# Must fit inside the VNet's address space and not overlap other subnets.
# Azure checks that when the subnet is created.
variable "address_prefixes" {
  description = "List of address ranges for the subnet in CIDR notation, e.g. [\"10.10.0.0/22\"]. Must be inside the virtual network's address space."
  type        = list(string)

  # Rule 1: at least one range is required.
  validation {
    condition     = length(var.address_prefixes) > 0
    error_message = "Provide at least one address range, e.g. [\"10.10.0.0/22\"]."
  }

  # Rule 2: every entry must be a valid network address in CIDR form.
  # Same check as the virtual-network module (see its variables.tf for details).
  validation {
    condition = alltrue([
      for cidr in var.address_prefixes : try(cidrsubnet(cidr, 0, 0) == cidr, false)
    ])
    error_message = "Each address range must be a valid network address in CIDR notation, e.g. \"10.10.0.0/22\" (not \"10.10.1.0/22\" or \"10.10.0.0\")."
  }
}

# Optional service endpoints, e.g. ["Microsoft.Storage", "Microsoft.ContainerRegistry"].
# A service endpoint lets resources in this subnet reach that Azure service
# over Azure's own network, so the service can be locked to this subnet only.
variable "service_endpoints" {
  description = "Optional list of service endpoints to enable on the subnet, e.g. [\"Microsoft.Storage\"]. Empty means none."
  type        = list(string)
  default     = []

  validation {
    # Every Azure service endpoint name starts with "Microsoft." followed by
    # the service, e.g. Microsoft.Storage or Microsoft.ContainerRegistry.
    # We check the format rather than a fixed list, because Azure adds services.
    condition     = alltrue([for se in var.service_endpoints : can(regex("^Microsoft\\.[A-Za-z]+(\\.[A-Za-z]+)?$", se))])
    error_message = "Each service endpoint must look like \"Microsoft.<Service>\", e.g. \"Microsoft.Storage\" or \"Microsoft.ContainerRegistry\"."
  }
}
