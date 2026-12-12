# route

Creates one route in an existing route table: traffic going to `address_prefix` is sent to `next_hop_type` (and, for a virtual appliance, to `next_hop_in_ip_address`).

The module contains no provider configuration and no environment-specific values.

## Usage

With Terragrunt (in `terraform-azure-live`), adding a route to a route table from another component:

```hcl
terraform {
  source = "git::https://github.com/jlopezorg0114/terraform-azure-modules.git//modules/route?ref=v0.0.1"
}

dependency "route_table" {
  config_path = "../../route-table"

  # Placeholder values so plan/validate work before the route table exists.
  # Never allowed during apply: no route table means no route.
  mock_outputs = {
    name                = "rt-mock"
    resource_group_name = "rg-mock"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  name                = "default-to-internet"
  route_table_name    = dependency.route_table.outputs.name
  resource_group_name = dependency.route_table.outputs.resource_group_name
  address_prefix      = "0.0.0.0/0"
  next_hop_type       = "Internet"
}
```

Sending traffic through a firewall instead:

```hcl
inputs = {
  # ...
  address_prefix         = "0.0.0.0/0"
  next_hop_type          = "VirtualAppliance"
  next_hop_in_ip_address = "10.10.10.4" # The firewall's private IP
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
| `name` | Name of the route. 1-80 characters. | `string` | n/a | yes |
| `route_table_name` | Existing route table to add the route to. | `string` | n/a | yes |
| `resource_group_name` | Resource group of the route table. | `string` | n/a | yes |
| `address_prefix` | Destination: a CIDR range or an Azure service tag. | `string` | n/a | yes |
| `next_hop_type` | `Internet`, `VnetLocal`, `VirtualAppliance`, `VirtualNetworkGateway` or `None`. | `string` | n/a | yes |
| `next_hop_in_ip_address` | Appliance IPv4 address. Required for `VirtualAppliance`, must be `null` otherwise. | `string` | `null` | no |

## Outputs

| Name | Description |
|------|-------------|
| `id` | The ID of the route. |
| `name` | The name of the route. |

## Next hop types

| Type | Traffic is... |
|------|---------------|
| `Internet` | sent out to the internet |
| `VnetLocal` | kept inside the virtual network |
| `VirtualAppliance` | sent to a specific IP, usually a firewall that inspects it |
| `VirtualNetworkGateway` | sent through the VPN/ExpressRoute gateway to an on-premises network |
| `None` | dropped (a way to block a destination) |

## Notes

- **The most specific route wins** (longest prefix). A route for `10.20.0.0/16` beats `0.0.0.0/0` for traffic to `10.20.5.4`.
- **Preconditions:** the module refuses an IP address unless the next hop is `VirtualAppliance`, and requires one when it is. The check runs at plan time, before anything is created.
- **AKS:** a `0.0.0.0/0` route to anything other than `Internet` must point at an appliance that really forwards traffic, or the AKS nodes lose outbound access and the cluster breaks.
- **Route names must be unique** within a route table.
- Routes don't support tags and have no cost.
