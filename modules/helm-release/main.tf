# -----------------------------------------------------------------------------
# helm-release: installs one Helm chart into a Kubernetes cluster.
#
# Helm is Kubernetes' package manager: a "chart" is a versioned bundle of
# Kubernetes manifests with settings ("values"). Terraform installs it, keeps
# it in state, upgrades it when the version or values change, and uninstalls
# it on destroy.
#
# The caller configures the helm provider (cluster address, CA, sign-in).
# -----------------------------------------------------------------------------

resource "helm_release" "this" {
  name             = var.name
  namespace        = var.namespace
  create_namespace = var.create_namespace

  repository = var.repository
  chart      = var.chart
  version    = var.chart_version # pinned: the same chart every time

  values = var.values

  atomic  = var.atomic # a failed install/upgrade is rolled back
  wait    = var.wait
  timeout = var.timeout

  # Keep Helm's history short: each upgrade stores a copy of the release.
  max_history = 5
}
