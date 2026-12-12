# -----------------------------------------------------------------------------
# variables.tf: the inputs the caller must fill in.
#
# A typo in a firewall rule is a security problem, so validation here is
# strict. Addresses and destination ports have NO defaults: the caller must
# state them on purpose, so nothing is opened to everyone by accident.
# -----------------------------------------------------------------------------

# The rule's name, e.g. "allow-https-inbound".
variable "name" {
  description = "Name of the security rule. 1-80 characters: letters, numbers, periods, underscores and hyphens. Must start with a letter or number and end with a letter, number or underscore."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9]([a-zA-Z0-9._-]{0,78}[a-zA-Z0-9_])?$", var.name))
    error_message = "The name must be 1-80 characters, use only letters, numbers, periods, underscores or hyphens, start with a letter or number, and end with a letter, number or underscore."
  }
}

# The NSG to add this rule to. In terraform-azure-live this comes from the
# network-security-group module's "name" output.
variable "network_security_group_name" {
  description = "Name of the existing network security group to add the rule to."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9]([a-zA-Z0-9._-]{0,78}[a-zA-Z0-9_])?$", var.network_security_group_name))
    error_message = "The network security group name must be 1-80 characters, use only letters, numbers, periods, underscores or hyphens, start with a letter or number, and end with a letter, number or underscore."
  }
}

# The NSG's resource group. In terraform-azure-live this comes from the
# network-security-group module's "resource_group_name" output.
variable "resource_group_name" {
  description = "Name of the resource group that contains the network security group."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9._()-]{0,89}[a-zA-Z0-9_()-]$", var.resource_group_name))
    error_message = "The resource group name must be 1-90 characters, use only letters, numbers, periods, underscores, hyphens or parentheses, and must not end with a period."
  }
}

# Order of evaluation: lower numbers are checked first, and the first match wins.
variable "priority" {
  description = "Rule priority, a whole number from 100 to 4096. Lower numbers are evaluated first. Must be unique per direction within the NSG."
  type        = number

  validation {
    # floor(x) == x means "x is a whole number" (150.5 is rejected).
    condition     = var.priority >= 100 && var.priority <= 4096 && floor(var.priority) == var.priority
    error_message = "The priority must be a whole number from 100 to 4096."
  }
}

# Traffic coming in to the subnet, or going out of it.
variable "direction" {
  description = "Direction of traffic: \"Inbound\" or \"Outbound\"."
  type        = string

  validation {
    # contains() is case-sensitive, and so is the Azure API: "inbound" is rejected.
    condition     = contains(["Inbound", "Outbound"], var.direction)
    error_message = "The direction must be exactly \"Inbound\" or \"Outbound\"."
  }
}

# What to do with matching traffic.
variable "access" {
  description = "Whether matching traffic is allowed or denied: \"Allow\" or \"Deny\"."
  type        = string

  validation {
    condition     = contains(["Allow", "Deny"], var.access)
    error_message = "The access must be exactly \"Allow\" or \"Deny\"."
  }
}

# The kind of traffic. "*" means any protocol.
variable "protocol" {
  description = "Network protocol: \"Tcp\", \"Udp\", \"Icmp\", \"Esp\", \"Ah\" or \"*\" (any)."
  type        = string

  validation {
    condition     = contains(["Tcp", "Udp", "Icmp", "Esp", "Ah", "*"], var.protocol)
    error_message = "The protocol must be exactly one of \"Tcp\", \"Udp\", \"Icmp\", \"Esp\", \"Ah\" or \"*\"."
  }
}

# --- Ports -------------------------------------------------------------------
# Each entry is "*" (any port), a single port like "443", or a range like "8000-8080".

variable "source_port_ranges" {
  description = "Source ports: \"*\", a port (\"443\") or a range (\"8000-8080\"). Defaults to [\"*\"], because the sender's port is normally random."
  type        = list(string)
  default     = ["*"]

  # Rule 1: at least one entry.
  validation {
    condition     = length(var.source_port_ranges) > 0
    error_message = "Provide at least one source port, e.g. [\"*\"]."
  }

  # Rule 2: every entry is "*", a port 0-65535, or a low-high range.
  # try(..., 99999) turns "not a number" into a value that fails the check,
  # instead of an error.
  validation {
    condition = alltrue([
      for p in var.source_port_ranges :
      p == "*" ||
      (can(regex("^[0-9]{1,5}$", p)) && try(tonumber(p), 99999) <= 65535) ||
      (can(regex("^[0-9]{1,5}-[0-9]{1,5}$", p)) && try(tonumber(split("-", p)[0]) <= tonumber(split("-", p)[1]) && tonumber(split("-", p)[1]) <= 65535, false))
    ])
    error_message = "Each source port must be \"*\", a port from 0 to 65535 (e.g. \"443\") or a range with the low port first (e.g. \"8000-8080\")."
  }

  # Rule 3: "*" already means every port, so it can't be combined with others.
  validation {
    condition     = length(var.source_port_ranges) == 1 || !contains(var.source_port_ranges, "*")
    error_message = "\"*\" means any port, so it must be the only entry."
  }
}

