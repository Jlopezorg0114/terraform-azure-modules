# -----------------------------------------------------------------------------
# Unit tests for the kubernetes-cluster (AKS) module. Run with: terraform test
#
# A mock provider stands in for Azure: no login is needed and NOTHING is
# created (so no AKS costs). These tests check OUR logic: secure defaults,
# validation, preconditions (including the data-source version check),
# optional blocks, tags and outputs.
# -----------------------------------------------------------------------------

mock_provider "azurerm" {
  # The DATA SOURCE normally asks Azure which versions are supported. In
  # tests it returns this fixed list instead.
  mock_data "azurerm_kubernetes_service_versions" {
    defaults = {
      versions       = ["1.32.6", "1.33.2", "1.34.0"]
      latest_version = "1.34.0"
    }
  }

  mock_resource "azurerm_kubernetes_cluster" {
    defaults = {
      id                         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.ContainerService/managedClusters/aks-test"
      fqdn                       = "aks-test-abc123.hcp.eastus2.azmk8s.io"
      oidc_issuer_url            = "https://eastus2.oic.prod-aks.azure.com/00000000-0000-0000-0000-000000000000/11111111-1111-1111-1111-111111111111/"
      current_kubernetes_version = "1.33.2"
    }
  }
}

variables {
  name                = "aks-test"
  resource_group_name = "rg-test"
  location            = "eastus2"
  dns_prefix          = "aks-test"
  kubernetes_version  = "1.33"
  subnet_id           = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test/subnets/snet-aks"
  identity_id         = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id-aks-test"
  node_vm_size        = "Standard_B2s"
}

# --- Things that should WORK -------------------------------------------------

run "secure_and_cheap_defaults" {
  command = plan

  assert {
    condition     = azurerm_kubernetes_cluster.this.sku_tier == "Free" && azurerm_kubernetes_cluster.this.default_node_pool[0].node_count == 1
    error_message = "Defaults should be the cheapest: Free tier, 1 node."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.identity[0].type == "UserAssigned" && azurerm_kubernetes_cluster.this.identity[0].identity_ids == toset([var.identity_id])
    error_message = "The cluster should run as the given user-assigned identity."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.default_node_pool[0].vnet_subnet_id == var.subnet_id
    error_message = "Nodes should be placed in the given (custom VNet) subnet."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.local_account_disabled == true && azurerm_kubernetes_cluster.this.azure_active_directory_role_based_access_control[0].azure_rbac_enabled == true
    error_message = "Local accounts should be off and Entra ID + Azure RBAC on."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.oidc_issuer_enabled == true && azurerm_kubernetes_cluster.this.workload_identity_enabled == true
    error_message = "OIDC issuer and workload identity should be on."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.network_profile[0].network_plugin == "azure" && azurerm_kubernetes_cluster.this.network_profile[0].network_plugin_mode == "overlay" && azurerm_kubernetes_cluster.this.network_profile[0].network_policy == "cilium"
    error_message = "Networking should be Azure CNI Overlay with Cilium network policy."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.automatic_upgrade_channel == "patch" && azurerm_kubernetes_cluster.this.node_os_upgrade_channel == "NodeImage"
    error_message = "Patch and node OS security updates should be automatic."
  }

  assert {
    condition     = length(azurerm_kubernetes_cluster.this.oms_agent) == 0 && length(azurerm_kubernetes_cluster.this.api_server_access_profile) == 0
    error_message = "Monitoring and API IP restrictions should be off unless inputs are given."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.tags == tomap({ managed_by = "terraform" })
    error_message = "With no tags, only managed_by = terraform should be set."
  }
}

run "merges_caller_tags" {
  command = plan

  variables {
    tags = { environment = "dev" }
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.tags == tomap({ managed_by = "terraform", environment = "dev" })
    error_message = "Caller tags should be merged with managed_by = terraform."
  }
}

run "accepts_custom_service_network" {
  command = plan

  variables {
    service_cidr   = "10.100.0.0/16"
    dns_service_ip = "10.100.0.10"
    pod_cidr       = "10.200.0.0/16"
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.network_profile[0].service_cidr == "10.100.0.0/16"
    error_message = "service_cidr should be passed to the network profile."
  }
}

run "adds_api_ip_restrictions_when_given" {
  command = plan

  variables {
    api_server_authorized_ip_ranges = ["203.0.113.10/32"]
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.api_server_access_profile[0].authorized_ip_ranges == toset(["203.0.113.10/32"])
    error_message = "Authorized IP ranges should be set on the API server."
  }
}

run "adds_monitoring_when_workspace_given" {
  command = plan

  variables {
    log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.OperationalInsights/workspaces/log-test"
  }

  assert {
    condition     = length(azurerm_kubernetes_cluster.this.oms_agent) == 1
    error_message = "Monitoring should be added when a workspace ID is given."
  }
}

run "default_pool_managed_disk_no_autoscaler_no_taint" {
  command = plan

  assert {
    condition     = azurerm_kubernetes_cluster.this.default_node_pool[0].os_disk_type == "Managed" && azurerm_kubernetes_cluster.this.default_node_pool[0].auto_scaling_enabled == false
    error_message = "By default the pool should use a Managed OS disk and a fixed node count (no autoscaler)."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.default_node_pool[0].only_critical_addons_enabled == false
    error_message = "By default the pool should accept app pods (no CriticalAddonsOnly taint)."
  }
}

