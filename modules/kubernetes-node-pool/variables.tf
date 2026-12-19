# -----------------------------------------------------------------------------
# variables.tf: the inputs of this module.
# -----------------------------------------------------------------------------

variable "name" {
  description = "Name of the node pool. 1-12 lowercase letters and numbers, starting with a letter."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{0,11}$", var.name))
    error_message = "name must be 1-12 lowercase letters and numbers, starting with a letter."
  }
}

variable "kubernetes_cluster_id" {
  description = "ID of the existing AKS cluster to add this pool to."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.ContainerService/managedClusters/[^/]+$", var.kubernetes_cluster_id))
    error_message = "kubernetes_cluster_id must be a full AKS cluster ID (/subscriptions/.../providers/Microsoft.ContainerService/managedClusters/<name>)."
  }
}

variable "subnet_id" {
  description = "ID of the subnet for the nodes. Use the cluster's own subnet."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.subnet_id))
    error_message = "subnet_id must be a full subnet ID (/subscriptions/.../virtualNetworks/<vnet>/subnets/<subnet>)."
  }
}

variable "mode" {
  description = "\"User\" (for apps, the usual choice) or \"System\" (for Kubernetes' own pods)."
  type        = string
  default     = "User"

  validation {
    condition     = contains(["User", "System"], var.mode)
    error_message = "mode must be exactly \"User\" or \"System\" (case-sensitive)."
  }
}

# No default: this is the main cost of the pool.
variable "vm_size" {
  description = "VM size for each node, e.g. \"Standard_D2pls_v7\". AKS needs at least 2 vCPUs and 4 GB of memory. This is the main cost of the pool."
  type        = string

  validation {
    condition     = can(regex("^Standard_[A-Za-z0-9_]+$", var.vm_size))
    error_message = "vm_size must be a full Azure VM size name starting with \"Standard_\", e.g. \"Standard_D2pls_v7\"."
  }
}

variable "node_count" {
  description = "Number of nodes (0-100). Fixed: there is no autoscaler."
  type        = number
  default     = 1

  validation {
    condition     = var.node_count >= 0 && var.node_count <= 100 && floor(var.node_count) == var.node_count
    error_message = "node_count must be a whole number from 0 to 100."
  }
}

variable "os_disk_size_gb" {
  description = "OS disk size in GB for each node (30-2048). null uses Azure's default (128 GB)."
  type        = number
  default     = null

  validation {
    condition     = var.os_disk_size_gb == null || try(var.os_disk_size_gb >= 30 && var.os_disk_size_gb <= 2048 && floor(var.os_disk_size_gb) == var.os_disk_size_gb, false)
    error_message = "os_disk_size_gb must be null or a whole number from 30 to 2048."
  }
}

variable "os_disk_type" {
  description = "OS disk type: \"Managed\" or \"Ephemeral\" (needs a VM size with a large enough local disk)."
  type        = string
  default     = "Managed"

  validation {
    condition     = contains(["Managed", "Ephemeral"], var.os_disk_type)
    error_message = "os_disk_type must be exactly \"Managed\" or \"Ephemeral\" (case-sensitive)."
  }
}

# --- Price model ---------------------------------------------------------------

variable "priority" {
  description = "\"Regular\" (normal price, never evicted) or \"Spot\" (big discount, Azure can evict the nodes at any time)."
  type        = string
  default     = "Regular"

  validation {
    condition     = contains(["Regular", "Spot"], var.priority)
    error_message = "priority must be exactly \"Regular\" or \"Spot\" (case-sensitive)."
  }
}

variable "eviction_policy" {
  description = "Spot only: what happens to an evicted node. \"Delete\" (nothing left to pay for) or \"Deallocate\" (stopped, disk kept and billed)."
  type        = string
  default     = "Delete"

  validation {
    condition     = contains(["Delete", "Deallocate"], var.eviction_policy)
    error_message = "eviction_policy must be exactly \"Delete\" or \"Deallocate\" (case-sensitive)."
  }
}

variable "spot_max_price" {
  description = "Spot only: the most to pay per hour in US dollars. -1 = never more than the normal (on-demand) price, and never evicted because of price."
  type        = number
  default     = -1

  validation {
    condition     = var.spot_max_price == -1 || var.spot_max_price > 0
    error_message = "spot_max_price must be -1 or a price above 0."
  }
}

# --- Scheduling ------------------------------------------------------------------

variable "node_labels" {
  description = "Kubernetes labels for the nodes, e.g. { workload = \"app\" }. Pods can pick these nodes with a nodeSelector."
  type        = map(string)
  default     = {}
}

variable "node_taints" {
  description = "Kubernetes taints for the nodes, e.g. [\"workload=app:NoSchedule\"]. Spot pools always also get kubernetes.azure.com/scalesetpriority=spot:NoSchedule."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for t in var.node_taints : can(regex("^[^=:]+(=[^:]*)?:(NoSchedule|PreferNoSchedule|NoExecute)$", t))])
    error_message = "Each taint must look like key=value:Effect, with Effect NoSchedule, PreferNoSchedule or NoExecute."
  }
}

variable "tags" {
  description = "Extra tags for the node VMs. managed_by = terraform is always added."
  type        = map(string)
  default     = {}
}
