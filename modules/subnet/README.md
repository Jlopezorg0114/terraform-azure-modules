# subnet

Creates one subnet inside an existing virtual network: a smaller block of the VNet's addresses. AKS nodes get their IP addresses from a subnet, and NSGs and route tables are attached to subnets.

The module contains no provider configuration and no environment-specific values.

## Usage

With Terragrunt (in `terraform-azure-live`), reading the VNet from another component:

```hcl
terraform {
  source = "git::https://github.com/jlopezorg0114/terraform-azure-modules.git//modules/subnet?ref=v0.0.1"
}

dependency "vnet" {
  config_path = "../../vnet"

  # Placeholder values so plan/validate work before the VNet exists.
  # Never allowed during apply: if the VNet hasn't been created, the
  # subnet can't be created either.
  mock_outputs = {
    name                = "vnet-mock"
    resource_group_name = "rg-mock"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  name                 = "snet-aks"
  resource_group_name  = dependency.vnet.outputs.resource_group_name
  virtual_network_name = dependency.vnet.outputs.name
  address_prefixes     = ["10.10.0.0/22"]
}
```

Both the VNet name and its resource group come from the virtual-network module's outputs, so Terragrunt creates the VNet first, and skips the subnet if the VNet fails.

## Requirements

| Name | Version |
|------|---------|
| Terraform | >= 1.5 |
| azurerm provider | ~> 4.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `name` | Name of the subnet. 1-80 characters: letters, numbers, `.`, `_`, `-`. Starts with a letter or number, ends with a letter, number or `_`. | `string` | n/a | yes |
| `resource_group_name` | Resource group that contains the virtual network. | `string` | n/a | yes |
| `virtual_network_name` | Existing virtual network to create the subnet in. | `string` | n/a | yes |
| `address_prefixes` | Address ranges in CIDR notation, e.g. `["10.10.0.0/22"]`. Must be inside the VNet's address space. | `list(string)` | n/a | yes |
| `service_endpoints` | Service endpoints to enable, e.g. `["Microsoft.Storage"]`. | `list(string)` | `[]` | no |

## Outputs

| Name | Description |
|------|-------------|
| `id` | The ID of the subnet. AKS and the association modules use it. |
| `name` | The name of the subnet. |
| `address_prefixes` | The address ranges of the subnet. |

## Notes

- **Sizing a subnet for AKS:** with Azure CNI Overlay (pods get addresses from a separate, private range), the subnet only needs one address per node plus spare room for upgrades. A `/24` (256 addresses) is a safe minimum. With classic Azure CNI, every **pod** also takes a subnet address, so the subnet must be much larger.
- **Azure reserves 5 addresses in every subnet** (the first four and the last), so a `/24` has 251 usable addresses.
- The range must be **inside the VNet's address space** and must **not overlap** other subnets. The module checks the format; Azure checks the placement when the subnet is created.
- **Changing `address_prefixes` on a subnet that is in use fails** (for example, while AKS nodes are in it). Size it generously the first time.
- **Subnets don't support tags** in Azure, so this module has no `tags` input.
- NSGs and route tables are attached by the `subnet-nsg-association` and `subnet-route-table-association` modules.
- Subnets have no cost.
