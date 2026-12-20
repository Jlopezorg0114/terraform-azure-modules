# terraform-azure-modules

[![CI](https://github.com/Jlopezorg0114/terraform-azure-modules/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Jlopezorg0114/terraform-azure-modules/actions/workflows/ci.yml)

Reusable Terraform modules for Azure (networking, AKS, storage, etc.). Versioned with git tags and used by `terraform-azure-live`.

## Provider lock files

`.terraform.lock.hcl` is **not committed** in this repository (it is listed in `.gitignore`).

A lock file records the exact provider version (for example azurerm 4.81.0) that `terraform init` chose. Terraform only uses the lock file of the configuration you deploy from, which is `terraform-azure-live`, and ignores lock files inside modules. So:

- **Here (modules):** each module states a version range (`azurerm ~> 4.0`), and CI tests it against the newest version in that range.
- **In `terraform-azure-live`:** lock files **are committed**, because they decide which provider version is actually deployed.

## Testing

Each module has unit tests in `modules/<name>/tests/*.tftest.hcl`, run with Terraform's built-in test framework:

```
cd modules/<name>
terraform init -backend=false
terraform test
```

The tests use a **mock provider** (`mock_provider "azurerm" {}`): a fake Azure, so they need no login, create nothing and cost nothing. They check the module's own logic:

- valid inputs produce the expected resource and outputs
- the `managed_by = "terraform"` tag is merged with the caller's tags
- invalid inputs are rejected by variable validation (`expect_failures`)

**What they don't prove:** that Azure accepts the resources. Integration tests that create real resources are not used, because in this project Azure resources are created only by the GitHub Actions pipeline. Real-world behaviour is verified by the dev deployment in `terraform-azure-live`.

Every new module ships with tests, and CI runs `terraform test` for every module.

## Troubleshooting

| Error | Cause | Fix |
|---|---|---|
| Test assertion: "LHS and RHS are of different types" | `{...}` is an object, not a map; `[...]` is a tuple, not a list | Compare with `tomap()` / `tolist()` |
| Plan crashes: "collection has no elements" (e.g. `kubelet_identity[0]`) | The list is empty until the resource exists | Use `one(...)` for zero-or-one values |
| A test fails on an ID made up by `mock_provider` | Random mock values aren't valid Azure IDs | Give mocks realistic fixed values (`mock_resource ... defaults`) |
| TFLint / Trivy findings in CI | Real issues (e.g. open API access, no `prevent_destroy`) | Fix, or accept in `.trivyignore.yaml` **with a written reason** |
| `Required plugins are not installed` after a provider update | The lock file lacks a platform's checksums | `terraform providers lock -platform=darwin_arm64 -platform=linux_amd64`, commit `.terraform.lock.hcl` |
| A new module version isn't picked up by the live repo | The live repo pins `?ref=vX.Y.Z` | Tag and release first, then bump `module_version` in the live repo |

## CI

`.github/workflows/ci.yml` runs on every pull request into `main`, on `main` after a merge, and on demand ("Run workflow" in the Actions tab). It needs no Azure login and creates nothing.

| Job | What it checks | Tool |
|---|---|---|
| Format check | Every `.tf` file is formatted the standard way | `terraform fmt -check -recursive` |
| Validate & test | Each module is valid and its unit tests pass (one parallel job per module, found automatically) | `terraform validate`, `terraform test` |
| Lint | Mistakes and bad practices `validate` doesn't catch | [TFLint](https://github.com/terraform-linters/tflint) + azurerm ruleset, configured in `.tflint.hcl` |
| Security scan | Insecure settings; HIGH and CRITICAL findings fail the run | [Trivy](https://github.com/aquasecurity/trivy) config scan |
| All checks passed | One summary result, suitable as the single required check | - |

**Accepted security findings** are listed in `.trivyignore.yaml`, each with the reason it's accepted.

**Security of the pipeline itself:**

- The workflow has read-only permissions (`contents: read`).
- Every action is pinned to a full commit SHA, not a movable tag.
- Terraform, TFLint and Trivy versions are pinned in the workflow's `env` block.

Run the same checks locally (TFLint and Trivy must be installed):

```
terraform fmt -check -recursive
tflint --init && tflint --recursive --config "$(pwd)/.tflint.hcl"
trivy config --severity HIGH,CRITICAL --ignorefile .trivyignore.yaml .
```