run "system_only_pool_with_small_disk" {
  command = plan

  variables {
    node_vm_size                 = "Standard_D2pls_v7"
    os_disk_size_gb              = 30
    only_critical_addons_enabled = true
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.default_node_pool[0].only_critical_addons_enabled == true
    error_message = "only_critical_addons_enabled should reach the default pool (taint CriticalAddonsOnly=true:NoSchedule)."
  }

  assert {
    condition     = azurerm_kubernetes_cluster.this.default_node_pool[0].os_disk_size_gb == 30 && azurerm_kubernetes_cluster.this.default_node_pool[0].vm_size == "Standard_D2pls_v7"
    error_message = "The pool should use the given VM size and a 30 GB OS disk."
  }
}

# --- Things that should FAIL -------------------------------------------------

# Data source + precondition: 1.20 is not in the supported list.
run "rejects_unsupported_kubernetes_version" {
  command = plan

  variables {
    kubernetes_version = "1.20"
  }

  expect_failures = [azurerm_kubernetes_cluster.this]
}

run "rejects_patch_version" {
  command = plan

  variables {
    kubernetes_version = "1.33.2"
  }

  expect_failures = [var.kubernetes_version]
}

run "rejects_bad_cluster_name" {
  command = plan

  variables {
    name = "-aks-test"
  }

  expect_failures = [var.name]
}

run "rejects_dns_prefix_with_underscore" {
  command = plan

  variables {
    dns_prefix = "aks_test"
  }

  expect_failures = [var.dns_prefix]
}

run "rejects_lowercase_sku_tier" {
  command = plan

  variables {
    sku_tier = "free"
  }

  expect_failures = [var.sku_tier]
}

run "rejects_subnet_name_instead_of_id" {
  command = plan

  variables {
    subnet_id = "snet-aks"
  }

  expect_failures = [var.subnet_id]
}

run "rejects_wrong_type_of_identity_id" {
  command = plan

  variables {
    identity_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.Network/virtualNetworks/vnet-test"
  }

  expect_failures = [var.identity_id]
}

run "rejects_node_pool_name_too_long" {
  command = plan

  variables {
    node_pool_name = "systempool123" # 13 characters
  }

  expect_failures = [var.node_pool_name]
}

run "rejects_short_vm_size" {
  command = plan

  variables {
    node_vm_size = "B2s"
  }

  expect_failures = [var.node_vm_size]
}

run "rejects_zero_nodes" {
  command = plan

  variables {
    node_count = 0
  }

  expect_failures = [var.node_count]
}

run "rejects_tiny_os_disk" {
  command = plan

  variables {
    os_disk_size_gb = 10
  }

  expect_failures = [var.os_disk_size_gb]
}

run "rejects_misaligned_service_cidr" {
  command = plan

  variables {
    service_cidr   = "10.100.5.0/16"
    dns_service_ip = "10.100.0.10"
  }

  expect_failures = [var.service_cidr]
}

run "rejects_service_cidr_without_dns_ip" {
  command = plan

  variables {
    service_cidr = "10.100.0.0/16"
  }

  expect_failures = [azurerm_kubernetes_cluster.this]
}

run "rejects_dns_ip_outside_service_cidr" {
  command = plan

  variables {
    service_cidr   = "10.100.0.0/16"
    dns_service_ip = "10.0.0.10"
  }

  expect_failures = [azurerm_kubernetes_cluster.this]
}

run "rejects_api_range_that_is_not_cidr" {
  command = plan

  variables {
    api_server_authorized_ip_ranges = ["my-office"]
  }

  expect_failures = [var.api_server_authorized_ip_ranges]
}

run "rejects_admin_group_name_instead_of_id" {
  command = plan

  variables {
    admin_group_object_ids = ["aks-admins"]
  }

  expect_failures = [var.admin_group_object_ids]
}

run "rejects_bad_workspace_id" {
  command = plan

  variables {
    log_analytics_workspace_id = "log-test"
  }

  expect_failures = [var.log_analytics_workspace_id]
}

run "rejects_unknown_os_disk_type" {
  command = plan

  variables {
    os_disk_type = "managed"
  }

  expect_failures = [var.os_disk_type]
}

# --- Outputs -----------------------------------------------------------------

run "outputs" {
  command = apply

  # Not tested here: kubelet_identity_object_id. kubelet_identity is a nested
  # block that Azure fills in, and the mock provider can't invent values for
  # nested blocks (not even with override_resource). The output uses one(),
  # so it is null instead of crashing until the cluster exists. The real
  # value is proven by the dev deployment (AcrPull role assignment).

  assert {
    condition     = output.id == "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test/providers/Microsoft.ContainerService/managedClusters/aks-test"
    error_message = "The id output should be the cluster's resource ID."
  }

  assert {
    condition     = output.supported_kubernetes_versions == tolist(["1.32.6", "1.33.2", "1.34.0"])
    error_message = "supported_kubernetes_versions should come from the data source."
  }
}
