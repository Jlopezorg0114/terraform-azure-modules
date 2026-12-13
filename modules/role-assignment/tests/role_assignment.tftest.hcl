# -----------------------------------------------------------------------------
# Unit tests for the role-assignment module. Run with:  terraform test
#
# A mock provider stands in for Azure: no login is needed and nothing is
# created. These tests check OUR logic (validation, the privileged-role
# safety check, outputs).
# -----------------------------------------------------------------------------

mock_provider "azurerm" {
  # Fix the ID Azure would generate, so the outputs test can check it exactly.
  mock_resource "azurerm_role_assignment" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.ContainerRegistry/registries/acrtest/providers/Microsoft.Authorization/roleAssignments/44444444-4444-4444-4444-444444444444"
    }
  }
}

# Default inputs: give an identity AcrPull on one container registry.
variables {
  scope                = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.ContainerRegistry/registries/acrtest"
  role_definition_name = "AcrPull"
  principal_id         = "11111111-1111-1111-1111-111111111111"
}

# --- Things that should WORK -------------------------------------------------

run "valid_inputs" {
  command = plan

  assert {
    condition     = azurerm_role_assignment.this.role_definition_name == "AcrPull"
    error_message = "The role should come from var.role_definition_name."
  }

  assert {
    condition     = azurerm_role_assignment.this.principal_id == "11111111-1111-1111-1111-111111111111"
    error_message = "The principal should come from var.principal_id."
  }

  assert {
    condition     = azurerm_role_assignment.this.principal_type == "ServicePrincipal"
    error_message = "principal_type should default to ServicePrincipal (managed identities)."
  }
}

run "accepts_resource_group_scope" {
  command = plan

  variables {
    scope = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"
  }
}

run "accepts_subscription_scope" {
  command = plan

  variables {
    scope                = "/subscriptions/00000000-0000-0000-0000-000000000000"
    role_definition_name = "Reader"
  }
}

run "accepts_subnet_scope" {
  command = plan

  variables {
    scope                = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test/subnets/snet-aks"
    role_definition_name = "Network Contributor"
  }
}

run "accepts_user_principal_type" {
  command = plan

  variables {
    principal_type = "User"
  }
}

# A privileged role works ONLY when the caller explicitly allows it.
run "allows_owner_when_explicitly_allowed" {
  command = plan

  variables {
    role_definition_name  = "Owner"
    allow_privileged_role = true
  }
}

# --- Things that should FAIL -------------------------------------------------

run "rejects_scope_that_is_a_name" {
  command = plan

  variables {
    scope = "rg-test"
  }

  expect_failures = [var.scope]
}

run "rejects_scope_with_lowercase_resourcegroups" {
  command = plan

  variables {
    scope = "/subscriptions/00000000-0000-0000-0000-000000000000/resourcegroups/rg-test"
  }

  expect_failures = [var.scope]
}

run "rejects_scope_ending_with_slash" {
  command = plan

  variables {
    scope = "/subscriptions/00000000-0000-0000-0000-000000000000/"
  }

  expect_failures = [var.scope]
}

run "rejects_principal_id_that_is_a_name" {
  command = plan

  variables {
    principal_id = "id-aks-dev"
  }

  expect_failures = [var.principal_id]
}

run "rejects_empty_role_name" {
  command = plan

  variables {
    role_definition_name = "  "
  }

  expect_failures = [var.role_definition_name]
}

run "rejects_unknown_principal_type" {
  command = plan

  variables {
    principal_type = "ManagedIdentity"
  }

  expect_failures = [var.principal_type]
}

# The least-privilege safety check (precondition in main.tf).
run "blocks_owner_by_default" {
  command = plan

  variables {
    role_definition_name = "Owner"
  }

  expect_failures = [azurerm_role_assignment.this]
}

run "blocks_lowercase_owner_by_default" {
  command = plan

  variables {
    role_definition_name = "owner"
  }

  expect_failures = [azurerm_role_assignment.this]
}

run "blocks_user_access_administrator_by_default" {
  command = plan

  variables {
    role_definition_name = "User Access Administrator"
  }

  expect_failures = [azurerm_role_assignment.this]
}

# --- Outputs -----------------------------------------------------------------

run "outputs" {
  command = apply

  assert {
    condition     = output.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.ContainerRegistry/registries/acrtest/providers/Microsoft.Authorization/roleAssignments/44444444-4444-4444-4444-444444444444"
    error_message = "The id output should be the role assignment's resource ID."
  }

  assert {
    condition     = output.role_definition_name == "AcrPull" && output.principal_id == "11111111-1111-1111-1111-111111111111"
    error_message = "The role and principal outputs should match the inputs."
  }
}
