# network-security-group

Creates one Azure network security group (NSG): a firewall made of allow/deny rules for network traffic. An NSG does nothing until it's attached to a subnet, and its rules are added by a separate module.

The module contains no provider configuration and no environment-specific values.

## Usage

With Terragrunt (in `terraform-azure-live`), reading the resource group from another component:

```hcl
terraform {
  source = "git::https://github.com/jlopezorg0114/terraform-azure-modules.git//modules/network-security-group?ref=v0.0.1"
}

dependency "resource_group" {
  config_path = "../../resource-group"

  # Placeholder value so plan/validate work before the resource group exists.
  # Never allowed during apply: no resource group means no NSG.
  mock_outputs = {
    name = "rg-mock"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  name                = "nsg-aks-dev"
  resource_group_name = dependency.resource_group.outputs.name
  location            = "eastus2"
  tags                = { environment = "dev" }
}
```

How the pieces connect:

```
network-security-group ──name, resource_group_name──▶ network-security-rule   (adds rules)
network-security-group ──id─────────────────────────▶ subnet-nsg-association  (attaches it to a subnet)
```

## Requirements

| Name | Version |
|------|---------|
| Terraform | >= 1.5 |
| azurerm provider | ~> 4.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `name` | Name of the NSG. 1-80 characters: letters, numbers, `.`, `_`, `-`. Starts with a letter or number, ends with a letter, number or `_`. | `string` | n/a | yes |
| `resource_group_name` | Existing resource group to create the NSG in. | `string` | n/a | yes |
| `location` | Azure region in short form, e.g. `eastus2`. Must match the subnet's region. | `string` | n/a | yes |
| `tags` | Tags to apply. `managed_by = "terraform"` is always added. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| `id` | The ID of the NSG. Used to attach it to a subnet. |
| `name` | The name of the NSG. Used by the rule module. |
| `resource_group_name` | The resource group of the NSG. Used by the rule module. |
| `location` | The Azure region of the NSG. |

## Notes

- **Rules are not created here.** Use the `network-security-rule` module. Mixing inline rules with separate rule resources makes Terraform fight itself on every apply.
- **Azure's default rules always exist** at priorities 65000-65500 and can't be deleted, only overridden by your own rules with a lower number:
  - Inbound: allow from the VNet, allow from Azure Load Balancer, **deny everything else**.
  - Outbound: allow to the VNet, allow to the internet, deny everything else.
- **AKS needs certain traffic to work** (node-to-node, load balancer health probes, outbound to Azure). The defaults allow it. Be careful when adding broad deny rules to an NSG on an AKS subnet.
- **The NSG must be in the same region as the subnet** it is attached to.
- NSGs have no cost.
