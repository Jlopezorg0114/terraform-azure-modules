# -----------------------------------------------------------------------------
# outputs.tf: values this module hands back.
#
# On purpose, there is NO kube_config output. It contains credentials, and
# with Entra ID sign-in you get access with:
#   az aks get-credentials --resource-group <rg> --name <cluster>
# -----------------------------------------------------------------------------

output "id" {
  description = "The resource ID of the cluster. Scope for AKS RBAC role assignments (e.g. Azure Kubernetes Service RBAC Writer)."
  value       = azurerm_kubernetes_cluster.this.id
}

output "name" {
  description = "The name of the cluster."
  value       = azurerm_kubernetes_cluster.this.name
}

output "fqdn" {
  description = "The address of the cluster's Kubernetes API server."
  value       = azurerm_kubernetes_cluster.this.fqdn
}

# AKS creates a SECOND resource group for the nodes' VMs, disks and load
# balancer (usually MC_<rg>_<cluster>_<region>). Don't edit it by hand.
output "node_resource_group" {
  description = "The resource group AKS creates for the nodes' infrastructure."
  value       = azurerm_kubernetes_cluster.this.node_resource_group
}

# The identity the NODES use to pull images. Give it AcrPull on the registry
# with the role-assignment module.
output "kubelet_identity_object_id" {
  description = "Object ID of the kubelet (node) identity. Grant it AcrPull on the container registry."
  # one() returns the single item, or null while the list is still empty
  # (during a plan, before the cluster exists). [0] would crash instead.
  value = one(azurerm_kubernetes_cluster.this.kubelet_identity[*].object_id)
}

# Used to set up workload identity (pods signing in to Azure without secrets).
output "oidc_issuer_url" {
  description = "The cluster's OIDC issuer URL, used for workload identity federated credentials."
  value       = azurerm_kubernetes_cluster.this.oidc_issuer_url
}

output "current_kubernetes_version" {
  description = "The exact Kubernetes version running, including the patch (e.g. 1.33.2)."
  value       = azurerm_kubernetes_cluster.this.current_kubernetes_version
}

# From the data source: handy when choosing or upgrading kubernetes_version.
output "supported_kubernetes_versions" {
  description = "Kubernetes versions AKS currently supports in this region (from the data source)."
  value       = data.azurerm_kubernetes_service_versions.available.versions
}
