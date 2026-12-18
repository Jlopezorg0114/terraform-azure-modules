# -----------------------------------------------------------------------------
# main.tf: what this module creates.
#
# One extra node pool (a group of identical VMs) in an EXISTING AKS cluster.
#
# Why a separate pool? The cluster's default pool is the SYSTEM pool: it runs
# Kubernetes' own pods (DNS, metrics...). Apps run on a USER pool like this
# one, so a busy app can't starve the system pods, and each pool can have its
# own VM size and price model (for example Spot).
#
# Spot = spare Azure capacity at a big discount. Azure can take the VM back
# (evict it) at any time, so use Spot only for work that can be interrupted.
# -----------------------------------------------------------------------------

locals {
  tags = merge(
    { managed_by = "terraform" },
    var.tags
  )

  is_spot = var.priority == "Spot"

  # AKS puts this taint on every Spot node by itself, so ordinary pods never
  # land on a VM that can disappear. Only pods with the matching toleration
  # run there. We also list it here: otherwise every plan would show
  # Terraform trying to remove the taint AKS added.
  spot_taint  = "kubernetes.azure.com/scalesetpriority=spot:NoSchedule"
  node_taints = local.is_spot ? distinct(concat(var.node_taints, [local.spot_taint])) : var.node_taints
}

resource "azurerm_kubernetes_cluster_node_pool" "this" {
  name                  = var.name
  kubernetes_cluster_id = var.kubernetes_cluster_id
  mode                  = var.mode # "User" = for apps; "System" = for Kubernetes' own pods

  vm_size         = var.vm_size
  node_count      = var.node_count
  os_disk_size_gb = var.os_disk_size_gb
  os_disk_type    = var.os_disk_type
  vnet_subnet_id  = var.subnet_id # Same custom VNet subnet as the cluster

  # A fixed number of nodes (no autoscaler), so the cost never grows by itself.
  auto_scaling_enabled = false

  # --- Price model ------------------------------------------------------------
  priority = var.priority
  # Only for Spot (must be null otherwise):
  #   eviction_policy "Delete"     = an evicted VM is deleted (nothing left to pay for)
  #                   "Deallocate" = it's stopped and its disk kept (disk still billed)
  #   spot_max_price  -1           = pay the current Spot price, never more than
  #                                  the normal (on-demand) price
  eviction_policy = local.is_spot ? var.eviction_policy : null
  spot_max_price  = local.is_spot ? var.spot_max_price : null

  node_labels = var.node_labels
  node_taints = local.node_taints

  # Some changes (like vm_size) need a new pool. AKS builds a temporary pool
  # with this name, moves the work over, then replaces the original.
  # Not for Spot pools: AKS doesn't support surge upgrades on Spot.
  temporary_name_for_rotation = local.is_spot ? null : "tmp${substr(var.name, 0, 9)}"

  dynamic "upgrade_settings" {
    for_each = local.is_spot ? [] : [1]
    content {
      max_surge = "10%" # Add one extra node at a time during upgrades
    }
  }

  tags = local.tags

  lifecycle {
    # Checked during PLAN, before anything is sent to Azure.
    precondition {
      condition     = !(local.is_spot && var.mode == "System")
      error_message = "A Spot pool can't be a System pool: Azure could evict the nodes that run Kubernetes itself. Use mode = \"User\"."
    }
  }
}
