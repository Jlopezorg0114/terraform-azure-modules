# -----------------------------------------------------------------------------
# outputs.tf: values this module hands back. Never the values themselves:
# they can contain settings that shouldn't be printed.
# -----------------------------------------------------------------------------

output "name" {
  description = "The release name."
  value       = helm_release.this.name
}

output "namespace" {
  description = "The namespace the release is installed in."
  value       = helm_release.this.namespace
}

output "chart_version" {
  description = "The chart version that is installed."
  value       = helm_release.this.version
}

output "status" {
  description = "The release status reported by Helm, e.g. \"deployed\"."
  value       = helm_release.this.status
}
