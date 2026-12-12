# -----------------------------------------------------------------------------
# Unit tests for the route-table module. Run with:  terraform test
#
# A mock provider stands in for Azure: no login is needed and nothing is
# created. These tests check OUR logic (validation, defaults, tags, outputs).
# -----------------------------------------------------------------------------

mock_provider "azurerm" {}

# Default inputs shared by every test. Each "run" can override some of them.
variables {
  name                = "rt-test"
  resource_group_name = "rg-test"
  location            = "eastus2"
}

# --- Things that should WORK -------------------------------------------------

run "valid_inputs" {
  command = plan

  assert {
    condition     = azurerm_route_table.this.name == "rt-test"
    error_message = "The route table name should come from var.name."
  }

  assert {
    condition     = azurerm_route_table.this.resource_group_name == "rg-test"
    error_message = "The route table should be created in var.resource_group_name."
  }

  assert {
    condition     = azurerm_route_table.this.location == "eastus2"
    error_message = "The location should come from var.location."
  }

  # Default: BGP propagation on, matching Azure's default.
  assert {
    condition     = azurerm_route_table.this.bgp_route_propagation_enabled == true
    error_message = "BGP route propagation should default to true."
  }

  assert {
    condition     = azurerm_route_table.this.tags == tomap({ managed_by = "terraform" })
    error_message = "With no tags, only managed_by = terraform should be set."
  }
}

run "can_disable_bgp_route_propagation" {
  command = plan

  variables {
    bgp_route_propagation_enabled = false
  }

  assert {
    condition     = azurerm_route_table.this.bgp_route_propagation_enabled == false
    error_message = "BGP route propagation should follow var.bgp_route_propagation_enabled."
  }
}

run "merges_caller_tags" {
  command = plan

  variables {
    tags = { environment = "dev" }
  }

  assert {
    condition     = azurerm_route_table.this.tags == tomap({ managed_by = "terraform", environment = "dev" })
    error_message = "Caller tags should be merged with managed_by = terraform."
  }
}

# Outputs are wired to the resource (apply against the mock: nothing real).
run "outputs" {
  command = apply

  assert {
    condition     = output.id == azurerm_route_table.this.id
    error_message = "The id output should be the route table's id."
  }

  assert {
    condition     = output.name == "rt-test" && output.resource_group_name == "rg-test"
    error_message = "The name and resource_group_name outputs should match the inputs."
  }

  assert {
    condition     = output.location == "eastus2"
    error_message = "The location output should match the input."
  }
}

# --- Things that should be REJECTED by validation ---------------------------

run "rejects_name_starting_with_hyphen" {
  command = plan
  variables {
    name = "-rt"
  }
  expect_failures = [var.name]
}

run "rejects_name_ending_with_period" {
  command = plan
  variables {
    name = "rt-test."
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
