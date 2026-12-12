# -----------------------------------------------------------------------------
# main.tf: what this module creates.
# -----------------------------------------------------------------------------

resource "azurerm_route" "this" {
  name                   = var.name
  resource_group_name    = var.resource_group_name # The route table's resource group
  route_table_name       = var.route_table_name    # The route table this route belongs to
  address_prefix         = var.address_prefix      # Which destination this route is for
  next_hop_type          = var.next_hop_type       # Where to send it
  next_hop_in_ip_address = var.next_hop_in_ip_address

  lifecycle {
    # A precondition is a rule checked BEFORE Terraform creates or changes the
    # resource. Unlike variable validation, it can look at several inputs at once.
    #
    # Rule: an IP address is given if and only if the next hop is a virtual appliance.
    #   VirtualAppliance + IP      -> OK
    #   VirtualAppliance + no IP   -> error (where would traffic go?)
    #   Internet/etc.    + IP      -> error (the IP would be ignored, which hides mistakes)
    #   Internet/etc.    + no IP   -> OK
    precondition {
      condition     = (var.next_hop_type == "VirtualAppliance") == (var.next_hop_in_ip_address != null)
      error_message = "next_hop_in_ip_address is required when next_hop_type is \"VirtualAppliance\", and must be left out (null) for every other next hop type."
    }
  }

  # Routes don't support tags in Azure.
}
