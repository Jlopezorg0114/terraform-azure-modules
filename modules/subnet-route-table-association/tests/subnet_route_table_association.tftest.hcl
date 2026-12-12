# -----------------------------------------------------------------------------
# Unit tests for the subnet-route-table-association module. Run with:  terraform test
#
# A mock provider stands in for Azure: no login is needed and nothing is
# created. These tests check OUR logic (ID validation and outputs).
# The IDs below are made-up examples in the correct format.
# -----------------------------------------------------------------------------

mock_provider "azurerm" {}

variables {
  subnet_id      = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test/subnets/snet-aks"
  route_table_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/routeTables/rt-test"
}

# --- Things that should WORK -------------------------------------------------

run "valid_ids" {
  command = plan

  assert {
    condition     = azurerm_subnet_route_table_association.this.subnet_id == var.subnet_id
    error_message = "The association should use var.subnet_id."
  }

  assert {
    condition     = azurerm_subnet_route_table_association.this.route_table_id == var.route_table_id
    error_message = "The association should use var.route_table_id."
  }
}

run "outputs" {
  command = apply

  assert {
    condition     = output.subnet_id == var.subnet_id
    error_message = "The subnet_id output should pass the subnet ID through."
  }

  assert {
    condition     = output.route_table_id == var.route_table_id
    error_message = "The route_table_id output should pass the route table ID through."
  }

  assert {
    condition     = output.id == azurerm_subnet_route_table_association.this.id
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

run "rejects_route_table_id_as_subnet_id" {
  command = plan
  variables {
    subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/routeTables/rt-test"
  }
  expect_failures = [var.subnet_id]
}

run "rejects_route_table_name_instead_of_id" {
  command = plan
  variables {
    route_table_id = "rt-test"
  }
  expect_failures = [var.route_table_id]
}

run "rejects_subnet_id_as_route_table_id" {
  command = plan
  variables {
    route_table_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test/subnets/snet-aks"
  }
  expect_failures = [var.route_table_id]
}

run "rejects_nsg_id_as_route_table_id" {
  command = plan
  variables {
    route_table_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/networkSecurityGroups/nsg-test"
  }
  expect_failures = [var.route_table_id]
}

run "rejects_lowercase_segment_names" {
  command = plan
  variables {
    route_table_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourcegroups/rg-test/providers/microsoft.network/routetables/rt-test"
  }
  expect_failures = [var.route_table_id]
}
