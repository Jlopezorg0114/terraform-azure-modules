# -----------------------------------------------------------------------------
# main.tf: what this module creates.
#
# One Azure Container Registry (ACR): a private place to store Docker images.
#   - The app pipeline (GitHub Actions) PUSHES images here.
#   - AKS PULLS images from here to run your app.
#
# Nobody uses a password for that. Access is granted with role assignments:
#   AcrPush -> the GitHub Actions identity
#   AcrPull -> AKS's kubelet identity
# -----------------------------------------------------------------------------

locals {
  tags = merge(
    { managed_by = "terraform" },
    var.tags
  )
}

resource "azurerm_container_registry" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = var.sku

  # --- Fixed security settings (not inputs on purpose) ---

  # The admin account is ONE shared username and password with full push and
  # pull rights. The teacher's brief: "without using registry administrator
  # credentials". Always off.
  admin_enabled = false

  # No anonymous (signed-out) pulls: every pull needs an identity.
  anonymous_pull_enabled = false

  public_network_access_enabled = var.public_network_access_enabled

  tags = local.tags

  lifecycle {
    # Turning off public access only works on Premium. Checks TWO inputs,
    # so it is a precondition.
    precondition {
      condition     = var.public_network_access_enabled || var.sku == "Premium"
      error_message = "public_network_access_enabled = false requires sku = \"Premium\" (Basic and Standard registries are always reachable from public networks)."
    }
  }
}
