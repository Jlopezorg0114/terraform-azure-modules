# -----------------------------------------------------------------------------
# Unit tests for the managed-identity module. Run with:  terraform test
#
# A mock provider stands in for Azure: no login is needed and nothing is
# created. These tests check OUR logic (validation, tags, outputs).
# -----------------------------------------------------------------------------

mock_provider "azurerm" {
  # By default the mock invents random text for values Azure would generate
  # (like principal_id). Here we fix them to known, realistic GUIDs, so the
  # tests can check each output returns the RIGHT value, not just any value.
  mock_resource "azurerm_user_assigned_identity" {
    defaults = {
      id           = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id-aks-test"
      principal_id = "11111111-1111-1111-1111-111111111111"
      client_id    = "22222222-2222-2222-2222-222222222222"
      tenant_id    = "33333333-3333-3333-3333-333333333333"
    }
  }
}

variables {
  name                = "id-aks-test"
  resource_group_name = "rg-test"
  location            = "eastus2"
}

# --- Things that should WORK -------------------------------------------------

run "valid_inputs" {
  command = plan

  assert {
    condition     = azurerm_user_assigned_identity.this.name == "id-aks-test"
    error_message = "The identity name should come from var.name."
  }

  assert {
    condition     = azurerm_user_assigned_identity.this.resource_group_name == "rg-test" && azurerm_user_assigned_identity.this.location == "eastus2"
    error_message = "Resource group and location should come from the inputs."
  }

  assert {
    condition     = azurerm_user_assigned_identity.this.tags == tomap({ managed_by = "terraform" })
    error_message = "With no tags, only managed_by = terraform should be set."
  }
}

run "merges_caller_tags" {
  command = plan

  variables {
    tags = { environment = "dev" }
  }

  assert {
    condition     = azurerm_user_assigned_identity.this.tags == tomap({ managed_by = "terraform", environment = "dev" })
    error_message = "Caller tags should be merged with managed_by = terraform."
  }
}

# Each ID output must return the matching value, not be mixed up.
# (Mixing up principal_id and client_id is a classic mistake that makes role
# assignments fail.)
run "outputs" {
  command = apply

  assert {
    condition     = output.principal_id == "11111111-1111-1111-1111-111111111111"
    error_message = "principal_id output should be the identity's principal ID."
  }

  assert {
    condition     = output.client_id == "22222222-2222-2222-2222-222222222222"
    error_message = "client_id output should be the identity's client ID."
  }

  assert {
    condition     = output.tenant_id == "33333333-3333-3333-3333-333333333333"
    error_message = "tenant_id output should be the identity's tenant ID."
  }

  assert {
    condition     = output.id == azurerm_user_assigned_identity.this.id && output.name == "id-aks-test"
    error_message = "The id and name outputs should match the identity."
  }
}

# --- Things that should be REJECTED by validation ---------------------------

run "rejects_name_shorter_than_3_characters" {
  command = plan
  variables {
    name = "id"
  }
  expect_failures = [var.name]
}

run "rejects_name_longer_than_128_characters" {
  command = plan
  variables {
    name = format("%0129d", 0) # 129 characters
  }
  expect_failures = [var.name]
}

run "rejects_name_with_period" {
  command = plan
  variables {
    name = "id.aks.test" # Periods are not allowed for identities
  }
  expect_failures = [var.name]
}

run "rejects_name_starting_with_hyphen" {
  command = plan
  variables {
    name = "-id-aks"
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

# --- Federated credentials ------------------------------------------------------

run "no_federated_credentials_by_default" {
  command = plan

  assert {
    condition     = length(azurerm_federated_identity_credential.this) == 0
    error_message = "No federated credential should be created unless asked for."
  }
}

run "github_federated_credential" {
  command = plan

  variables {
    federated_credentials = {
      github-dev = {
        issuer  = "https://token.actions.githubusercontent.com"
        subject = "repo:Owner@1/app@2:environment:dev"
      }
    }
  }

  assert {
    condition     = azurerm_federated_identity_credential.this["github-dev"].subject == "repo:Owner@1/app@2:environment:dev"
    error_message = "The subject must be passed through exactly."
  }

  assert {
    condition     = azurerm_federated_identity_credential.this["github-dev"].audience == tolist(["api://AzureADTokenExchange"])
    error_message = "The audience should default to api://AzureADTokenExchange."
  }

  assert {
    condition     = output.federated_credential_names == ["github-dev"]
    error_message = "The output should list the credential names."
  }
}

run "rejects_wildcard_subject" {
  command = plan

  variables {
    federated_credentials = {
      github-any = {
        issuer  = "https://token.actions.githubusercontent.com"
        subject = "repo:Owner/app:*"
      }
    }
  }

  expect_failures = [var.federated_credentials]
}

run "rejects_http_issuer" {
  command = plan

  variables {
    federated_credentials = {
      bad = {
        issuer  = "http://example.com"
        subject = "x"
      }
    }
  }

  expect_failures = [var.federated_credentials]
}

