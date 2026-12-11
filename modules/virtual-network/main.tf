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

resource "azurerm_virtual_network" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name # The VNet lives inside this resource group
  location            = var.location
  address_space       = var.address_space # The private IP range(s) of the whole network
  dns_servers         = var.dns_servers   # Empty list = Azure-provided DNS
  tags                = local.tags

  # Subnets are intentionally NOT defined here.
  # They are created by the separate "subnet" module. If subnets were defined
  # both inline here and as separate resources, Terraform would keep
  # removing one set to match the other on every apply.
}
