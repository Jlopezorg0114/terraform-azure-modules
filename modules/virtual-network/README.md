# virtual-network

Creates one Azure virtual network (VNet): a private network in Azure with its own range of IP addresses. Subnets, NSGs and route tables are created by their own modules and attached to it.

The module contains no provider configuration and no environment-specific values.

## Usage

With Terragrunt (in `terraform-azure-live`), reading the resource group from another component:

```hcl
terraform {
  source = "git::https://github.com/jlopezorg0114/terraform-azure-modules.git//modules/virtual-network?ref=v0.0.1"
}

dependency "resource_group" {
  config_path = "../../resource-group"

  # Placeholder value so plan/validate work before the resource group exists.
  # Never allowed during apply: no resource group means no VNet.
  mock_outputs = {
    name = "rg-mock"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  name                = "vnet-lopez-dev"
  resource_group_name = dependency.resource_group.outputs.name
  location            = "eastus2"
  address_space       = ["10.10.0.0/16"]
  tags                = { environment = "dev" }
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
| `name` | Name of the VNet. 2-64 characters: letters, numbers, `.`, `_`, `-`. Starts with a letter or number, ends with a letter, number or `_`. | `string` | n/a | yes |
| `resource_group_name` | Existing resource group to create the VNet in. | `string` | n/a | yes |
| `location` | Azure region in short form, e.g. `eastus2`. | `string` | n/a | yes |
| `address_space` | Address ranges in CIDR notation, e.g. `["10.10.0.0/16"]`. Each must be a valid network address. | `list(string)` | n/a | yes |
| `dns_servers` | Custom DNS server IPv4 addresses. Empty uses Azure-provided DNS. | `list(string)` | `[]` | no |
| `tags` | Tags to apply. `managed_by = "terraform"` is always added. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| `id` | The ID of the virtual network. |
| `name` | The name of the virtual network. |
| `resource_group_name` | The resource group the virtual network is in. |
| `location` | The Azure region of the virtual network. |
| `address_space` | The address ranges of the virtual network. |

## Notes

- **Subnets are not created here.** Use the `subnet` module. Mixing inline subnets with separate subnet resources makes Terraform fight itself on every apply.
- **Give each environment its own, non-overlapping address space** (for example dev `10.10.0.0/16`, prod `10.20.0.0/16`). Overlapping ranges can never be connected later (peering or VPN).
- **Changing `address_space` on a VNet with subnets in use can fail or disrupt traffic.** Plan carefully.
- No DDoS Protection Plan is attached: it costs about $2,900/month, which is not appropriate for this project.
- The VNet itself has no cost.
