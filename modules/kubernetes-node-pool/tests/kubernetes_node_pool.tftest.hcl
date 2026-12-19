# -----------------------------------------------------------------------------
# Unit tests for the kubernetes-node-pool module. Run with: terraform test
#
# A mock provider stands in for Azure: no login is needed and NOTHING is
# created (so no costs). These tests check OUR logic: defaults, Spot
# settings and the Spot taint, validation, the precondition and outputs.
# -----------------------------------------------------------------------------

mock_provider "azurerm" {
  mock_resource "azurerm_kubernetes_cluster_node_pool" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.ContainerService/managedClusters/aks-test/agentPools/apppool"
    }
  }
}

variables {
  name                  = "apppool"
  kubernetes_cluster_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.ContainerService/managedClusters/aks-test"
  subnet_id             = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test/subnets/snet-aks"
  vm_size               = "Standard_D2pls_v7"
}

# --- Things that should WORK -------------------------------------------------

run "regular_user_pool_defaults" {
  command = plan

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.this.mode == "User" && azurerm_kubernetes_cluster_node_pool.this.priority == "Regular"
    error_message = "Defaults should be a Regular (non-Spot) User pool."
  }

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.this.node_count == 1 && azurerm_kubernetes_cluster_node_pool.this.auto_scaling_enabled == false
    error_message = "Defaults should be 1 node and no autoscaler."
  }

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.this.os_disk_type == "Managed" && azurerm_kubernetes_cluster_node_pool.this.vnet_subnet_id == var.subnet_id
    error_message = "Nodes should use a Managed OS disk and the given subnet."
  }

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.this.eviction_policy == null && azurerm_kubernetes_cluster_node_pool.this.spot_max_price == null
    error_message = "A Regular pool must not set Spot-only settings."
  }

  assert {
    condition     = length(azurerm_kubernetes_cluster_node_pool.this.node_taints) == 0
    error_message = "A Regular pool with no taints given should have none."
  }

  assert {
    condition     = length(azurerm_kubernetes_cluster_node_pool.this.upgrade_settings) == 1 && azurerm_kubernetes_cluster_node_pool.this.temporary_name_for_rotation == "tmpapppool"
    error_message = "A Regular pool should have surge upgrades and a rotation name."
  }

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.this.tags["managed_by"] == "terraform"
    error_message = "managed_by = terraform should always be tagged."
  }
}

run "spot_pool" {
  command = plan

  variables {
    priority        = "Spot"
    eviction_policy = "Delete"
    spot_max_price  = -1
    os_disk_size_gb = 30
  }

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.this.priority == "Spot" && azurerm_kubernetes_cluster_node_pool.this.eviction_policy == "Delete" && azurerm_kubernetes_cluster_node_pool.this.spot_max_price == -1
    error_message = "Spot settings should reach the pool: Spot, Delete, max price -1."
  }

  assert {
    condition     = contains(azurerm_kubernetes_cluster_node_pool.this.node_taints, "kubernetes.azure.com/scalesetpriority=spot:NoSchedule")
    error_message = "A Spot pool should carry the Spot taint AKS adds, so plans show no drift."
  }

  assert {
    condition     = length(azurerm_kubernetes_cluster_node_pool.this.upgrade_settings) == 0 && azurerm_kubernetes_cluster_node_pool.this.temporary_name_for_rotation == null
    error_message = "A Spot pool should not set surge upgrades or a rotation name (AKS doesn't support them for Spot)."
  }

  assert {
    condition     = azurerm_kubernetes_cluster_node_pool.this.os_disk_size_gb == 30
    error_message = "os_disk_size_gb should reach the pool."
  }
}

run "spot_taint_not_duplicated" {
  command = plan

  variables {
    priority    = "Spot"
    node_taints = ["kubernetes.azure.com/scalesetpriority=spot:NoSchedule", "workload=app:NoSchedule"]
  }

  assert {
    condition     = length(azurerm_kubernetes_cluster_node_pool.this.node_taints) == 2
    error_message = "The Spot taint should appear once, next to the taints given."
  }
}

# --- Things that should FAIL -------------------------------------------------

run "rejects_spot_system_pool" {
  command = plan

  variables {
    mode     = "System"
    priority = "Spot"
  }

  expect_failures = [azurerm_kubernetes_cluster_node_pool.this]
}

run "rejects_bad_name" {
  command = plan

  variables {
    name = "app-pool"
  }

  expect_failures = [var.name]
}

run "rejects_lowercase_priority" {
  command = plan

  variables {
    priority = "spot"
  }

  expect_failures = [var.priority]
}

run "rejects_unknown_eviction_policy" {
  command = plan

  variables {
    eviction_policy = "Stop"
  }

  expect_failures = [var.eviction_policy]
}

run "rejects_zero_spot_price" {
  command = plan

  variables {
    spot_max_price = 0
  }

  expect_failures = [var.spot_max_price]
}

run "rejects_small_os_disk" {
  command = plan

  variables {
    os_disk_size_gb = 20
  }

  expect_failures = [var.os_disk_size_gb]
}

run "rejects_bad_taint" {
  command = plan

  variables {
    node_taints = ["workload=app"]
  }

  expect_failures = [var.node_taints]
}

run "rejects_bad_cluster_id" {
  command = plan

  variables {
    kubernetes_cluster_id = "aks-test"
  }

  expect_failures = [var.kubernetes_cluster_id]
}

# --- Outputs -----------------------------------------------------------------

run "outputs" {
  command = apply # With the mock provider, "apply" creates nothing real

  assert {
    condition     = output.name == "apppool" && output.priority == "Regular" && endswith(output.id, "/agentPools/apppool")
    error_message = "Outputs should return the pool's name, priority and ID."
  }
}