variable "destination_port_ranges" {
  description = "Destination ports: \"*\", a port (\"443\") or a range (\"8000-8080\"). No default: state the ports on purpose."
  type        = list(string)

  validation {
    condition     = length(var.destination_port_ranges) > 0
    error_message = "Provide at least one destination port, e.g. [\"443\"]."
  }

  validation {
    condition = alltrue([
      for p in var.destination_port_ranges :
      p == "*" ||
      (can(regex("^[0-9]{1,5}$", p)) && try(tonumber(p), 99999) <= 65535) ||
      (can(regex("^[0-9]{1,5}-[0-9]{1,5}$", p)) && try(tonumber(split("-", p)[0]) <= tonumber(split("-", p)[1]) && tonumber(split("-", p)[1]) <= 65535, false))
    ])
    error_message = "Each destination port must be \"*\", a port from 0 to 65535 (e.g. \"443\") or a range with the low port first (e.g. \"8000-8080\")."
  }

  validation {
    condition     = length(var.destination_port_ranges) == 1 || !contains(var.destination_port_ranges, "*")
    error_message = "\"*\" means any port, so it must be the only entry."
  }
}

# --- Addresses ---------------------------------------------------------------
# Each entry is one of:
#   "*"                 any address
#   "10.10.0.4"         a single IPv4 address
#   "10.10.0.0/22"      an address range (CIDR)
#   "Internet"          an Azure service tag (VirtualNetwork, AzureLoadBalancer, Storage.EastUS2...)
# "*" and service tags must be the ONLY entry. Lists of several values may
# contain only IP addresses and ranges.

variable "source_address_prefixes" {
  description = "Source addresses: \"*\", an IPv4 address, a CIDR range or one Azure service tag (e.g. \"Internet\"). No default: state the source on purpose."
  type        = list(string)

  validation {
    condition     = length(var.source_address_prefixes) > 0
    error_message = "Provide at least one source address, e.g. [\"Internet\"] or [\"10.10.0.0/16\"]."
  }

  validation {
    condition = alltrue([
      for a in var.source_address_prefixes :
      a == "*" ||
      can(cidrnetmask("${a}/32")) ||                            # A single IPv4 address
      try(cidrsubnet(a, 0, 0) == a, false) ||                   # A CIDR range starting at its network address
      can(regex("^[A-Za-z][A-Za-z0-9]*(\\.[A-Za-z0-9]+)?$", a)) # A service tag, optionally with a region
    ])
    error_message = "Each source address must be \"*\", an IPv4 address (\"10.10.0.4\"), a CIDR range (\"10.10.0.0/16\") or an Azure service tag (\"Internet\", \"VirtualNetwork\")."
  }

  validation {
    # If there's more than one entry, all of them must be IPs or CIDR ranges.
    condition = length(var.source_address_prefixes) == 1 || alltrue([
      for a in var.source_address_prefixes : can(cidrnetmask("${a}/32")) || try(cidrsubnet(a, 0, 0) == a, false)
    ])
    error_message = "\"*\" and service tags must be the only entry. Lists of several sources may contain only IP addresses and CIDR ranges."
  }
}

variable "destination_address_prefixes" {
  description = "Destination addresses: \"*\", an IPv4 address, a CIDR range or one Azure service tag (e.g. \"VirtualNetwork\"). No default: state the destination on purpose."
  type        = list(string)

  validation {
    condition     = length(var.destination_address_prefixes) > 0
    error_message = "Provide at least one destination address, e.g. [\"10.10.0.0/22\"]."
  }

  validation {
    condition = alltrue([
      for a in var.destination_address_prefixes :
      a == "*" ||
      can(cidrnetmask("${a}/32")) ||
      try(cidrsubnet(a, 0, 0) == a, false) ||
      can(regex("^[A-Za-z][A-Za-z0-9]*(\\.[A-Za-z0-9]+)?$", a))
    ])
    error_message = "Each destination address must be \"*\", an IPv4 address (\"10.10.0.4\"), a CIDR range (\"10.10.0.0/22\") or an Azure service tag (\"VirtualNetwork\")."
  }

  validation {
    condition = length(var.destination_address_prefixes) == 1 || alltrue([
      for a in var.destination_address_prefixes : can(cidrnetmask("${a}/32")) || try(cidrsubnet(a, 0, 0) == a, false)
    ])
    error_message = "\"*\" and service tags must be the only entry. Lists of several destinations may contain only IP addresses and CIDR ranges."
  }
}

# Optional explanation of why the rule exists, shown in the Azure Portal.
variable "description" {
  description = "Optional description of the rule (why it exists). Maximum 140 characters."
  type        = string
  default     = null

  validation {
    # try(..., true): when description is null, length() would error, so treat that as valid.
    condition     = try(length(var.description) <= 140, true)
    error_message = "The description must be 140 characters or fewer."
  }
}
