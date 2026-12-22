# -----------------------------------------------------------------------------
# Unit tests for the helm-release module. Run with:  terraform test
#
# A mock provider stands in for the cluster: nothing is installed and no
# cluster is needed. These tests check OUR logic (inputs, validation).
# -----------------------------------------------------------------------------

mock_provider "helm" {}

variables {
  name          = "argocd"
  namespace     = "argocd"
  repository    = "https://argoproj.github.io/argo-helm"
  chart         = "argo-cd"
  chart_version = "9.1.0"
  values        = ["server:\n  replicas: 1\n"]
}

# --- Things that should WORK -------------------------------------------------

run "release_from_inputs" {
  command = plan

  assert {
    condition = (
      helm_release.this.name == "argocd" &&
      helm_release.this.namespace == "argocd" &&
      helm_release.this.repository == "https://argoproj.github.io/argo-helm" &&
      helm_release.this.chart == "argo-cd"
    )
    error_message = "Name, namespace, repository and chart should come from the inputs."
  }

  assert {
    condition     = helm_release.this.version == "9.1.0"
    error_message = "The chart version should be exactly the pinned input."
  }

  assert {
    condition     = tolist(helm_release.this.values) == tolist(["server:\n  replicas: 1\n"])
    error_message = "Values should be passed through unchanged."
  }
}

run "safe_defaults" {
  command = plan

  assert {
    condition     = helm_release.this.create_namespace && helm_release.this.atomic && helm_release.this.wait
    error_message = "By default: create the namespace, roll back on failure, wait for pods."
  }

  assert {
    condition     = helm_release.this.timeout == 600 && helm_release.this.max_history == 5
    error_message = "Default timeout 600 s and a short history of 5."
  }
}

run "outputs" {
  command = apply

  assert {
    condition     = output.name == "argocd" && output.namespace == "argocd" && output.chart_version == "9.1.0"
    error_message = "Outputs should report name, namespace and chart version."
  }
}

run "prerelease_version_is_allowed" {
  command = plan

  variables {
    chart_version = "1.0.0-rc.1"
  }
}

# --- Things that should FAIL -------------------------------------------------

run "version_range_is_rejected" {
  command = plan

  variables {
    chart_version = "~> 9.1"
  }

  expect_failures = [var.chart_version]
}

run "latest_is_rejected" {
  command = plan

  variables {
    chart_version = "latest"
  }

  expect_failures = [var.chart_version]
}

run "http_repository_is_rejected" {
  command = plan

  variables {
    repository = "http://charts.example.com"
  }

  expect_failures = [var.repository]
}

run "bad_name_is_rejected" {
  command = plan

  variables {
    name = "Argo_CD"
  }

  expect_failures = [var.name]
}

run "bad_namespace_is_rejected" {
  command = plan

  variables {
    namespace = "-monitoring"
  }

  expect_failures = [var.namespace]
}

run "timeout_out_of_range_is_rejected" {
  command = plan

  variables {
    timeout = 10
  }

  expect_failures = [var.timeout]
}
