# helm-release

Installs one **Helm chart** into a Kubernetes cluster (for example ArgoCD into AKS). Helm is Kubernetes' package manager: a *chart* is a versioned bundle of Kubernetes manifests, configured with *values*. Terraform installs the chart, upgrades it when the version or values change, and uninstalls it on destroy.

The module contains no provider configuration and no environment-specific values. The caller's `helm` provider decides **which cluster** and **how to sign in**.

## What's built in

- **Pinned versions only.** `chart_version` must be an exact version like `9.1.0`. Ranges and `latest` are rejected, so every apply installs the same thing.
- **HTTPS chart repositories only.**
- **Safe by default.** `atomic = true` rolls a failed install or upgrade back. `wait = true` succeeds only when the pods are ready. The Helm history is kept short (5 releases).
- **No values in outputs.** Values can hold settings that shouldn't be printed.

> **Never put secrets in `values`.** They're stored in Terraform state and in Helm's release history. Let the chart generate passwords inside the cluster (ArgoCD and Grafana both do), or use a Kubernetes Secret.

## Usage

With Terragrunt (in `terraform-azure-live`):

```hcl
terraform {
  source = "git::https://github.com/jlopezorg0114/terraform-azure-modules.git//modules/helm-release?ref=v0.2.0"
}

inputs = {
  name          = "argocd"
  namespace     = "argocd"
  repository    = "https://argoproj.github.io/argo-helm"
  chart         = "argo-cd"
  chart_version = "9.1.0"
  values        = [file("values.yaml")]
}
```

The live repo generates the `helm` provider. For AKS with Entra ID sign-in (local accounts off), point it at the cluster and use **kubelogin**:

```hcl
data "azurerm_kubernetes_cluster" "this" {
  name                = "aks-lopez-dev-eus2"
  resource_group_name = "rg-lopez-dev-eus2"
}

provider "helm" {
  kubernetes = {
    host                   = data.azurerm_kubernetes_cluster.this.kube_config[0].host
    cluster_ca_certificate = base64decode(data.azurerm_kubernetes_cluster.this.kube_config[0].cluster_ca_certificate)
    exec = {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "kubelogin"
      # 6dae42f8-... is the fixed application ID of the AKS API (same in every tenant).
      args = ["get-token", "--login", "azurecli", "--server-id", "6dae42f8-4368-4678-94ff-3960e28e3630"]
    }
  }
}
```

The identity running Terraform needs a Kubernetes role that can create what the chart contains. Charts like ArgoCD add CRDs, namespaces and cluster roles, which needs **Azure Kubernetes Service RBAC Cluster Admin**.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `name` | string | (required) | Release name (lowercase, digits, `-`, ≤ 53 characters) |
| `namespace` | string | (required) | Namespace to install into |
| `create_namespace` | bool | `true` | Create the namespace if missing |
| `repository` | string | (required) | `https://` chart repository URL |
| `chart` | string | (required) | Chart name |
| `chart_version` | string | (required) | Exact chart version (`1.2.3`) |
| `values` | list(string) | `[]` | YAML values documents, later ones win. No secrets |
| `atomic` | bool | `true` | Roll back a failed install/upgrade |
| `wait` | bool | `true` | Wait for the pods to be ready |
| `timeout` | number | `600` | Seconds to wait (60-3600) |

## Outputs

| Name | Description |
|---|---|
| `name` | Release name |
| `namespace` | Namespace |
| `chart_version` | Installed chart version |
| `status` | Helm's release status, e.g. `deployed` |

## Tests

`terraform test` with `mock_provider "helm"`: nothing is installed. 10 tests cover the inputs, the safe defaults, the outputs, and rejected values (version ranges, `latest`, `http://`, bad names, timeout out of range).
