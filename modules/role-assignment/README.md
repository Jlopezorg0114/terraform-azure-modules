# role-assignment

Creates one Azure **role assignment** (Azure RBAC): it gives **one identity** **one role** on **one scope**.

| Question | Input | Example |
|---|---|---|
| **Who** gets the permission? | `principal_id` | AKS's kubelet identity |
| **What** permission? | `role_definition_name` | `AcrPull` |
| **Where** does it apply? | `scope` | The container registry's resource ID |

This is how the project avoids passwords: instead of giving AKS a registry password, AKS's identity is given the `AcrPull` role on the registry.

The module contains no provider configuration and no environment-specific values. Role assignments have no tags and no cost.

## Least privilege, built in

- **Use the smallest scope that works.** One resource is better than a resource group, which is better than the whole subscription. A role on a scope also applies to everything inside it.
- **Use the narrowest role.** For example `AcrPull` (download images only), not `Contributor`.
- **Privileged roles are refused by default.** `Owner`, `User Access Administrator` and `Role Based Access Control Administrator` can grant permissions to others. The module stops with a clear error unless you set `allow_privileged_role = true` on purpose.

## Usage

With Terragrunt (in `terraform-azure-live`): give AKS permission to pull images from ACR.

```hcl
terraform {
  source = "git::https://github.com/jlopezorg0114/terraform-azure-modules.git//modules/role-assignment?ref=v0.0.1"
}

dependency "acr" {
  config_path = "../../container-registry"

  # Placeholder values so plan/validate work before ACR exists.
  # Never allowed during apply.
  mock_outputs = {
    id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-mock/providers/Microsoft.ContainerRegistry/registries/acrmock"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

dependency "aks" {
  config_path = "../../kubernetes-cluster"

  mock_outputs = {
    kubelet_identity_object_id = "00000000-0000-0000-0000-000000000000"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  scope                = dependency.acr.outputs.id
  role_definition_name = "AcrPull"
  principal_id         = dependency.aks.outputs.kubelet_identity_object_id
  description          = "AKS pulls images from ACR without a password"
}
```

Mock values must still pass validation: use a GUID for `principal_id` and a full resource ID for `scope`.

## Role assignments planned for this project

| Who | Role | Scope | Why |
|---|---|---|---|
| AKS cluster identity (managed-identity module) | `Network Contributor` | The AKS subnet | AKS attaches nodes and load balancers to your subnet |
| AKS kubelet identity (kubernetes-cluster output) | `AcrPull` | The container registry | Nodes pull images with no registry password |
| GitHub Actions identity | `AcrPush` | The container registry | The app pipeline pushes images |
| You / the pipeline | `Azure Kubernetes Service RBAC Cluster Admin` or `Writer` | The AKS cluster | Run `kubectl` with Entra ID sign-in |

## Requirements

| Name | Version |
|------|---------|
| Terraform | >= 1.5 |
| azurerm provider | ~> 4.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `scope` | Full resource ID the role applies to (subscription, resource group or resource). Case-sensitive, no trailing slash. | `string` | n/a | yes |
| `role_definition_name` | Name of the Azure role, e.g. `AcrPull`. | `string` | n/a | yes |
| `principal_id` | Object ID (GUID) of the identity that gets the role. | `string` | n/a | yes |
| `principal_type` | `ServicePrincipal` (also used for managed identities), `User` or `Group`. | `string` | `"ServicePrincipal"` | no |
| `description` | Why this assignment exists. | `string` | `null` | no |
| `allow_privileged_role` | Allow `Owner`, `User Access Administrator` or `Role Based Access Control Administrator`. | `bool` | `false` | no |

## Outputs

| Name | Description |
|------|-------------|
| `id` | Resource ID of the role assignment. Depend on it so a resource is built only after its permission exists. |
| `scope` | The scope the role was granted on. |
| `role_definition_name` | The role that was granted. |
| `principal_id` | The identity that received the role. |

## Notes

- **The identity that runs Terraform needs permission to create role assignments.** Creating a role assignment is itself a privileged action. The GitHub Actions identity will need `Role Based Access Control Administrator`, ideally limited by a condition to only the roles above, instead of `Owner` or `User Access Administrator` (Section 5).
- **`principal_type` matters for new identities.** Entra ID can take a little while to know about an identity created seconds ago. Telling Azure the type up front avoids a "principal not found" error.
- **Permissions can take a few minutes to take effect** after the assignment is created.
- **Changing any input replaces the assignment** (it is deleted and recreated). Role assignments can't be edited in place.
