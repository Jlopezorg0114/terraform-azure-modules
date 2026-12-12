# network-security-rule

Creates one rule in an existing network security group (NSG): allow or deny traffic in one direction, for a protocol, between source and destination addresses and ports.

The module contains no provider configuration and no environment-specific values.

## Usage

With Terragrunt (in `terraform-azure-live`), adding a rule to an NSG from another component:

```hcl
terraform {
  source = "git::https://github.com/jlopezorg0114/terraform-azure-modules.git//modules/network-security-rule?ref=v0.0.1"
}

dependency "nsg" {
  config_path = "../../nsg"

  # Placeholder values so plan/validate work before the NSG exists.
  # Never allowed during apply: no NSG means no rule.
  mock_outputs = {
    name                = "nsg-mock"
    resource_group_name = "rg-mock"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  name                        = "allow-https-inbound"
  network_security_group_name = dependency.nsg.outputs.name
  resource_group_name         = dependency.nsg.outputs.resource_group_name

  priority  = 100
  direction = "Inbound"
  access    = "Allow"
  protocol  = "Tcp"

  source_address_prefixes      = ["Internet"]
  destination_address_prefixes = ["10.10.0.0/22"] # The AKS subnet
  destination_port_ranges      = ["443"]
  # source_port_ranges defaults to ["*"]

  description = "Allow HTTPS from the internet to the AKS subnet"
}
```

Every port and address input is a **list**. Azure has separate settings for one value and several values; the module picks the right one for you.

## Requirements

| Name | Version |
|------|---------|
| Terraform | >= 1.5 |
| azurerm provider | ~> 4.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `name` | Name of the rule. 1-80 characters. | `string` | n/a | yes |
| `network_security_group_name` | Existing NSG to add the rule to. | `string` | n/a | yes |
| `resource_group_name` | Resource group of the NSG. | `string` | n/a | yes |
| `priority` | Whole number 100-4096. Lower is evaluated first. Unique per direction in the NSG. | `number` | n/a | yes |
| `direction` | `Inbound` or `Outbound`. | `string` | n/a | yes |
| `access` | `Allow` or `Deny`. | `string` | n/a | yes |
| `protocol` | `Tcp`, `Udp`, `Icmp`, `Esp`, `Ah` or `*`. | `string` | n/a | yes |
| `source_port_ranges` | `*`, ports (`443`) or ranges (`8000-8080`). | `list(string)` | `["*"]` | no |
| `destination_port_ranges` | `*`, ports or ranges. | `list(string)` | n/a | yes |
| `source_address_prefixes` | `*`, IPv4 addresses, CIDR ranges, or one service tag. | `list(string)` | n/a | yes |
| `destination_address_prefixes` | `*`, IPv4 addresses, CIDR ranges, or one service tag. | `list(string)` | n/a | yes |
| `description` | Why the rule exists. Max 140 characters. | `string` | `null` | no |

Values are **case-sensitive**: `Inbound`, not `inbound`.

## Outputs

| Name | Description |
|------|-------------|
| `id` | The ID of the security rule. |
| `name` | The name of the security rule. |
| `priority` | The priority of the security rule. |

## Notes

- **The first matching rule wins.** Put specific rules at lower numbers (higher priority) than broad ones. Leave gaps (100, 110, 120...) so rules can be inserted later.
- **Priorities must be unique per direction** within an NSG. Two inbound rules with priority 100 will fail when applied.
- **Avoid `*` as a source on Allow rules** unless you mean "anyone". Prefer a specific range or a service tag.
- **Service tags** are Azure-managed groups of addresses: `Internet`, `VirtualNetwork`, `AzureLoadBalancer`, or a service like `Storage.EastUS2`. Azure keeps their IP ranges up to date.
- **`*` and service tags must be the only entry** in an address list. Lists of several entries can contain only IP addresses and CIDR ranges.
- **Ports and addresses have no defaults** (except source port `*`), so nothing is opened by accident.
- Security rules don't support tags and have no cost.
