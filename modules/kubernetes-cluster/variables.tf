# -----------------------------------------------------------------------------
# variables.tf: the inputs the caller must fill in.
#
# Size and cost settings (VM size, node count) have NO default on purpose:
# dev and prod choose them, and every billable choice is made consciously.
# -----------------------------------------------------------------------------

# --- Basics ------------------------------------------------------------------

# The cluster name, e.g. "aks-lopez-dev".
variable "name" {
  description = "Name of the AKS cluster. 1-63 characters: letters, numbers, hyphens and underscores, starting and ending with a letter or number."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9]([a-zA-Z0-9_-]{0,61}[a-zA-Z0-9])?$", var.name))
    error_message = "The name must be 1-63 characters, use only letters, numbers, hyphens or underscores, and start and end with a letter or number."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group to create the cluster in."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9._()-]{0,89}[a-zA-Z0-9_()-]$", var.resource_group_name))
    error_message = "The resource group name must be 1-90 characters, use only letters, numbers, periods, underscores, hyphens or parentheses, and must not end with a period."
  }
}

variable "location" {
  description = "Azure region for the cluster, in short form (e.g. eastus2). Must match the region of its subnet."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]+$", var.location))
    error_message = "Use the short region name in lowercase with no spaces, e.g. \"eastus2\", not \"East US 2\"."
  }
}

# The start of the cluster's API server address:
# <dns_prefix>-<random>.hcp.<region>.azmk8s.io
variable "dns_prefix" {
  description = "DNS prefix for the cluster's API server address. 1-54 characters: letters, numbers and hyphens, starting and ending with a letter or number."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9]([a-zA-Z0-9-]{0,52}[a-zA-Z0-9])?$", var.dns_prefix))
    error_message = "dns_prefix must be 1-54 characters, use only letters, numbers and hyphens, and start and end with a letter or number."
  }
}

# Kubernetes version as MAJOR.MINOR, e.g. "1.33". AKS picks the newest patch
# (1.33.x) and keeps it patched automatically (automatic_upgrade_channel =
# "patch" in main.tf). A full patch version like "1.33.2" is refused: AKS
# would patch it to 1.33.3 and Terraform would then try to go back.
# Checked against the versions Azure supports in the region (data source in
# main.tf).
variable "kubernetes_version" {
  description = "Kubernetes version as MAJOR.MINOR, e.g. \"1.33\". Must be supported by AKS in the region. Patches are applied automatically."
  type        = string

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+$", var.kubernetes_version))
    error_message = "kubernetes_version must be MAJOR.MINOR only, e.g. \"1.33\" (not \"1.33.2\"): AKS applies patch versions automatically."
  }
}

# Control plane pricing tier:
#   Free      no uptime SLA, $0 for the control plane: right for learning
#   Standard  financially backed uptime SLA (~$73/month)
#   Premium   Standard + long-term support
variable "sku_tier" {
  description = "Control plane tier: Free (no SLA, $0), Standard or Premium."
  type        = string
  default     = "Free"

  validation {
    condition     = contains(["Free", "Standard", "Premium"], var.sku_tier)
    error_message = "sku_tier must be exactly Free, Standard or Premium (case-sensitive)."
  }
}

variable "tags" {
  description = "Tags to apply to the cluster and its nodes. A managed_by = \"terraform\" tag is always added."
  type        = map(string)
  default     = {}
}

# --- Connections to other modules ------------------------------------------

# The subnet the nodes get their IP addresses from (your custom VNet, as the
# brief requires). Pass the subnet-nsg-association module's "subnet_id"
# output, so AKS is only built once the subnet's firewall is attached.
variable "subnet_id" {
  description = "ID of the subnet for the cluster's nodes. Use the subnet-nsg-association module's subnet_id output so the NSG is attached first."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.subnet_id))
    error_message = "subnet_id must be a full subnet resource ID (/subscriptions/.../resourceGroups/.../providers/Microsoft.Network/virtualNetworks/.../subnets/...), not a name or another type of ID."
  }
}

# The user-assigned managed identity the cluster runs as. Comes from the
# managed-identity module's "id" output.
variable "identity_id" {
  description = "ID of the user-assigned managed identity the cluster runs as (managed-identity module's id output)."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.ManagedIdentity/userAssignedIdentities/[^/]+$", var.identity_id))
    error_message = "identity_id must be a full user-assigned identity resource ID (/subscriptions/.../resourceGroups/.../providers/Microsoft.ManagedIdentity/userAssignedIdentities/...)."
  }
}

# --- Nodes (the virtual machines that run your containers) ------------------

variable "node_pool_name" {
  description = "Name of the default (system) node pool. 1-12 lowercase letters and numbers, starting with a letter."
  type        = string
  default     = "system"

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{0,11}$", var.node_pool_name))
    error_message = "node_pool_name must be 1-12 lowercase letters and numbers, starting with a letter."
  }
}

# The VM size of each node, e.g. "Standard_B2s" (2 vCPU, 4 GB, cheap) for dev.
# No default: this is the main cost of the cluster.
variable "node_vm_size" {
  description = "VM size for each node, e.g. \"Standard_B2s\". AKS needs at least 2 vCPUs and 4 GB of memory. This is the main cost of the cluster."
  type        = string

  validation {
    condition     = can(regex("^Standard_[A-Za-z0-9_]+$", var.node_vm_size))
    error_message = "node_vm_size must be a full Azure VM size name starting with \"Standard_\", e.g. \"Standard_B2s\"."
  }
}

# Number of nodes. 1 is enough for learning; production uses 3 or more.
variable "node_count" {
  description = "Number of nodes in the default node pool (1-100)."
  type        = number
  default     = 1

  validation {
    condition     = var.node_count >= 1 && var.node_count <= 100 && floor(var.node_count) == var.node_count
    error_message = "node_count must be a whole number from 1 to 100."
  }
}

