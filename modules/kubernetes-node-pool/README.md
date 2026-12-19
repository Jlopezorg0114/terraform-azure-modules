# kubernetes-node-pool

Adds one node pool (a group of identical VMs) to an existing AKS cluster made with [kubernetes-cluster](../kubernetes-cluster). Use it for a **user pool** that runs your apps, next to the cluster's system pool. It can be a normal (Regular) pool or a cheaper **Spot** pool.

The module contains no provider configuration and no environment-specific values.

## What's built in

- **Fixed size.** There's no autoscaler, so the cost never grows by itself.
- **Spot done right.**
  - `eviction_policy` and `spot_max_price` are sent only for Spot pools.
  - The taint AKS puts on every Spot node, `kubernetes.azure.com/scalesetpriority=spot:NoSchedule`, is listed for you. Without it, every plan would show Terraform trying to remove that taint.
  - Surge upgrades and the rotation pool are left off for Spot, because AKS doesn't support them there.
- **Safety check at plan time.** A Spot pool can't be a System pool, because Azure could evict the nodes that run Kubernetes itself.
- **Tags.** `managed_by = terraform` is always added.

## Usage

With Terragrunt (in `terraform-azure-live`), a Spot user pool for apps:

```hcl
terraform {
  source = "git::https://github.com/jlopezorg0114/terraform-azure-modules.git//modules/kubernetes-node-pool?ref=v0.1.0"
}

dependency "aks" {
  config_path = "../aks"

  # Placeholder so plan/validate work before the cluster exists.
  mock_outputs = {
    id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-mock/providers/Microsoft.ContainerService/managedClusters/aks-mock"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  name                  = "apppool"
  kubernetes_cluster_id = dependency.aks.outputs.id
  subnet_id             = dependency.subnet.outputs.id # The cluster's own subnet
  vm_size               = "Standard_D2pls_v7"          # Arm64: build images for linux/arm64
  node_count            = 1
  os_disk_size_gb       = 30

  priority        = "Spot"
  eviction_policy = "Delete"
  spot_max_price  = -1 # Never more than the on-demand price
}
```

Pods only run on the Spot nodes if they tolerate the Spot taint:

```yaml
tolerations:
  - key: kubernetes.azure.com/scalesetpriority
    operator: Equal
    value: spot
    effect: NoSchedule
```

## Requirements

| Name | Version |
|------|---------|
| Terraform | >= 1.5 |
| azurerm provider | ~> 4.0 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `name` | Pool name: 1-12 lowercase letters and numbers, starting with a letter. | `string` | n/a | yes |
| `kubernetes_cluster_id` | ID of the existing AKS cluster. | `string` | n/a | yes |
| `subnet_id` | Subnet for the nodes; use the cluster's subnet. | `string` | n/a | yes |
| `vm_size` | VM size per node, e.g. `Standard_D2pls_v7`. At least 2 vCPU / 4 GB. | `string` | n/a | yes |
| `mode` | `User` (apps) or `System` (Kubernetes' own pods). | `string` | `"User"` | no |
| `node_count` | Fixed number of nodes (0-100). | `number` | `1` | no |
| `os_disk_size_gb` | OS disk size per node (30-2048). `null` = Azure default (128). | `number` | `null` | no |
| `os_disk_type` | `Managed` or `Ephemeral`. | `string` | `"Managed"` | no |
| `priority` | `Regular` or `Spot`. | `string` | `"Regular"` | no |
| `eviction_policy` | Spot only: `Delete` or `Deallocate`. | `string` | `"Delete"` | no |
| `spot_max_price` | Spot only: max USD per hour, or `-1` = at most the on-demand price. | `number` | `-1` | no |
| `node_labels` | Kubernetes labels for the nodes. | `map(string)` | `{}` | no |
| `node_taints` | Kubernetes taints, `key=value:Effect`. Spot pools also get the Spot taint. | `list(string)` | `[]` | no |
| `tags` | Extra tags. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| `id` | The ID of the node pool. |
| `name` | The name of the node pool. |
| `priority` | `Regular` or `Spot`. |

## Spot: what to know

- **It can be evicted at any time.** Azure may need the capacity back. With `eviction_policy = "Delete"` and no autoscaler, the pool then stays at 0 nodes. Re-running `apply` brings it back: Terraform sees 0 nodes instead of `node_count` and adds them.
- **It has its own quota.** It counts against the region's "Low-priority vCPUs" quota, not the VM family quota.
- **Use it for work that can be interrupted.** That means test clusters, batch jobs and stateless apps with more than one replica. Never use it for the system pool.
