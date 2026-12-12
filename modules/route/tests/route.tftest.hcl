# -----------------------------------------------------------------------------
# Unit tests for the route module. Run with:  terraform test
#
# A mock provider stands in for Azure: no login is needed and nothing is
# created. These tests check OUR logic (validation, the precondition, outputs).
# -----------------------------------------------------------------------------

mock_provider "azurerm" {}

# Default inputs: a typical "everything else goes to the internet" route.
variables {
  name                = "default-to-internet"
  route_table_name    = "rt-test"
  resource_group_name = "rg-test"
  address_prefix      = "0.0.0.0/0"
  next_hop_type       = "Internet"
}

# --- Things that should WORK -------------------------------------------------

run "internet_route" {
  command = plan

  assert {
    condition = (
      azurerm_route.this.name == "default-to-internet" &&
      azurerm_route.this.route_table_name == "rt-test" &&
      azurerm_route.this.resource_group_name == "rg-test"
    )
    error_message = "Name, route table and resource group should come from the inputs."
  }

  assert {
    condition     = azurerm_route.this.address_prefix == "0.0.0.0/0" && azurerm_route.this.next_hop_type == "Internet"
    error_message = "Address prefix and next hop type should come from the inputs."
  }

  assert {
    condition     = azurerm_route.this.next_hop_in_ip_address == null
    error_message = "An Internet route should have no next hop IP address."
  }
}

run "virtual_appliance_route_with_ip" {
  command = plan

  variables {
    name                   = "to-firewall"
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = "10.10.10.4"
  }

  assert {
    condition     = azurerm_route.this.next_hop_in_ip_address == "10.10.10.4"
    error_message = "A VirtualAppliance route should send traffic to next_hop_in_ip_address."
  }
}

run "accepts_service_tag_destination" {
  command = plan

  variables {
    address_prefix = "AzureContainerRegistry"
  }

  assert {
    condition     = azurerm_route.this.address_prefix == "AzureContainerRegistry"
    error_message = "A service tag should be accepted as the destination."
  }
}

run "accepts_drop_route" {
  command = plan

  variables {
    name           = "blackhole"
    address_prefix = "10.99.0.0/16"
    next_hop_type  = "None"
  }

  assert {
    condition     = azurerm_route.this.next_hop_type == "None"
    error_message = "A None (drop) route should be accepted."
  }
}

run "outputs" {
  command = apply

  assert {
    condition     = output.id == azurerm_route.this.id && output.name == "default-to-internet"
    error_message = "The id and name outputs should match the route."
  }
}

# --- Things the PRECONDITION should stop ------------------------------------
# expect_failures = [azurerm_route.this] means: this run PASSES only if the
# resource's precondition fails.

run "rejects_virtual_appliance_without_ip" {
  command = plan

  variables {
    next_hop_type = "VirtualAppliance"
  }

  expect_failures = [azurerm_route.this]
}

run "rejects_ip_for_internet_route" {
  command = plan

  variables {
    next_hop_in_ip_address = "10.10.10.4"
  }

  expect_failures = [azurerm_route.this]
}

# --- Things that should be REJECTED by variable validation ------------------

run "rejects_lowercase_next_hop_type" {
  command = plan
  variables {
    next_hop_type = "internet"
  }
  expect_failures = [var.next_hop_type]
}

run "rejects_unknown_next_hop_type" {
  command = plan
  variables {
    next_hop_type = "Firewall"
  }
  expect_failures = [var.next_hop_type]
}

run "rejects_misaligned_cidr" {
  command = plan
  variables {
    address_prefix = "10.20.5.0/16"
  }
  expect_failures = [var.address_prefix]
}

run "rejects_address_without_prefix" {
  command = plan
  variables {
    address_prefix = "10.20.0.0"
  }
  expect_failures = [var.address_prefix]
}

run "rejects_invalid_next_hop_ip" {
  command = plan
  variables {
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = "10.10.10.300"
  }
  expect_failures = [var.next_hop_in_ip_address]
}

run "rejects_invalid_route_name" {
  command = plan
  variables {
    name = "default route"
  }
  expect_failures = [var.name]
}

run "rejects_invalid_route_table_name" {
  command = plan
  variables {
    route_table_name = "-rt"
  }
  expect_failures = [var.route_table_name]
}

run "rejects_invalid_resource_group_name" {
  command = plan
  variables {
    resource_group_name = "rg-test."
  }
  expect_failures = [var.resource_group_name]
}
