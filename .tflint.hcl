# -----------------------------------------------------------------------------
# .tflint.hcl: settings for TFLint, the Terraform "linter".
#
# A linter reads code looking for mistakes and bad habits that
# `terraform validate` doesn't catch. CI runs it on every module:
#   tflint --init      download the plugins below
#   tflint --recursive check every module folder
# -----------------------------------------------------------------------------

# Built-in Terraform rules. "recommended" turns on the common ones, e.g.:
#   - variables and outputs that are declared but never used
#   - a missing required_version or provider version
#   - deprecated syntax
plugin "terraform" {
  enabled = true
  preset  = "recommended"
}

# Azure-specific rules, e.g. invalid VM sizes or SKU names written in the code.
plugin "azurerm" {
  enabled = true
  version = "0.33.0"
  source  = "github.com/terraform-linters/tflint-ruleset-azurerm"
}

# --- Extra rules on top of "recommended", matching this repo's standards ----

# Every variable must have a description (shown in READMEs and errors).
rule "terraform_documented_variables" {
  enabled = true
}

# Every output must have a description.
rule "terraform_documented_outputs" {
  enabled = true
}

# Names use snake_case, e.g. resource_group_name, not resourceGroupName.
rule "terraform_naming_convention" {
  enabled = true
}

# Every module has main.tf, variables.tf and outputs.tf, and variables and
# outputs live in the right file.
rule "terraform_standard_module_structure" {
  enabled = true
}
