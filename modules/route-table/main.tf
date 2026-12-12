# -----------------------------------------------------------------------------
# main.tf: what this module creates.
# -----------------------------------------------------------------------------

locals {
  # Same tagging rule as every module: always mark resources as Terraform-managed.
  tags = merge(
    { managed_by = "terraform" },
    var.tags
  )
}

resource "azurerm_route_table" "this" {
  name                          = var.name
  resource_group_name           = var.resource_group_name
  location                      = var.location
  bgp_route_propagation_enabled = var.bgp_route_propagation_enabled
  tags                          = local.tags

  # Routes are intentionally NOT defined here.
  # They are created by the separate "route" module. If routes were defined
  # both inline here and as separate resources, Terraform would keep
  # removing one set to match the other on every apply.
  #
  # Azure's built-in system routes (VNet traffic stays local, everything else
  # goes to the internet) always apply. Our routes override or add to them.
}
