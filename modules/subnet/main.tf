# -----------------------------------------------------------------------------
# main.tf: what this module creates.
#
# Note: subnets don't support tags in Azure, so unlike the other modules
# there is no "tags" variable or locals block here.
# -----------------------------------------------------------------------------

resource "azurerm_subnet" "this" {
  name                 = var.name
  resource_group_name  = var.resource_group_name  # Must be the VNet's resource group
  virtual_network_name = var.virtual_network_name # The VNet this subnet is carved out of
  address_prefixes     = var.address_prefixes     # The subnet's range, inside the VNet's range
  service_endpoints    = var.service_endpoints    # Empty list = no service endpoints

  # NSGs and route tables are intentionally NOT attached here.
  # They are attached by the subnet-nsg-association and
  # subnet-route-table-association modules, so each piece can be
  # created, changed and removed on its own.
}
