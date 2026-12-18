# managed-identity

Creates one Azure **user-assigned managed identity**: an identity in Entra ID that Azure manages for you, with **no password or secret** to store, rotate or leak.

The identity is created with **no permissions**. Grant only what it needs with the `role-assignment` module (least privilege).

The module contains no provider configuration and no environment-specific values.

## Why user-assigned (and not system-assigned)

| | System-assigned | User-assigned (this module) |
|---|---|---|
| Created by | Turning on a setting on a resource | Its own resource |
| Lifetime | Deleted with that resource | Independent |
| Permissions can be granted | Only **after** the resource exists | **Before** the resource exists |

For AKS this means the cluster can be created with its permissions already in place, and rebuilding the cluster doesn't lose them.

## Usage

With Terragrunt (in `terraform-azure-live`), reading the resource group from another component:

```hcl
terraform {
  source = "git::https://github.com/jlopezorg0114/terraform-azure-modules.git//modules/managed-identity?ref=v0.0.1"
}

dependency "resource_group" {
  config_path = "../../resource-group"

  # Placeholder value so plan/validate work before the resource group exists.
  # Never allowed during apply.
  mock_outputs = {
    name = "rg-mock"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  name                = "id-aks-dev"
  resource_group_name = dependency.resource_group.outputs.name
  location            = "eastus2"
  tags                = { environment = "dev" }
}
```

How it connects:

```
managed-identity ──principal_id──▶ role-assignment     (grant it permissions)
managed-identity ──id────────────▶ kubernetes-cluster  (AKS runs as this identity)
```

## Requirements

| Name | Version |
|------|---------|
| Terraform | >= 1.5 |
| azurerm provider | ~> 4.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `name` | Name of the identity. 3-128 characters: letters, numbers, `-`, `_`. Starts with a letter or number. No periods. | `string` | n/a | yes |
| `resource_group_name` | Existing resource group to create the identity in. | `string` | n/a | yes |
| `location` | Azure region in short form, e.g. `eastus2`. | `string` | n/a | yes |
| `tags` | Tags to apply. `managed_by = "terraform"` is always added. | `map(string)` | `{}` | no |
| `federated_credentials` | Outside workloads allowed to sign in as this identity with OIDC, no secret. Map of name to `{ issuer, subject, audiences }`; `audiences` defaults to `["api://AzureADTokenExchange"]`. Subjects must be exact (no wildcards). | `map(object)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| `id` | Resource ID. Used by resources that run as this identity (AKS). |
| `name` | The name of the identity. |
| `principal_id` | Object ID in Entra ID. Used by role assignments. |
| `client_id` | Client (application) ID. Used by apps that sign in as this identity. |
| `tenant_id` | The Entra ID tenant the identity belongs to. |
| `federated_credential_names` | Names of the federated credentials created (empty if none). |

**None of the outputs are secrets.** They are identifiers, like a username with no password. A managed identity has no password at all.

## Letting GitHub Actions sign in (federated credentials)

```hcl
federated_credentials = {
  github-dev = {
    issuer  = "https://token.actions.githubusercontent.com"
    # Exactly what GitHub puts in the token's "sub" claim. With immutable
    # subjects it includes owner and repo IDs.
    subject = "repo:Owner@123/app@456:environment:dev"
  }
}
```

The workflow then signs in with `azure/login`, `client-id` = this identity's
`client_id`, and no secret. What it may do is decided by role assignments.

## Notes

- **New identities take a short time to appear everywhere in Entra ID.** A role assignment created a few seconds after the identity can occasionally fail with "principal not found"; re-running the apply fixes it.
- **Deleting the identity removes it from every role assignment.** Anything running as it loses access immediately.
- Managed identities have no cost.
