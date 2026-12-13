# -----------------------------------------------------------------------------
# Unit tests for the container-registry module. Run with:  terraform test
#
# A mock provider stands in for Azure: no login is needed and nothing is
# created. These tests check OUR logic: secure defaults, validation, the
# Premium precondition, tags and outputs.
# -----------------------------------------------------------------------------

mock_provider "azurerm" {
  mock_resource "azurerm_container_registry" {
    defaults = {
      id           = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.ContainerRegistry/registries/acrtest001"
      login_server = "acrtest001.azurecr.io"
    }
  }
}

variables {
  name                = "acrtest001"
  resource_group_name = "rg-test"
  location            = "eastus2"
}

# --- Things that should WORK -------------------------------------------------

run "secure_and_cheap_defaults" {
  command = plan

  assert {
    condition     = azurerm_container_registry.this.admin_enabled == false
    error_message = "The admin account (shared password) must always be off."
  }

  assert {
    condition     = azurerm_container_registry.this.anonymous_pull_enabled == false
    error_message = "Anonymous pulls must always be off."
  }

  assert {
    condition     = azurerm_container_registry.this.sku == "Basic"
    error_message = "The default tier should be the cheapest: Basic."
  }

  assert {
    condition     = azurerm_container_registry.this.tags == tomap({ managed_by = "terraform" })
    error_message = "With no tags, only managed_by = terraform should be set."
  }
}

run "merges_caller_tags" {
  command = plan

  variables {
    tags = { environment = "dev" }
  }

  assert {
    condition     = azurerm_container_registry.this.tags == tomap({ managed_by = "terraform", environment = "dev" })
    error_message = "Caller tags should be merged with managed_by = terraform."
  }
}

run "accepts_premium_without_public_access" {
  command = plan

  variables {
    sku                           = "Premium"
    public_network_access_enabled = false
  }

  assert {
    condition     = azurerm_container_registry.this.public_network_access_enabled == false
    error_message = "Premium registries can turn off public access."
  }
}

# --- Things that should FAIL -------------------------------------------------

run "rejects_name_with_hyphen" {
  command = plan

  variables {
    name = "acr-test-001"
  }

  expect_failures = [var.name]
}

run "rejects_name_too_short" {
  command = plan

  variables {
    name = "acr1" # 4 characters
  }

  expect_failures = [var.name]
}

run "rejects_name_too_long" {
  command = plan

  variables {
    name = "acr012345678901234567890123456789012345678901234567" # 51 characters
  }

  expect_failures = [var.name]
}

run "rejects_lowercase_sku" {
  command = plan

  variables {
    sku = "basic"
  }

  expect_failures = [var.sku]
}

run "rejects_private_access_on_basic" {
  command = plan

  variables {
    public_network_access_enabled = false
  }

  expect_failures = [azurerm_container_registry.this]
}

run "rejects_bad_location" {
  command = plan

  variables {
    location = "East US 2"
  }

  expect_failures = [var.location]
}

# --- Outputs -----------------------------------------------------------------

run "outputs" {
  command = apply

  assert {
    condition     = output.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.ContainerRegistry/registries/acrtest001"
    error_message = "The id output should be the registry's resource ID."
  }

  assert {
    condition     = output.login_server == "acrtest001.azurecr.io" && output.name == "acrtest001"
    error_message = "The login_server and name outputs should be correct."
  }
}
