# -----------------------------------------------------------------------------
# versions.tf: what this module needs in order to run.
# Same as every module in this repo: no provider block, the caller sets it.
# -----------------------------------------------------------------------------

terraform {
  required_version = ">= 1.5" # Oldest Terraform version this module supports

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm" # The plugin Terraform uses to talk to Azure
      version = "~> 4.0"            # Any 4.x version, never 5.0 (breaking changes)
    }
  }
}
