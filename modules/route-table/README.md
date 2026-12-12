# route-table

Creates one Azure route table: a list of custom routes that decide where network traffic is sent. A route table does nothing until it's attached to a subnet, and its routes are added by a separate module.

The module contains no provider configuration and no environment-specific values.

## Usage

With Terragrunt (in `terraform-azure-live`), reading the resource group from another component:

```hcl
terraform {
  source = "git::https://github.com/jlopezorg0114/terraform-azure-modules.git//modules/route-table?ref=v0.0.1"
}

dependency "resource_group" {
  config_path = "../../resource-group"

  # Placeholder value so plan/validate work before the resource group exists.
  # Never allowed during apply: no resource group means no route table.
  mock_outputs = {
    name = "rg-mock"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  name                = "rt-aks-dev"
  resource_group_name = dependency.resource_group.outputs.name
  location            = "eastus2"
  tags                = { environment = "dev" }
}
```

How the pieces connect:

```
route-table ──name, resource_group_name──▶ route                          (adds routes)
route-table ──id─────────────────────────▶ subnet-route-table-association (attaches it to a subnet)
```

## Requirements

| Name | Version |
|------|---------|
| Terraform | >= 1.5 |
| azurerm provider | ~> 4.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `name` | Name of the route table. 1-80 characters: letters, numbers, `.`, `_`, `-`. Starts with a letter or number, ends with a letter, number or `_`. | `string` | n/a | yes |
| `resource_group_name` | Existing resource group to create the route table in. | `string` | n/a | yes |
| `location` | Azure region in short form, e.g. `eastus2`. Must match the subnet's region. | `string` | n/a | yes |
| `bgp_route_propagation_enabled` | Accept routes learned over BGP from VPN/ExpressRoute gateways. | `bool` | `true` | no |
| `tags` | Tags to apply. `managed_by = "terraform"` is always added. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| `id` | The ID of the route table. Used to attach it to a subnet. |
| `name` | The name of the route table. Used by the route module. |
| `resource_group_name` | The resource group of the route table. Used by the route module. |
| `location` | The Azure region of the route table. |

## Notes

- **NSG vs route table:** an NSG decides whether traffic is *allowed*; a route table decides *where* it goes.
- **Routes are not created here.** Use the `route` module. Mixing inline routes with separate route resources makes Terraform fight itself on every apply.
- **Azure's system routes always exist:** traffic inside the VNet stays local, and everything else goes to the internet. Custom routes override them for matching addresses; the most specific match (longest prefix) wins.
- **A subnet can have only one route table**, but one route table can be attached to many subnets.
- **AKS:** with Azure CNI (including Overlay), AKS works with a custom route table on its subnet. With kubenet, AKS manages its own route table. Don't add a default route (`0.0.0.0/0`) to anything other than `Internet` unless the next hop (e.g. a firewall) really forwards traffic, or the nodes lose outbound access.
- **The route table must be in the same region as the subnet** it is attached to.
- Route tables have no cost.
