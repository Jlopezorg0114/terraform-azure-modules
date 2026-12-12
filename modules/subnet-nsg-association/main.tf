# -----------------------------------------------------------------------------
# main.tf: what this module creates.
#
# An association is the link between a subnet and an NSG. Until it exists,
# the NSG's rules don't apply to anything.
# -----------------------------------------------------------------------------

resource "azurerm_subnet_network_security_group_association" "this" {
  subnet_id                 = var.subnet_id                 # The subnet to protect
  network_security_group_id = var.network_security_group_id # The NSG whose rules apply to it

  # A subnet can have only ONE NSG. Associating a second NSG with the same
  # subnet replaces the first one, so each subnet should be associated once.
}
