# -----------------------------------------------------------------------------
# variables.tf: the inputs of this module.
# -----------------------------------------------------------------------------

variable "name" {
  description = "Release name, e.g. \"argocd\". Lowercase letters, digits and '-', at most 53 characters (Helm's limit)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]([-a-z0-9]*[a-z0-9])?$", var.name)) && length(var.name) <= 53
    error_message = "name must be lowercase letters, digits and '-', start and end with a letter or digit, at most 53 characters."
  }
}

variable "namespace" {
  description = "Kubernetes namespace to install into, e.g. \"argocd\"."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]([-a-z0-9]*[a-z0-9])?$", var.namespace)) && length(var.namespace) <= 63
    error_message = "namespace must be a valid Kubernetes name (lowercase letters, digits, '-', at most 63 characters)."
  }
}

variable "create_namespace" {
  description = "Create the namespace if it doesn't exist."
  type        = bool
  default     = true
}

variable "repository" {
  description = "HTTPS URL of the chart repository, e.g. \"https://argoproj.github.io/argo-helm\"."
  type        = string

  validation {
    condition     = startswith(var.repository, "https://")
    error_message = "repository must be an https:// URL."
  }
}

variable "chart" {
  description = "Chart name in that repository, e.g. \"argo-cd\"."
  type        = string
}

variable "chart_version" {
  description = "Exact chart version, e.g. \"9.1.0\". Required and pinned: no ranges, no \"latest\", so every apply installs the same thing."
  type        = string

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+(-[0-9A-Za-z.-]+)?$", var.chart_version))
    error_message = "chart_version must be an exact version like 1.2.3 (no ranges, no \"latest\")."
  }
}

variable "values" {
  description = "Chart values as YAML documents (later ones win). Never put secrets here: values are stored in Terraform state and Helm's release history."
  type        = list(string)
  default     = []
}

variable "atomic" {
  description = "If the install or upgrade fails, roll it back automatically."
  type        = bool
  default     = true
}

variable "wait" {
  description = "Wait until the release's pods are ready before reporting success."
  type        = bool
  default     = true
}

variable "timeout" {
  description = "Seconds to wait for the install or upgrade (and its pods, if wait is true)."
  type        = number
  default     = 600

  validation {
    condition     = var.timeout >= 60 && var.timeout <= 3600
    error_message = "timeout must be between 60 and 3600 seconds."
  }
}
