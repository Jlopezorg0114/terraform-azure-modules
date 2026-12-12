# -----------------------------------------------------------------------------
# main.tf: what this module creates.
#
# An association is the link between a subnet and a route table. Until it
# exists, the route table's custom routes don't apply to any traffic.
# -----------------------------------------------------------------------------

resource "azurerm_subnet_route_table_association" "this" {
  subnet_id      = var.subnet_id      # The subnet whose traffic is routed
  route_table_id = var.route_table_id # The route table whose routes apply to it

  # A subnet can have only ONE route table. Associating a second route table
  # with the same subnet replaces the first one, so each subnet should be
  # associated once.
}
