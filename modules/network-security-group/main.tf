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

resource "azurerm_network_security_group" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = local.tags

  # Security rules are intentionally NOT defined here.
  # They are created by the separate "network-security-rule" module.
  # If rules were defined both inline here and as separate resources,
  # Terraform would keep removing one set to match the other on every apply.
  #
  # Azure always adds its own default rules (priority 65000+), e.g.
  # "deny all inbound traffic from the internet". Our rules sit above them.
}
