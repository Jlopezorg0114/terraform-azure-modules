# -----------------------------------------------------------------------------
# versions.tf: what this module needs in order to run.
#
# This module has NO "provider" block (no subscription, no login details).
# The caller (Terragrunt in terraform-azure-live) configures the provider,
# so the same module can deploy to dev, prod or any subscription.
# -----------------------------------------------------------------------------

terraform {
  # Oldest Terraform version this module supports.
  # 1.5 or newer is required for the syntax used in this repo.
  required_version = ">= 1.5"

  required_providers {
    # "azurerm" is the plugin Terraform uses to talk to Azure.
    azurerm = {
      source = "hashicorp/azurerm" # Where to download it from (the Terraform Registry)

      # "~> 4.0" allows any 4.x version (4.0, 4.1, 4.50...) but never 5.0.
      # A major version (5.0) can contain breaking changes, so we opt in to it
      # on purpose later, by releasing a new version of this module.
      version = "~> 4.0"
    }
  }
}
