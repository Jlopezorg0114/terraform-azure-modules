# -----------------------------------------------------------------------------
# Unit tests for the resource-group module. Run with:  terraform test
#
# A mock provider stands in for Azure: no login is needed and nothing is
# created. These tests check OUR logic (validation, tags, outputs), not
# whether Azure accepts the resource. That's proven by the dev deployment.
# -----------------------------------------------------------------------------

# Replace the real azurerm provider with a fake one for every test below.
mock_provider "azurerm" {}

# Default inputs shared by every test. Each "run" can override some of them.
variables {
  name     = "rg-test"
  location = "eastus2"
}

# --- Things that should WORK -------------------------------------------------

# Valid inputs produce a resource group with exactly those values.
run "valid_inputs" {
  command = plan # Only plan: enough to check values that come from inputs

  assert {
    condition     = azurerm_resource_group.this.name == "rg-test"
    error_message = "The resource group name should come from var.name."
  }

  assert {
    condition     = azurerm_resource_group.this.location == "eastus2"
    error_message = "The location should come from var.location."
  }

  # With no tags passed, the module still adds managed_by = terraform.
  assert {
    condition     = azurerm_resource_group.this.tags == tomap({ managed_by = "terraform" })
    error_message = "With no tags, only managed_by = terraform should be set."
  }
}

# The caller's tags are kept AND managed_by is added.
run "merges_caller_tags" {
  command = plan

  variables {
    tags = { environment = "dev" }
  }

  assert {
    condition     = azurerm_resource_group.this.tags == tomap({ managed_by = "terraform", environment = "dev" })
    error_message = "Caller tags should be merged with managed_by = terraform."
  }
}

# Outputs are wired to the resource. "apply" against the mock provider
# fills in computed values like the id with fake data, so we can check them.
run "outputs" {
  command = apply # Safe: the mock provider creates nothing real

  assert {
    condition     = output.name == "rg-test" && output.location == "eastus2"
    error_message = "The name and location outputs should match the inputs."
  }

  assert {
    condition     = output.id == azurerm_resource_group.this.id
    error_message = "The id output should be the resource group's id."
  }
}

# --- Things that should be REJECTED by validation ---------------------------
# expect_failures means: this run PASSES only if that variable's validation fails.

run "rejects_name_ending_with_period" {
  command = plan

  variables {
    name = "rg-test."
  }

  expect_failures = [var.name]
}

run "rejects_name_longer_than_90_characters" {
  command = plan

  variables {
    name = format("%091d", 0) # 91 zeros: valid characters, but one too many
  }

  expect_failures = [var.name]
}

run "rejects_name_with_invalid_characters" {
  command = plan

  variables {
    name = "rg test!" # Space and ! are not allowed
  }

  expect_failures = [var.name]
}

run "rejects_display_name_location" {
  command = plan

  variables {
    location = "East US 2" # Must be the short form, eastus2
  }

  expect_failures = [var.location]
}
