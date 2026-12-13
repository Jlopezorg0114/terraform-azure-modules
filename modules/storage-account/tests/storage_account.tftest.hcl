# -----------------------------------------------------------------------------
# Unit tests for the storage-account module. Run with:  terraform test
#
# A mock provider stands in for Azure: no login is needed and nothing is
# created. These tests check OUR logic: secure defaults, validation, the
# Premium precondition, tags and outputs.
# -----------------------------------------------------------------------------

mock_provider "azurerm" {
  mock_resource "azurerm_storage_account" {
    defaults = {
      id                    = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Storage/storageAccounts/sttest001"
      primary_blob_endpoint = "https://sttest001.blob.core.windows.net/"
    }
  }
}

variables {
  name                = "sttest001"
  resource_group_name = "rg-test"
  location            = "eastus2"
}

# --- Things that should WORK -------------------------------------------------

# With only the required inputs, every security setting must be ON.
run "secure_defaults" {
  command = plan

  assert {
    condition     = azurerm_storage_account.this.https_traffic_only_enabled == true && azurerm_storage_account.this.min_tls_version == "TLS1_2"
    error_message = "HTTPS only and TLS 1.2 must always be set."
  }

  assert {
    condition     = azurerm_storage_account.this.allow_nested_items_to_be_public == false
    error_message = "Anonymous public blob access must be off."
  }

  assert {
    condition     = azurerm_storage_account.this.shared_access_key_enabled == false
    error_message = "Shared keys should be off by default."
  }

  assert {
    condition     = azurerm_storage_account.this.network_rules[0].default_action == "Deny"
    error_message = "The firewall should deny by default."
  }

  assert {
    condition     = azurerm_storage_account.this.account_tier == "Standard" && azurerm_storage_account.this.account_replication_type == "LRS"
    error_message = "Defaults should be the cheapest: Standard tier, LRS."
  }

  assert {
    condition     = azurerm_storage_account.this.blob_properties[0].delete_retention_policy[0].days == 7
    error_message = "Soft delete should default to 7 days."
  }

  assert {
    condition     = azurerm_storage_account.this.tags == tomap({ managed_by = "terraform" })
    error_message = "With no tags, only managed_by = terraform should be set."
  }
}

run "merges_caller_tags" {
  command = plan

  variables {
    tags = { environment = "dev" }
  }

  assert {
    condition     = azurerm_storage_account.this.tags == tomap({ managed_by = "terraform", environment = "dev" })
    error_message = "Caller tags should be merged with managed_by = terraform."
  }
}

run "accepts_firewall_rules" {
  command = plan

  variables {
    allowed_ip_ranges  = ["203.0.113.10", "198.51.100.0/24"]
    allowed_subnet_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test/subnets/snet-app"]
  }

  assert {
    condition     = azurerm_storage_account.this.network_rules[0].ip_rules == toset(["203.0.113.10", "198.51.100.0/24"])
    error_message = "Allowed IP ranges should be passed to the firewall."
  }
}

run "accepts_premium_with_zrs" {
  command = plan

  variables {
    account_tier             = "Premium"
    account_replication_type = "ZRS"
  }
}

# --- Things that should FAIL -------------------------------------------------

run "rejects_name_with_hyphen" {
  command = plan

  variables {
    name = "st-test-001"
  }

  expect_failures = [var.name]
}

run "rejects_name_with_capitals" {
  command = plan

  variables {
    name = "StTest001"
  }

  expect_failures = [var.name]
}

run "rejects_name_too_short" {
  command = plan

  variables {
    name = "st"
  }

  expect_failures = [var.name]
}

run "rejects_name_too_long" {
  command = plan

  variables {
    name = "st01234567890123456789012" # 25 characters
  }

  expect_failures = [var.name]
}

run "rejects_unknown_replication_type" {
  command = plan

  variables {
    account_replication_type = "lrs"
  }

  expect_failures = [var.account_replication_type]
}

run "rejects_premium_with_geo_replication" {
  command = plan

  variables {
    account_tier             = "Premium"
    account_replication_type = "GRS"
  }

  expect_failures = [azurerm_storage_account.this]
}

run "rejects_unknown_default_action" {
  command = plan

  variables {
    network_default_action = "deny"
  }

  expect_failures = [var.network_default_action]
}

run "rejects_invalid_ip" {
  command = plan

  variables {
    allowed_ip_ranges = ["300.1.1.1"]
  }

  expect_failures = [var.allowed_ip_ranges]
}

run "rejects_slash_32" {
  command = plan

  variables {
    allowed_ip_ranges = ["203.0.113.10/32"]
  }

  expect_failures = [var.allowed_ip_ranges]
}

run "rejects_subnet_name_instead_of_id" {
  command = plan

  variables {
    allowed_subnet_ids = ["snet-app"]
  }

  expect_failures = [var.allowed_subnet_ids]
}

run "rejects_zero_retention_days" {
  command = plan

  variables {
    soft_delete_retention_days = 0
  }

  expect_failures = [var.soft_delete_retention_days]
}

# --- Outputs -----------------------------------------------------------------

run "outputs" {
  command = apply

  assert {
    condition     = output.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Storage/storageAccounts/sttest001"
    error_message = "The id output should be the storage account's resource ID."
  }

  assert {
    condition     = output.name == "sttest001" && output.primary_blob_endpoint == "https://sttest001.blob.core.windows.net/"
    error_message = "The name and blob endpoint outputs should be correct."
  }
}
