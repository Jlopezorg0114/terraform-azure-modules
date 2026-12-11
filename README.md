# terraform-azure-modules

Reusable Terraform modules for Azure (networking, AKS, storage, etc.). Versioned with git tags and used by `terraform-azure-live`.

## Provider lock files

`.terraform.lock.hcl` is **not committed** in this repository (it is listed in `.gitignore`).

A lock file records the exact provider version (for example azurerm 4.81.0) that `terraform init` chose. Terraform only uses the lock file of the configuration you deploy from, which is `terraform-azure-live`, and ignores lock files inside modules. So:

- **Here (modules):** each module states a version range (`azurerm ~> 4.0`), and CI tests it against the newest version in that range.
- **In `terraform-azure-live`:** lock files **are committed**, because they decide which provider version is actually deployed.
