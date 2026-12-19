# kubernetes-cluster

Creates one **Azure Kubernetes Service (AKS)** cluster, the place your containerized app runs.

| Part | What it is | Who runs it | Cost |
|---|---|---|---|
| **Control plane** | The "brain": Kubernetes API, scheduler | Azure | $0 on the Free tier |
| **Nodes** | Virtual machines in **your subnet** that run your containers | You choose size and count | Billed per hour |

> **Project rule:** this module is written and tested now, but the cluster is **not created in Azure until presentation time**. Plans are fine; applies wait.

The module contains no provider configuration and no environment-specific values.

## What's built in

| Feature | Setting | Why |
|---|---|---|
| Identity | Your **user-assigned managed identity** | No secrets; permissions can be granted before the cluster exists |
| Network | Nodes in **your custom subnet** (brief, Section 7) | You control the address space, NSG and routes |
| Networking mode | **Azure CNI Overlay** with **Cilium** | Pods use a private range, so a small subnet is enough; NetworkPolicies supported |
| Sign-in | **Entra ID + Azure RBAC**; local admin account **off** | Everyone signs in as themselves and gets only their role |
| Workload identity | On | Pods can use Azure without stored secrets |
| Upgrades | Patches and node OS updates **automatic** | Security fixes without manual work; minor upgrades stay deliberate |
| Version check | **Data source** + precondition | An unsupported version fails at plan time with a list of valid versions |
| Tier | **Free** by default | No control-plane charge |
| Monitoring | Off unless a Log Analytics workspace is given | Log ingestion is billed per GB |

### The data source

```hcl
data "azurerm_kubernetes_service_versions" "available" {
  location        = var.location
  include_preview = false
}
```

A **data source** reads information from Azure **without creating anything**. Here it asks which Kubernetes versions AKS supports in the region. A precondition then checks that `kubernetes_version` is one of them, so a typo or retired version fails during `plan` with a clear message, not halfway through an apply.

## How it connects

```
managed-identity ──id──────────────────────────▶ kubernetes-cluster  (runs as this identity)
subnet-nsg-association ──subnet_id─────────────▶ kubernetes-cluster  (nodes go in this subnet)
role-assignment (Network Contributor, subnet) ─▶ must exist BEFORE the cluster
kubernetes-cluster ──kubelet_identity_object_id─▶ role-assignment (AcrPull on ACR)
```

**Build order:** resource group → network → identity → `Network Contributor` for the identity on the subnet → **AKS** → `AcrPull` for the kubelet identity on ACR.

## Usage

With Terragrunt (in `terraform-azure-live`):

