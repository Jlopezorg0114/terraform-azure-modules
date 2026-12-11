# resource-group

Creates one Azure resource group: a container that holds related Azure resources so they can be managed, secured and deleted together.

The module contains no provider configuration and no environment-specific values. The caller decides the subscription, name, region and tags.

## Usage

With Terragrunt (in `terraform-azure-live`):

```hcl
terraform {
  # Always pin a released version, never the main branch.
  source = "git::https://github.com/jlopezorg0114/terraform-azure-modules.git//modules/resource-group?ref=v0.0.1"
}

inputs = {
  name     = "rg-lopez-dev"
  location = "eastus2"
  tags = {
    environment = "dev"
  }
}
```

With plain Terraform:

```hcl
module "resource_group" {
  source = "git::https://github.com/jlopezorg0114/terraform-azure-modules.git//modules/resource-group?ref=v0.0.1"

  name     = "rg-lopez-dev"
  location = "eastus2"
  tags     = { environment = "dev" }
}
```

## Requirements

| Name | Version |
|------|---------|
| Terraform | >= 1.5 |
| azurerm provider | ~> 4.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `name` | Name of the resource group. 1-90 characters: letters, numbers, periods, underscores, hyphens and parentheses. Cannot end with a period. | `string` | n/a | yes |
| `location` | Azure region in short form, e.g. `eastus2`. | `string` | n/a | yes |
| `tags` | Tags to apply. `managed_by = "terraform"` is always added. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| `id` | The ID of the resource group. |
| `name` | The name of the resource group. |
| `location` | The Azure region of the resource group. |

## Notes

- **Deleting the resource group deletes everything inside it.** Review every plan that shows this resource being destroyed or replaced (`-/+`).
- Changing `name` or `location` after creation **replaces** the resource group: Azure can't rename or move one in place.
