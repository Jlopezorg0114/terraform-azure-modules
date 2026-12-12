# -----------------------------------------------------------------------------
# main.tf: what this module creates.
# -----------------------------------------------------------------------------

# Azure has TWO settings for each port and address field: one for a single
# value (e.g. destination_port_range = "443") and one for several values
# (destination_port_ranges = ["80", "443"]). Only one of each pair may be set.
#
# The caller always passes a list. These locals decide which setting to use:
#   - exactly one entry  -> the single-value setting, the list one is null
#   - several entries    -> the list setting, the single one is null
# (null means "leave this setting out".)
locals {
  source_port_range  = length(var.source_port_ranges) == 1 ? var.source_port_ranges[0] : null
  source_port_ranges = length(var.source_port_ranges) > 1 ? var.source_port_ranges : null

  destination_port_range  = length(var.destination_port_ranges) == 1 ? var.destination_port_ranges[0] : null
  destination_port_ranges = length(var.destination_port_ranges) > 1 ? var.destination_port_ranges : null

  source_address_prefix   = length(var.source_address_prefixes) == 1 ? var.source_address_prefixes[0] : null
  source_address_prefixes = length(var.source_address_prefixes) > 1 ? var.source_address_prefixes : null

  destination_address_prefix   = length(var.destination_address_prefixes) == 1 ? var.destination_address_prefixes[0] : null
  destination_address_prefixes = length(var.destination_address_prefixes) > 1 ? var.destination_address_prefixes : null
}

resource "azurerm_network_security_rule" "this" {
  name                        = var.name
  resource_group_name         = var.resource_group_name         # The NSG's resource group
  network_security_group_name = var.network_security_group_name # The NSG this rule belongs to

  priority    = var.priority  # Lower = evaluated first; first match wins
  direction   = var.direction # Inbound or Outbound
  access      = var.access    # Allow or Deny
  protocol    = var.protocol  # Tcp, Udp, Icmp, Esp, Ah or *
  description = var.description

  # Ports: exactly one of each pair is set by the locals above.
  source_port_range       = local.source_port_range
  source_port_ranges      = local.source_port_ranges
  destination_port_range  = local.destination_port_range
  destination_port_ranges = local.destination_port_ranges

  # Addresses: same idea.
  source_address_prefix        = local.source_address_prefix
  source_address_prefixes      = local.source_address_prefixes
  destination_address_prefix   = local.destination_address_prefix
  destination_address_prefixes = local.destination_address_prefixes

  # Security rules don't support tags in Azure.
}