```hcl
terraform {
  source = "git::https://github.com/jlopezorg0114/terraform-azure-modules.git//modules/kubernetes-cluster?ref=v0.0.1"
}

dependency "resource_group" {
  config_path = "../../resource-group"
  mock_outputs = { name = "rg-mock" }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

dependency "aks_subnet" {
  config_path = "../../network/subnet-nsg-association-aks"
  mock_outputs = {
    subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-mock/providers/Microsoft.Network/virtualNetworks/vnet-mock/subnets/snet-mock"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

dependency "identity" {
  config_path = "../../identity/aks"
  mock_outputs = {
    id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-mock/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id-mock"
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

# Makes Terragrunt build the subnet permission first (no outputs needed).
dependency "subnet_permission" {
  config_path  = "../../identity/aks-network-contributor"
  skip_outputs = true
}

inputs = {
  name                = "aks-lopez-dev"
  resource_group_name = dependency.resource_group.outputs.name
  location            = "eastus2"
  dns_prefix          = "aks-lopez-dev"
  kubernetes_version  = "1.33"
  subnet_id           = dependency.aks_subnet.outputs.subnet_id
  identity_id         = dependency.identity.outputs.id
  node_vm_size        = "Standard_B2s"
  node_count          = 1
  os_disk_size_gb     = 32
  tags                = { environment = "dev" }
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
| `name` | Cluster name, 1-63 characters. | `string` | n/a | yes |
| `resource_group_name` | Existing resource group. | `string` | n/a | yes |
| `location` | Azure region in short form. Must match the subnet's region. | `string` | n/a | yes |
| `dns_prefix` | Start of the API server address, 1-54 characters. | `string` | n/a | yes |
| `kubernetes_version` | `MAJOR.MINOR`, e.g. `"1.33"`. Must be supported in the region. | `string` | n/a | yes |
| `subnet_id` | Subnet for the nodes (use the subnet-nsg-association `subnet_id` output). | `string` | n/a | yes |
| `identity_id` | User-assigned managed identity the cluster runs as. | `string` | n/a | yes |
| `node_vm_size` | VM size per node, e.g. `Standard_B2s`. At least 2 vCPU / 4 GB. | `string` | n/a | yes |
| `sku_tier` | `Free`, `Standard` or `Premium`. | `string` | `"Free"` | no |
| `node_pool_name` | 1-12 lowercase letters/numbers. | `string` | `"system"` | no |
| `node_count` | Number of nodes, 1-100. | `number` | `1` | no |
| `os_disk_size_gb` | OS disk size per node (30-2048). `null` = Azure default (128). | `number` | `null` | no |
| `os_disk_type` | `Managed` (normal Azure disk) or `Ephemeral` (VM's local disk; only sizes with one big enough). | `string` | `"Managed"` | no |
| `only_critical_addons_enabled` | `true` = system pods only: adds the taint `CriticalAddonsOnly=true:NoSchedule`. Apps then need a user pool ([kubernetes-node-pool](../kubernetes-node-pool)). | `bool` | `false` | no |
| `pod_cidr` | Private pod range. `null` = `10.244.0.0/16`. | `string` | `null` | no |
| `service_cidr` | Private service range. `null` = `10.0.0.0/16`. Set with `dns_service_ip`. | `string` | `null` | no |
| `dns_service_ip` | Cluster DNS IP inside `service_cidr`, e.g. `10.0.0.10`. | `string` | `null` | no |
| `api_server_authorized_ip_ranges` | CIDRs allowed to reach the API. Empty = no IP restriction (Entra ID still required). | `list(string)` | `[]` | no |
| `admin_group_object_ids` | Entra ID group object IDs that get cluster admin. | `list(string)` | `[]` | no |
| `local_account_disabled` | Turn off the local admin account. | `bool` | `true` | no |
| `log_analytics_workspace_id` | Workspace for Container Insights. `null` = off. | `string` | `null` | no |
| `tags` | Tags. `managed_by = "terraform"` is always added. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| `id` | Cluster resource ID. Scope for AKS RBAC role assignments. |
| `name` | Cluster name. |
| `fqdn` | API server address. |
| `node_resource_group` | The extra resource group AKS creates for nodes (`MC_...`). |
| `kubelet_identity_object_id` | Node identity object ID. Grant it `AcrPull` on ACR. `null` until the cluster exists. |
| `oidc_issuer_url` | For workload identity federated credentials. |
| `current_kubernetes_version` | Exact running version, e.g. `1.33.2`. |
| `supported_kubernetes_versions` | Versions AKS supports in the region (from the data source). |

**There is no `kube_config` output.** It would contain credentials. Get access with your own Entra ID sign-in:

```
az aks get-credentials --resource-group <rg> --name <cluster>   # writes your kubeconfig
kubelogin convert-kubeconfig -l azurecli                         # use your az login
kubectl get nodes
```

## Cost (approximate, eastus2)

| Item | With 1 × Standard_B2s, 32 GB disk |
|---|---|
| Control plane (Free tier) | $0 |
| Node VM | ~$1.00/day |
| OS disk | ~$0.20/day |
| Standard load balancer + public IP | ~$0.70/day |
| **Total while it exists** | **~$2/day (~$60/month)** |

Stopping a cluster (`az aks stop`) stops VM charges; destroying it stops everything.

## System pool + user pool

For a cluster where apps never share a node with Kubernetes' own pods, set `only_critical_addons_enabled = true` here and add a user pool with the [kubernetes-node-pool](../kubernetes-node-pool) module. The default pool always has a fixed node count (no autoscaler).

## Notes

- **Grant `Network Contributor` on the subnet before creating the cluster.** AKS's identity must be allowed to join nodes and load balancers to your subnet, or creation fails.
- **Pod and service ranges must not overlap your VNet** (e.g. VNet `10.10.0.0/16`; services `10.0.0.0/16`; pods `10.244.0.0/16`).
- **Whoever runs `kubectl` needs an AKS RBAC role** on the cluster (e.g. `Azure Kubernetes Service RBAC Cluster Admin` for you, `Azure Kubernetes Service RBAC Writer` for the deploy pipeline), granted with the role-assignment module.
- **`kubernetes_version` is MAJOR.MINOR only.** AKS keeps patches current; a pinned patch would make Terraform try to undo AKS's upgrades.
- **Some changes replace the node pool** (e.g. `node_vm_size`). AKS uses `temporary_name_for_rotation` to do it without downtime.
- **Don't edit the `MC_...` resource group by hand.** AKS manages it and deletes it with the cluster.
