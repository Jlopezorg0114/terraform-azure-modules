# terraform-azure-modules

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
