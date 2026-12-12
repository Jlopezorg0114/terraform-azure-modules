# -----------------------------------------------------------------------------
# Unit tests for the subnet module. Run with:  terraform test
#
# A mock provider stands in for Azure: no login is needed and nothing is
# created. These tests check OUR logic (validation and outputs), not whether
# Azure accepts the subnet. That's proven by the dev deployment.
# -----------------------------------------------------------------------------

mock_provider "azurerm" {}

# Default inputs shared by every test. Each "run" can override some of them.
variables {
  name                 = "snet-aks"
  resource_group_name  = "rg-test"
  virtual_network_name = "vnet-test"
  address_prefixes     = ["10.10.0.0/22"]
}

# --- Things that should WORK -------------------------------------------------

run "valid_inputs" {
  command = plan

  assert {
    condition     = azurerm_subnet.this.name == "snet-aks"
    error_message = "The subnet name should come from var.name."
  }

  assert {
    condition     = azurerm_subnet.this.virtual_network_name == "vnet-test"
    error_message = "The subnet should be created in var.virtual_network_name."
  }

  assert {
    condition     = azurerm_subnet.this.resource_group_name == "rg-test"
    error_message = "The subnet should use var.resource_group_name."
  }

  assert {
    condition     = azurerm_subnet.this.address_prefixes == tolist(["10.10.0.0/22"])
    error_message = "The address prefixes should come from var.address_prefixes."
  }

  # No service endpoints passed: none should be enabled.
  assert {
    condition     = length(azurerm_subnet.this.service_endpoints) == 0
    error_message = "With no service_endpoints, none should be enabled."
  }
}

# A one-character name is allowed for subnets (unlike VNets).
run "accepts_one_character_name" {
  command = plan

  variables {
    name = "a"
  }

  assert {
    condition     = azurerm_subnet.this.name == "a"
    error_message = "A one-character subnet name should be accepted."
  }
}

# Service endpoints are passed through. Azure stores them as a set (no order).
run "accepts_service_endpoints" {
  command = plan

  variables {
    service_endpoints = ["Microsoft.Storage", "Microsoft.ContainerRegistry"]
  }

  assert {
    condition     = azurerm_subnet.this.service_endpoints == toset(["Microsoft.Storage", "Microsoft.ContainerRegistry"])
    error_message = "Service endpoints should come from var.service_endpoints."
  }
}

# Outputs are wired to the resource (apply against the mock: nothing real).
run "outputs" {
  command = apply

  assert {
    condition     = output.id == azurerm_subnet.this.id
    error_message = "The id output should be the subnet's id."
  }

  assert {
    condition     = output.name == "snet-aks"
    error_message = "The name output should match the input."
  }

  assert {
    condition     = output.address_prefixes == tolist(["10.10.0.0/22"])
    error_message = "The address_prefixes output should match the input."
  }
}

# --- Things that should be REJECTED by validation ---------------------------

run "rejects_name_ending_with_hyphen" {
  command = plan

  variables {
    name = "snet-aks-"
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

run "rejects_invalid_virtual_network_name" {
  command = plan

  variables {
    virtual_network_name = "-vnet"
  }

  expect_failures = [var.virtual_network_name]
}

run "rejects_invalid_resource_group_name" {
  command = plan

  variables {
    resource_group_name = "rg-test."
  }

  expect_failures = [var.resource_group_name]
}

run "rejects_empty_address_prefixes" {
  command = plan

  variables {
    address_prefixes = []
  }

  expect_failures = [var.address_prefixes]
}

run "rejects_address_not_at_start_of_range" {
  command = plan

  variables {
    address_prefixes = ["10.10.1.0/22"] # A /22 must start at a multiple of 4 (10.10.0.0, 10.10.4.0...)
  }

  expect_failures = [var.address_prefixes]
}

run "rejects_address_without_prefix" {
  command = plan

  variables {
    address_prefixes = ["10.10.0.0"]
  }

  expect_failures = [var.address_prefixes]
}

run "rejects_invalid_service_endpoint" {
  command = plan

  variables {
    service_endpoints = ["Storage"] # Must be "Microsoft.Storage"
  }

  expect_failures = [var.service_endpoints]
}
