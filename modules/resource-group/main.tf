# -----------------------------------------------------------------------------
# main.tf: what this module creates.
# -----------------------------------------------------------------------------

# Locals are values computed inside the module. Callers can't set them.
locals {
  # Combine a standard tag with the caller's tags.
  # merge() works left to right, so if the caller also passes "managed_by",
  # their value wins. Everything this module creates is labelled, so in the
  # Azure Portal you can tell it was created by Terraform, not by hand.
  tags = merge(
    { managed_by = "terraform" },
    var.tags
  )
}

# The resource itself.
#   "azurerm_resource_group" = the TYPE of thing to create (from the azurerm provider)
#   "this"                   = the name Terraform uses for it inside this module.
#                              "this" is a common convention when a module
#                              creates one main resource.
resource "azurerm_resource_group" "this" {
  name     = var.name     # From variables.tf
  location = var.location # From variables.tf
  tags     = local.tags   # From the locals block above
}
