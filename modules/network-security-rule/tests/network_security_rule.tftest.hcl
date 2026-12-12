# -----------------------------------------------------------------------------
# Unit tests for the network-security-rule module. Run with:  terraform test
#
# A mock provider stands in for Azure: no login is needed and nothing is
# created. These tests check OUR logic (validation, the single/list choice,
# outputs), not whether Azure accepts the rule.
# -----------------------------------------------------------------------------

mock_provider "azurerm" {}

# Default inputs: a typical "allow HTTPS from the internet" rule.
variables {
  name                         = "allow-https-inbound"
  network_security_group_name  = "nsg-test"
  resource_group_name          = "rg-test"
  priority                     = 100
  direction                    = "Inbound"
  access                       = "Allow"
  protocol                     = "Tcp"
  source_address_prefixes      = ["Internet"]
  destination_address_prefixes = ["10.10.0.0/22"]
  destination_port_ranges      = ["443"]
}

# --- Things that should WORK -------------------------------------------------

# One value per field: the single-value settings are used, the list ones are not.
run "single_values_use_singular_settings" {
  command = plan

  assert {
    condition     = azurerm_network_security_rule.this.destination_port_range == "443"
    error_message = "One destination port should use destination_port_range."
  }

  assert {
    condition     = azurerm_network_security_rule.this.destination_port_ranges == null
    error_message = "With one destination port, destination_port_ranges should not be set."
  }

  assert {
    condition     = azurerm_network_security_rule.this.source_port_range == "*"
    error_message = "The default source port should be \"*\"."
  }

  assert {
    condition     = azurerm_network_security_rule.this.source_address_prefix == "Internet"
    error_message = "One source address should use source_address_prefix."
  }

  assert {
    condition     = azurerm_network_security_rule.this.destination_address_prefix == "10.10.0.0/22"
    error_message = "One destination address should use destination_address_prefix."
  }

  assert {
    condition = (
      azurerm_network_security_rule.this.priority == 100 &&
      azurerm_network_security_rule.this.direction == "Inbound" &&
      azurerm_network_security_rule.this.access == "Allow" &&
      azurerm_network_security_rule.this.protocol == "Tcp"
    )
    error_message = "Priority, direction, access and protocol should come from the inputs."
  }
}

# Several values: the list settings are used, the single ones are not.
run "several_values_use_list_settings" {
  command = plan

  variables {
    destination_port_ranges = ["80", "443", "8000-8080"]
    source_address_prefixes = ["10.20.0.0/16", "192.168.1.10"]
  }

  assert {
    condition     = azurerm_network_security_rule.this.destination_port_ranges == toset(["80", "443", "8000-8080"])
    error_message = "Several destination ports should use destination_port_ranges."
  }

  assert {
    condition     = azurerm_network_security_rule.this.destination_port_range == null
    error_message = "With several destination ports, destination_port_range should not be set."
  }

  assert {
    condition     = azurerm_network_security_rule.this.source_address_prefixes == toset(["10.20.0.0/16", "192.168.1.10"])
    error_message = "Several source addresses should use source_address_prefixes."
  }
}

run "accepts_deny_outbound_any_protocol" {
  command = plan

  variables {
    name                         = "deny-all-outbound"
    priority                     = 4096
    direction                    = "Outbound"
    access                       = "Deny"
    protocol                     = "*"
    source_address_prefixes      = ["*"]
    destination_address_prefixes = ["*"]
    destination_port_ranges      = ["*"]
  }

  assert {
    condition     = azurerm_network_security_rule.this.access == "Deny" && azurerm_network_security_rule.this.direction == "Outbound"
    error_message = "A deny-all outbound rule should be accepted."
  }
}

run "accepts_service_tag_with_region" {
  command = plan

  variables {
    direction                    = "Outbound"
    source_address_prefixes      = ["VirtualNetwork"]
    destination_address_prefixes = ["Storage.EastUS2"]
  }

  assert {
    condition     = azurerm_network_security_rule.this.destination_address_prefix == "Storage.EastUS2"
    error_message = "A regional service tag should be accepted."
  }
}

run "outputs" {
  command = apply

  assert {
    condition     = output.id == azurerm_network_security_rule.this.id
    error_message = "The id output should be the rule's id."
  }

  assert {
    condition     = output.name == "allow-https-inbound" && output.priority == 100
    error_message = "The name and priority outputs should match the inputs."
  }
}

# --- Things that should be REJECTED by validation ---------------------------

run "rejects_priority_below_100" {
  command = plan
  variables {
    priority = 99
  }
  expect_failures = [var.priority]
}

run "rejects_priority_above_4096" {
  command = plan
  variables {
    priority = 4097
  }
  expect_failures = [var.priority]
}

run "rejects_fractional_priority" {
  command = plan
  variables {
    priority = 150.5
  }
  expect_failures = [var.priority]
}

run "rejects_lowercase_direction" {
  command = plan
  variables {
    direction = "inbound"
  }
  expect_failures = [var.direction]
}

run "rejects_invalid_access" {
  command = plan
  variables {
    access = "Permit"
  }
  expect_failures = [var.access]
}

run "rejects_uppercase_protocol" {
  command = plan
  variables {
    protocol = "TCP"
  }
  expect_failures = [var.protocol]
}

run "rejects_port_above_65535" {
  command = plan
  variables {
    destination_port_ranges = ["70000"]
  }
  expect_failures = [var.destination_port_ranges]
}

run "rejects_backwards_port_range" {
  command = plan
  variables {
    destination_port_ranges = ["8080-8000"]
  }
  expect_failures = [var.destination_port_ranges]
}

run "rejects_port_name_instead_of_number" {
  command = plan
  variables {
    destination_port_ranges = ["https"]
  }
  expect_failures = [var.destination_port_ranges]
}

run "rejects_star_mixed_with_ports" {
  command = plan
  variables {
    destination_port_ranges = ["*", "443"]
  }
  expect_failures = [var.destination_port_ranges]
}

run "rejects_empty_destination_ports" {
  command = plan
  variables {
    destination_port_ranges = []
  }
  expect_failures = [var.destination_port_ranges]
}

run "rejects_invalid_source_port" {
  command = plan
  variables {
    source_port_ranges = ["-1"]
  }
  expect_failures = [var.source_port_ranges]
}

run "rejects_misaligned_cidr" {
  command = plan
  variables {
    destination_address_prefixes = ["10.10.1.0/22"]
  }
  expect_failures = [var.destination_address_prefixes]
}

run "rejects_service_tag_in_list" {
  command = plan
  variables {
    source_address_prefixes = ["Internet", "10.20.0.0/16"]
  }
  expect_failures = [var.source_address_prefixes]
}

run "rejects_empty_source_addresses" {
  command = plan
  variables {
    source_address_prefixes = []
  }
  expect_failures = [var.source_address_prefixes]
}

run "rejects_invalid_address" {
  command = plan
  variables {
    source_address_prefixes = ["10.10.0.300"]
  }
  expect_failures = [var.source_address_prefixes]
}

run "rejects_long_description" {
  command = plan
  variables {
    description = format("%0141d", 0) # 141 characters
  }
  expect_failures = [var.description]
}

run "rejects_invalid_rule_name" {
  command = plan
  variables {
    name = "allow https"
  }
  expect_failures = [var.name]
}

run "rejects_invalid_nsg_name" {
  command = plan
  variables {
    network_security_group_name = "-nsg"
  }
  expect_failures = [var.network_security_group_name]
}

run "rejects_invalid_resource_group_name" {
  command = plan
  variables {
    resource_group_name = "rg-test."
  }
  expect_failures = [var.resource_group_name]
}