# OS disk size in GB. null = Azure's default (128 GB). A smaller disk, e.g.
# 32, is cheaper and plenty for a small app.
variable "os_disk_size_gb" {
  description = "OS disk size in GB for each node (30-2048). null uses Azure's default (128 GB)."
  type        = number
  default     = null

  validation {
    condition     = var.os_disk_size_gb == null || try(var.os_disk_size_gb >= 30 && var.os_disk_size_gb <= 2048 && floor(var.os_disk_size_gb) == var.os_disk_size_gb, false)
    error_message = "os_disk_size_gb must be null or a whole number from 30 to 2048."
  }
}

# Managed = a normal Azure disk (works with every VM size). Ephemeral = the
# VM's own local disk: faster and free, but only for sizes with a big enough
# local or cache disk.
variable "os_disk_type" {
  description = "OS disk type for each node in the default pool: \"Managed\" or \"Ephemeral\" (needs a VM size with a large enough local disk)."
  type        = string
  default     = "Managed"

  validation {
    condition     = contains(["Managed", "Ephemeral"], var.os_disk_type)
    error_message = "os_disk_type must be exactly \"Managed\" or \"Ephemeral\" (case-sensitive)."
  }
}

# true = the default pool becomes a SYSTEM-ONLY pool: AKS adds the taint
# CriticalAddonsOnly=true:NoSchedule, so only Kubernetes' own system pods
# (DNS, metrics...) run there. Your apps then need a USER pool
# (kubernetes-node-pool module), or they have nowhere to run.
variable "only_critical_addons_enabled" {
  description = "true adds the taint CriticalAddonsOnly=true:NoSchedule to the default pool, so only system pods run there. Apps then need a user node pool."
  type        = bool
  default     = false
}

# --- Kubernetes internal networks (optional) --------------------------------
# With Azure CNI Overlay, pods and services get addresses from private ranges
# that exist ONLY inside the cluster. They must not overlap your VNet.
# null = Azure's defaults (pods 10.244.0.0/16, services 10.0.0.0/16).

variable "pod_cidr" {
  description = "Private range for pod IP addresses (inside the cluster only). null uses 10.244.0.0/16. Must not overlap the VNet."
  type        = string
  default     = null

  validation {
    condition     = var.pod_cidr == null || try(cidrsubnet(var.pod_cidr, 0, 0) == var.pod_cidr, false)
    error_message = "pod_cidr must be a valid network address in CIDR form, e.g. \"10.244.0.0/16\"."
  }
}

variable "service_cidr" {
  description = "Private range for Kubernetes service IPs. null uses 10.0.0.0/16. Set together with dns_service_ip. Must not overlap the VNet."
  type        = string
  default     = null

  validation {
    condition     = var.service_cidr == null || try(cidrsubnet(var.service_cidr, 0, 0) == var.service_cidr, false)
    error_message = "service_cidr must be a valid network address in CIDR form, e.g. \"10.0.0.0/16\"."
  }
}

variable "dns_service_ip" {
  description = "IP address of the cluster's DNS service. Must be inside service_cidr, e.g. 10.0.0.10. Set together with service_cidr."
  type        = string
  default     = null

  validation {
    condition     = var.dns_service_ip == null || can(cidrnetmask("${var.dns_service_ip}/32"))
    error_message = "dns_service_ip must be a single IPv4 address, e.g. \"10.0.0.10\"."
  }
}

# --- Access and security -----------------------------------------------------

# Public IP ranges allowed to reach the Kubernetes API (kubectl). Empty = any
# IP may try, but every request still needs Entra ID sign-in and a role.
# GitHub-hosted runners have changing IPs, so this usually stays empty unless
# self-hosted runners are used.
variable "api_server_authorized_ip_ranges" {
  description = "CIDR ranges allowed to reach the Kubernetes API, e.g. [\"203.0.113.10/32\"]. Empty = not restricted by IP (Entra ID sign-in is still required)."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for r in var.api_server_authorized_ip_ranges : can(cidrhost(r, 0))])
    error_message = "Each entry must be an IPv4 CIDR range, e.g. \"203.0.113.10/32\"."
  }
}

# Entra ID groups whose members are cluster admins.
variable "admin_group_object_ids" {
  description = "Object IDs (GUIDs) of Entra ID groups whose members get full admin access to the cluster."
  type        = list(string)
  default     = []

  validation {
    condition = alltrue([
      for id in var.admin_group_object_ids :
      can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", id))
    ])
    error_message = "Each admin group must be an object ID (GUID), not a group name."
  }
}

# Local accounts are a built-in admin certificate that bypasses Entra ID.
# Off by default: everyone signs in with Entra ID and gets only their role.
variable "local_account_disabled" {
  description = "Disable the built-in local admin account so every user must sign in with Entra ID. Default true."
  type        = bool
  default     = true
}

# Optional: send container logs and metrics to a Log Analytics workspace.
# Off (null) by default, because log ingestion is billed per GB.
variable "log_analytics_workspace_id" {
  description = "ID of a Log Analytics workspace for Container Insights monitoring. null = monitoring off (no log costs)."
  type        = string
  default     = null

  validation {
    condition     = var.log_analytics_workspace_id == null || can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.OperationalInsights/workspaces/[^/]+$", var.log_analytics_workspace_id))
    error_message = "log_analytics_workspace_id must be null or a full Log Analytics workspace resource ID (/subscriptions/.../resourceGroups/.../providers/Microsoft.OperationalInsights/workspaces/...)."
  }
}
