# container-registry

Creates one **Azure Container Registry (ACR)**: a private place to store your Docker images.

```
GitHub Actions ──push (AcrPush)──▶ ACR ◀──pull (AcrPull)── AKS
```

**No passwords are used.** The registry's admin account (a single shared username and password) is **always off**. Access is granted with the role-assignment module:

| Who | Role | Why |
|---|---|---|
| GitHub Actions identity | `AcrPush` | The app pipeline pushes new images |
| AKS kubelet identity | `AcrPull` | AKS nodes download images to run your app |

The module contains no provider configuration and no environment-specific values.

## Usage

With Terragrunt (in `terraform-azure-live`):

```hcl
terraform {
  source = "git::https://github.com/jlopezorg0114/terraform-azure-modules.git//modules/container-registry?ref=v0.0.1"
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
  name                = "acrlopezdev001"
  resource_group_name = dependency.resource_group.outputs.name
  location            = "eastus2"
  tags                = { environment = "dev" }
}
```

Images are then named `<login_server>/<app>:<tag>`, for example `acrlopezdev001.azurecr.io/python-demo-app:3f9c2ab` (tagged with the git commit, never only `latest`).

## Tiers

| Tier | Approx. cost | Notes |
|---|---|---|
| **Basic** (default) | ~$5/month | 10 GB included. Right for learning. |
| Standard | ~$20/month | More storage and throughput. |
| Premium | ~$50/month | Private endpoints, no public access, geo-replication. |

ACR is billed per day while it exists, even when unused. Destroy it when you're not using it.

## Requirements

| Name | Version |
|------|---------|
| Terraform | >= 1.5 |
| azurerm provider | ~> 4.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `name` | 5-50 letters and numbers, no hyphens. Globally unique. Becomes `<name>.azurecr.io`. | `string` | n/a | yes |
| `resource_group_name` | Existing resource group. | `string` | n/a | yes |
| `location` | Azure region in short form. Use the same region as AKS. | `string` | n/a | yes |
| `sku` | `Basic`, `Standard` or `Premium`. | `string` | `"Basic"` | no |
| `public_network_access_enabled` | Allow access from public networks. `false` requires `Premium`. | `bool` | `true` | no |
| `tags` | Tags to apply. `managed_by = "terraform"` is always added. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| `id` | Resource ID. The scope for `AcrPull` / `AcrPush` role assignments. |
| `name` | The registry's name, e.g. for `az acr login --name <name>`. |
| `login_server` | The registry's address, e.g. `<name>.azurecr.io`. |

There are no admin username or password outputs, because the admin account is always off.

## Notes

- **Names are global and should be lowercase.** Azure shows the login server in lowercase; using a lowercase name avoids confusion.
- **The registry is reachable from the internet on Basic**, but every request still needs an identity with the right role. Anonymous pulls are always off.
- **Deleting the registry deletes every image in it.**
