# -----------------------------------------------------------------------------
# Unit tests for the virtual-network module. Run with:  terraform test
#
# A mock provider stands in for Azure: no login is needed and nothing is
# created. These tests check OUR logic (validation, tags, outputs), not
# whether Azure accepts the resource. That's proven by the dev deployment.
# -----------------------------------------------------------------------------

mock_provider "azurerm" {}

# Default inputs shared by every test. Each "run" can override some of them.
variables {
  name                = "vnet-test"
  resource_group_name = "rg-test"
  location            = "eastus2"
  address_space       = ["10.10.0.0/16"]
}

# --- Things that should WORK -------------------------------------------------

run "valid_inputs" {
  command = plan

  assert {
    condition     = azurerm_virtual_network.this.name == "vnet-test"
    error_message = "The VNet name should come from var.name."
  }

  assert {
    condition     = azurerm_virtual_network.this.resource_group_name == "rg-test"
    error_message = "The VNet should be created in var.resource_group_name."
  }

  # address_space is stored by Azure as a set (no order), so compare as sets.
  assert {
    condition     = azurerm_virtual_network.this.address_space == toset(["10.10.0.0/16"])
    error_message = "The address space should come from var.address_space."
  }

  # No dns_servers passed: the list is empty, meaning Azure-provided DNS.
  assert {
    condition     = length(azurerm_virtual_network.this.dns_servers) == 0
    error_message = "With no dns_servers, the VNet should use Azure-provided DNS."
  }

  assert {
    condition     = azurerm_virtual_network.this.tags == tomap({ managed_by = "terraform" })
    error_message = "With no tags, only managed_by = terraform should be set."
  }
}

# A VNet can have more than one address range.
run "accepts_multiple_address_ranges" {
  command = plan

  variables {
    address_space = ["10.10.0.0/16", "10.11.0.0/16"]
  }

  assert {
    condition     = length(azurerm_virtual_network.this.address_space) == 2
    error_message = "Both address ranges should be set."
  }
}

# Custom DNS servers are passed through.
run "accepts_custom_dns_servers" {
  command = plan

  variables {
    dns_servers = ["10.10.0.4", "10.10.0.5"]
  }

  assert {
    condition     = azurerm_virtual_network.this.dns_servers == tolist(["10.10.0.4", "10.10.0.5"])
    error_message = "Custom DNS servers should be set in order."
  }
}

# Outputs are wired to the resource (apply against the mock: nothing real).
run "outputs" {
  command = apply

  assert {
    condition     = output.name == "vnet-test" && output.resource_group_name == "rg-test"
    error_message = "The name and resource_group_name outputs should match the inputs."
  }

  assert {
    condition     = output.id == azurerm_virtual_network.this.id
    error_message = "The id output should be the VNet's id."
  }

  assert {
    condition     = output.address_space == toset(["10.10.0.0/16"])
    error_message = "The address_space output should match the input."
  }
}

# --- Things that should be REJECTED by validation ---------------------------

run "rejects_name_starting_with_hyphen" {
  command = plan

  variables {
    name = "-vnet"
  }

  expect_failures = [var.name]
}

run "rejects_one_character_name" {
  command = plan

  variables {
    name = "v" # Minimum is 2 characters
  }

  expect_failures = [var.name]
}

run "rejects_name_longer_than_64_characters" {
  command = plan

  variables {
    name = format("%065d", 0) # 65 zeros: valid characters, but one too many
  }

  expect_failures = [var.name]
}

run "rejects_empty_address_space" {
  command = plan

  variables {
    address_space = []
  }

  expect_failures = [var.address_space]
}

run "rejects_address_not_at_start_of_range" {
  command = plan

  variables {
    address_space = ["10.10.5.0/16"] # A /16 must start at 10.10.0.0
  }

  expect_failures = [var.address_space]
}

run "rejects_address_without_prefix" {
  command = plan

  variables {
    address_space = ["10.10.0.0"] # Missing the /16
  }

  expect_failures = [var.address_space]
}

run "rejects_invalid_dns_server" {
  command = plan

  variables {
    dns_servers = ["10.10.0.300"] # 300 is not a valid number in an IP address
  }

  expect_failures = [var.dns_servers]
}

run "rejects_invalid_resource_group_name" {
  command = plan

  variables {
    resource_group_name = "rg-test." # Resource group names can't end with a period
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
