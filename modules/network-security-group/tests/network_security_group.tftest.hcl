# -----------------------------------------------------------------------------
# Unit tests for the network-security-group module. Run with:  terraform test
#
# A mock provider stands in for Azure: no login is needed and nothing is
# created. These tests check OUR logic (validation, tags, outputs), not
# whether Azure accepts the NSG. That's proven by the dev deployment.
# -----------------------------------------------------------------------------

mock_provider "azurerm" {}

# Default inputs shared by every test. Each "run" can override some of them.
variables {
  name                = "nsg-test"
  resource_group_name = "rg-test"
  location            = "eastus2"
}

# --- Things that should WORK -------------------------------------------------

run "valid_inputs" {
  command = plan

  assert {
    condition     = azurerm_network_security_group.this.name == "nsg-test"
    error_message = "The NSG name should come from var.name."
  }

  assert {
    condition     = azurerm_network_security_group.this.resource_group_name == "rg-test"
    error_message = "The NSG should be created in var.resource_group_name."
  }

  assert {
    condition     = azurerm_network_security_group.this.location == "eastus2"
    error_message = "The location should come from var.location."
  }

  assert {
    condition     = azurerm_network_security_group.this.tags == tomap({ managed_by = "terraform" })
    error_message = "With no tags, only managed_by = terraform should be set."
  }
}

run "merges_caller_tags" {
  command = plan

  variables {
    tags = { environment = "dev" }
  }

  assert {
    condition     = azurerm_network_security_group.this.tags == tomap({ managed_by = "terraform", environment = "dev" })
    error_message = "Caller tags should be merged with managed_by = terraform."
  }
}

# Outputs are wired to the resource (apply against the mock: nothing real).
run "outputs" {
  command = apply

  assert {
    condition     = output.id == azurerm_network_security_group.this.id
    error_message = "The id output should be the NSG's id."
  }

  assert {
    condition     = output.name == "nsg-test" && output.resource_group_name == "rg-test"
    error_message = "The name and resource_group_name outputs should match the inputs."
  }

  assert {
    condition     = output.location == "eastus2"
    error_message = "The location output should match the input."
  }
}

# --- Things that should be REJECTED by validation ---------------------------

run "rejects_name_starting_with_period" {
  command = plan

  variables {
    name = ".nsg"
  }

  expect_failures = [var.name]
}

run "rejects_name_ending_with_hyphen" {
  command = plan

  variables {
    name = "nsg-test-"
  }

  expect_failures = [var.name]
}

run "rejects_name_longer_than_80_characters" {
  command = plan

  variables {
    name = format("%081d", 0) # 81 zeros: valid characters, but one too many
  }

  expect_failures = [var.name]
}

run "rejects_invalid_resource_group_name" {
  command = plan

  variables {
    resource_group_name = "rg-test."
  }

  expect_failures = [var.resource_group_name]
}

run "rejects_display_name_location" {
  command = plan

  variables {
    location = "East US 2"
  }

  expect_failures = [var.location]
}
