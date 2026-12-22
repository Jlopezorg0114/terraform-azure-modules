# -----------------------------------------------------------------------------
# versions.tf: what this module needs in order to run.
# Same as every module in this repo: no provider block, the caller sets it.
# The caller's helm provider must point at the cluster (host, CA, kubelogin).
# -----------------------------------------------------------------------------

terraform {
  required_version = ">= 1.5" # Oldest Terraform version this module supports

  required_providers {
    helm = {
      source  = "hashicorp/helm" # Installs Helm charts into a Kubernetes cluster
      version = "~> 3.0"         # Any 3.x version, never 4.0 (breaking changes)
    }
  }
}
