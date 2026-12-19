# -----------------------------------------------------------------------------
# main.tf: what this module creates.
#
# One Azure Kubernetes Service (AKS) cluster:
#   - Control plane: the "brain" (Kubernetes API, scheduler). Run by Azure.
#     Free on the Free tier.
#   - Nodes: virtual machines in YOUR subnet that run your containers. Billed.
#
# It runs as YOUR user-assigned managed identity, places nodes in YOUR subnet,
# and uses Entra ID for sign-in. No passwords anywhere.
#
# !! Project rule: this module is written and tested now, but the cluster is
# !! NOT created in Azure until presentation time (it costs money per hour).
# -----------------------------------------------------------------------------

# DATA SOURCE: reads information from Azure WITHOUT creating anything.
# Here: which Kubernetes versions AKS supports right now in this region.
# Used below to reject an unsupported version during PLAN, with a clear
# message, instead of failing halfway through an apply.
data "azurerm_kubernetes_service_versions" "available" {
  location        = var.location
  include_preview = false # Only generally available (stable) versions
}

locals {
  tags = merge(
    { managed_by = "terraform" },
    var.tags
  )

  # Azure lists versions with patch numbers ("1.33.2"). The input is
  # MAJOR.MINOR ("1.33"), so look for any version that starts with "1.33.".
  kubernetes_version_supported = anytrue([
    for v in data.azurerm_kubernetes_service_versions.available.versions :
    v == var.kubernetes_version || startswith(v, "${var.kubernetes_version}.")
  ])

  # service_cidr and dns_service_ip must be set together (or both left null).
  service_network_pair_ok = (var.service_cidr == null) == (var.dns_service_ip == null)

  # The DNS service IP must be inside the service range. Compare the network
  # address of the IP (with the range's prefix length) to the range itself.
  dns_service_ip_in_range = (
    var.service_cidr == null || var.dns_service_ip == null
    ? true
    : try(cidrhost("${var.dns_service_ip}/${split("/", var.service_cidr)[1]}", 0) == cidrhost(var.service_cidr, 0), false)
  )
}

resource "azurerm_kubernetes_cluster" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  dns_prefix          = var.dns_prefix
  kubernetes_version  = var.kubernetes_version
  sku_tier            = var.sku_tier

  # Upgrades: AKS applies Kubernetes patch versions (1.33.x) and node OS
  # security updates automatically. Minor upgrades (1.33 -> 1.34) are done
  # on purpose by changing kubernetes_version.
  automatic_upgrade_channel = "patch"
  node_os_upgrade_channel   = "NodeImage"

  # The cluster runs as YOUR managed identity (no secrets). Because it's
  # user-assigned, its permissions (e.g. Network Contributor on the subnet)
  # can be granted BEFORE the cluster is created.
  identity {
    type         = "UserAssigned"
    identity_ids = [var.identity_id]
  }

  # --- Sign-in and permissions: Entra ID + Azure RBAC -----------------------
  role_based_access_control_enabled = true
  local_account_disabled            = var.local_account_disabled

  azure_active_directory_role_based_access_control {
    azure_rbac_enabled     = true # Kubernetes permissions come from Azure role assignments
    admin_group_object_ids = var.admin_group_object_ids
  }

  # Lets pods sign in to Azure as a managed identity (workload identity),
  # instead of storing secrets in Kubernetes. Free.
  oidc_issuer_enabled       = true
  workload_identity_enabled = true

  # --- Nodes -----------------------------------------------------------------
  default_node_pool {
    name            = var.node_pool_name
    vm_size         = var.node_vm_size
    node_count      = var.node_count
    os_disk_size_gb = var.os_disk_size_gb
    os_disk_type    = var.os_disk_type
    vnet_subnet_id  = var.subnet_id # YOUR custom VNet subnet (brief, Section 7)

    # A fixed number of nodes (no autoscaler), so the cost never grows by itself.
    auto_scaling_enabled = false

    # true = system pods only (taint CriticalAddonsOnly=true:NoSchedule).
    only_critical_addons_enabled = var.only_critical_addons_enabled

    # Some changes (like vm_size) need a new pool. AKS builds a temporary pool
    # with this name, moves the work over, then replaces the original.
    temporary_name_for_rotation = "tmprotate"

    upgrade_settings {
      max_surge = "10%" # Add one extra node at a time during upgrades
    }

    tags = local.tags
  }

  # --- Networking --------------------------------------------------------------
  network_profile {
    network_plugin      = "azure"   # Azure CNI: nodes get IPs from your subnet
    network_plugin_mode = "overlay" # Pods get IPs from a private range, saving subnet IPs
    network_data_plane  = "cilium"  # Modern, fast networking engine (eBPF)
    network_policy      = "cilium"  # Lets Kubernetes NetworkPolicies limit pod-to-pod traffic
    load_balancer_sku   = "standard"
    outbound_type       = "loadBalancer"

    pod_cidr       = var.pod_cidr
    service_cidr   = var.service_cidr
    dns_service_ip = var.dns_service_ip
  }

  # Only added when IP ranges are given ("dynamic" = optional block).
  dynamic "api_server_access_profile" {
    for_each = length(var.api_server_authorized_ip_ranges) > 0 ? [1] : []
    content {
      authorized_ip_ranges = var.api_server_authorized_ip_ranges
    }
  }

  # Only added when a Log Analytics workspace is given.
  dynamic "oms_agent" {
    for_each = var.log_analytics_workspace_id == null ? [] : [1]
    content {
      log_analytics_workspace_id      = var.log_analytics_workspace_id
      msi_auth_for_monitoring_enabled = true # Managed identity, no workspace key
    }
  }

  tags = local.tags

  lifecycle {
    # Checked during PLAN, before anything is sent to Azure.
    precondition {
      condition     = local.kubernetes_version_supported
      error_message = "Kubernetes ${var.kubernetes_version} is not supported by AKS in ${var.location}. Supported versions: ${join(", ", data.azurerm_kubernetes_service_versions.available.versions)}."
    }

    precondition {
      condition     = local.service_network_pair_ok
      error_message = "Set service_cidr and dns_service_ip together, or leave both null."
    }

    precondition {
      condition     = local.dns_service_ip_in_range
      error_message = "dns_service_ip must be inside service_cidr."
    }
  }
}
