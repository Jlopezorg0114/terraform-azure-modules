# subnet-nsg-association

Attaches an existing network security group (NSG) to an existing subnet. Until this association exists, the NSG's rules don't protect anything.

The module contains no provider configuration and no environment-specific values.

## Usage

With Terragrunt (in `terraform-azure-live`), reading both IDs from other components:

```hcl
terraform {
  source = "git::https://github.com/jlopezorg0114/terraform-azure-modules.git//modules/subnet-nsg-association?ref=v0.0.1"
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

dependency "nsg" {
  config_path = "../../nsg"

  mock_outputs = {
    id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-mock/providers/Microsoft.Network/networkSecurityGroups/nsg-mock"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  subnet_id                 = dependency.subnet.outputs.id
  network_security_group_id = dependency.nsg.outputs.id
}
```

The association is created only after **both** the subnet and the NSG exist, and skipped if either fails. The mock IDs must look like real IDs, because this module validates their format.

## Requirements

| Name | Version |
|------|---------|
| Terraform | >= 1.5 |
| azurerm provider | ~> 4.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `subnet_id` | Full resource ID of the subnet. | `string` | n/a | yes |
| `network_security_group_id` | Full resource ID of the NSG. | `string` | n/a | yes |

Both are validated to be full Azure resource IDs of the right type, so passing a name (`snet-aks`) or mixing up the two IDs fails at plan time. The check is case-sensitive (`resourceGroups`, not `resourcegroups`), matching what the azurerm provider accepts.

## Outputs

| Name | Description |
|------|-------------|
| `id` | The ID of the association (the same as the subnet ID). |
| `subnet_id` | The ID of the protected subnet. Depend on this to build things only after the NSG is attached. |
| `network_security_group_id` | The ID of the attached NSG. |

## Notes

- **A subnet can have only one NSG.** Associating a second NSG replaces the first, so associate each subnet once.
- **One NSG can be attached to many subnets.**
- **The NSG and the subnet must be in the same region** (and the same subscription).
- **Removing the association leaves the subnet unprotected** by your rules (only Azure's defaults apply). Review plans that destroy this resource.
- Associations have no cost.
