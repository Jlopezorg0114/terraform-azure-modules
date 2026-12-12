# -----------------------------------------------------------------------------
# variables.tf: the inputs the caller must fill in.
# No environment-specific defaults. dev and prod pass their own values.
# -----------------------------------------------------------------------------

# The route's name, e.g. "default-to-internet".
variable "name" {
  description = "Name of the route. 1-80 characters: letters, numbers, periods, underscores and hyphens. Must start with a letter or number and end with a letter, number or underscore."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9]([a-zA-Z0-9._-]{0,78}[a-zA-Z0-9_])?$", var.name))
    error_message = "The name must be 1-80 characters, use only letters, numbers, periods, underscores or hyphens, start with a letter or number, and end with a letter, number or underscore."
  }
}

# The route table to add this route to. In terraform-azure-live this comes
# from the route-table module's "name" output.
variable "route_table_name" {
  description = "Name of the existing route table to add the route to."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9]([a-zA-Z0-9._-]{0,78}[a-zA-Z0-9_])?$", var.route_table_name))
    error_message = "The route table name must be 1-80 characters, use only letters, numbers, periods, underscores or hyphens, start with a letter or number, and end with a letter, number or underscore."
  }
}

# The route table's resource group. In terraform-azure-live this comes from
# the route-table module's "resource_group_name" output.
variable "resource_group_name" {
  description = "Name of the resource group that contains the route table."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9._()-]{0,89}[a-zA-Z0-9_()-]$", var.resource_group_name))
    error_message = "The resource group name must be 1-90 characters, use only letters, numbers, periods, underscores, hyphens or parentheses, and must not end with a period."
  }
}

# The destination this route applies to.
variable "address_prefix" {
  description = "Destination of the route: a CIDR range (e.g. \"0.0.0.0/0\" for everywhere, \"10.20.0.0/16\") or an Azure service tag (e.g. \"AzureContainerRegistry\")."
  type        = string

  validation {
    condition = (
      try(cidrsubnet(var.address_prefix, 0, 0) == var.address_prefix, false) ||  # A CIDR range starting at its network address
      can(regex("^[A-Za-z][A-Za-z0-9]*(\\.[A-Za-z0-9]+)?$", var.address_prefix)) # A service tag, optionally with a region
    )
    error_message = "The address prefix must be a CIDR range starting at its network address (e.g. \"0.0.0.0/0\", \"10.20.0.0/16\") or an Azure service tag (e.g. \"AzureContainerRegistry\")."
  }
}

# Where matching traffic is sent.
variable "next_hop_type" {
  description = "Where to send matching traffic: \"Internet\", \"VnetLocal\", \"VirtualAppliance\" (requires next_hop_in_ip_address), \"VirtualNetworkGateway\" or \"None\" (drop the traffic)."
  type        = string

  validation {
    # Case-sensitive, like the Azure API.
    condition     = contains(["Internet", "VnetLocal", "VirtualAppliance", "VirtualNetworkGateway", "None"], var.next_hop_type)
    error_message = "The next hop type must be exactly one of \"Internet\", \"VnetLocal\", \"VirtualAppliance\", \"VirtualNetworkGateway\" or \"None\"."
  }
}

# The IP address of the appliance (e.g. a firewall) to send traffic to.
# Only used when next_hop_type is "VirtualAppliance". The rule linking these
# two inputs is checked by a precondition in main.tf.
variable "next_hop_in_ip_address" {
  description = "IPv4 address of the virtual appliance (e.g. a firewall). Required when next_hop_type is \"VirtualAppliance\", and must be null otherwise."
  type        = string
  default     = null

  validation {
    # null is allowed; anything else must be a valid IPv4 address.
    condition     = var.next_hop_in_ip_address == null || can(cidrnetmask("${var.next_hop_in_ip_address}/32"))
    error_message = "The next hop IP address must be a valid IPv4 address, e.g. \"10.10.10.4\"."
  }
}
