# -----------------------------------------------------------------------------
# Unit tests for the subnet-nsg-association module. Run with:  terraform test
#
# A mock provider stands in for Azure: no login is needed and nothing is
# created. These tests check OUR logic (ID validation and outputs).
# The IDs below are made-up examples in the correct format.
# -----------------------------------------------------------------------------

mock_provider "azurerm" {}

variables {
  subnet_id                 = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test/subnets/snet-aks"
  network_security_group_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-test"
}

# --- Things that should WORK -------------------------------------------------

run "valid_ids" {
  command = plan

  assert {
    condition     = azurerm_subnet_network_security_group_association.this.subnet_id == var.subnet_id
    error_message = "The association should use var.subnet_id."
  }

  assert {
    condition     = azurerm_subnet_network_security_group_association.this.network_security_group_id == var.network_security_group_id
    error_message = "The association should use var.network_security_group_id."
  }
}

run "outputs" {
  command = apply

  assert {
    condition     = output.subnet_id == var.subnet_id
    error_message = "The subnet_id output should pass the subnet ID through."
  }

  assert {
    condition     = output.network_security_group_id == var.network_security_group_id
    error_message = "The network_security_group_id output should pass the NSG ID through."
  }

  assert {
    condition     = output.id == azurerm_subnet_network_security_group_association.this.id
    error_message = "The id output should be the association's id."
  }
}

# --- Things that should be REJECTED by validation ---------------------------

run "rejects_subnet_name_instead_of_id" {
  command = plan
  variables {
    subnet_id = "snet-aks"
  }
  expect_failures = [var.subnet_id]
}

run "rejects_vnet_id_as_subnet_id" {
  command = plan
  variables {
    subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test"
  }
  expect_failures = [var.subnet_id]
}

run "rejects_nsg_id_as_subnet_id" {
  command = plan
  variables {
    subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-test"
  }
  expect_failures = [var.subnet_id]
}

run "rejects_nsg_name_instead_of_id" {
  command = plan
  variables {
    network_security_group_id = "nsg-test"
  }
  expect_failures = [var.network_security_group_id]
}

run "rejects_subnet_id_as_nsg_id" {
  command = plan
  variables {
    network_security_group_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test/subnets/snet-aks"
  }
  expect_failures = [var.network_security_group_id]
}

# The azurerm provider requires exact segment spelling ("resourceGroups"),
# so our validation rejects other spellings with a clear message first.
run "rejects_lowercase_segment_names" {
  command = plan
  variables {
    subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourcegroups/rg-test/providers/microsoft.network/virtualnetworks/vnet-test/subnets/snet-aks"
  }
  expect_failures = [var.subnet_id]
}

run "rejects_route_table_id_as_nsg_id" {
  command = plan
  variables {
    network_security_group_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/routeTables/rt-test"
  }
  expect_failures = [var.network_security_group_id]
}
