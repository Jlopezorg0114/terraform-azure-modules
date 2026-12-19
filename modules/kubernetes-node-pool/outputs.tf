# -----------------------------------------------------------------------------
# outputs.tf: values this module hands back.
# -----------------------------------------------------------------------------

output "id" {
  description = "The ID of the node pool."
  value       = azurerm_kubernetes_cluster_node_pool.this.id
}

output "name" {
  description = "The name of the node pool."
  value       = azurerm_kubernetes_cluster_node_pool.this.name
}

output "priority" {
  description = "\"Regular\" or \"Spot\"."
  value       = azurerm_kubernetes_cluster_node_pool.this.priority
}
