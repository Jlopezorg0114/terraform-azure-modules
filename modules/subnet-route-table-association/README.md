# subnet-route-table-association

Attaches an existing route table to an existing subnet. Until this association exists, the route table's custom routes don't apply to any traffic.

The module contains no provider configuration and no environment-specific values.

## Usage

With Terragrunt (in `terraform-azure-live`), reading both IDs from other components:

```hcl
terraform {
  source = "git::https://github.com/jlopezorg0114/terraform-azure-modules.git//modules/subnet-route-table-association?ref=v0.0.1"
}

dependency "subnet" {
  config_path = "../../subnets/aks"

  # Placeholder values so plan/validate work before the subnet exists.
  # Never allowed during apply.
  mock_outputs = {
    id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-mock/providers/Microsoft.Network/virtualNetworks/vnet-mock/subnets/snet-mock"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

dependency "route_table" {
  config_path = "../../route-table"

  mock_outputs = {
    id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-mock/providers/Microsoft.Network/routeTables/rt-mock"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  subnet_id      = dependency.subnet.outputs.id
  route_table_id = dependency.route_table.outputs.id
}
```

The association is created only after **both** the subnet and the route table exist, and skipped if either fails. The mock IDs must look like real IDs, because this module validates their format.

## Requirements

| Name | Version |
|------|---------|
| Terraform | >= 1.5 |
| azurerm provider | ~> 4.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `subnet_id` | Full resource ID of the subnet. | `string` | n/a | yes |
| `route_table_id` | Full resource ID of the route table. | `string` | n/a | yes |

Both are validated to be full Azure resource IDs of the right type, so passing a name (`snet-aks`) or mixing up the two IDs fails at plan time. The check is case-sensitive (`resourceGroups`, not `resourcegroups`), matching what the azurerm provider accepts.

## Outputs

| Name | Description |
|------|-------------|
| `id` | The ID of the association (the same as the subnet ID). |
| `subnet_id` | The ID of the subnet. Depend on this to build things only after the route table is attached. |
| `route_table_id` | The ID of the attached route table. |

## Notes

- **A subnet can have only one route table.** Associating a second one replaces the first, so associate each subnet once.
- **One route table can be attached to many subnets.**
- **The route table and the subnet must be in the same region** (and the same subscription).
- **Removing the association** makes the subnet fall back to Azure's system routes. Review plans that destroy this resource.
- **AKS:** attach the route table before AKS is created, and make sure its routes don't break the nodes' outbound access (see the `route` module's notes).
- Associations have no cost.
