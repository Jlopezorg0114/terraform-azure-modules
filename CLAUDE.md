# terraform-azure-modules

Reusable Terraform modules for Azure (16, in `modules/`), each with tests. Consumed by `terraform-azure-live` through a pinned tag (`?ref=v0.2.0`).

## Working on a module

- A module has `versions.tf`, `variables.tf`, `main.tf`, `outputs.tf`, `README.md` and `tests/*.tftest.hcl`.
- **No provider block** in a module, and no environment-specific values: the live repo decides where to build.
- Validate inputs in `variables.tf`; prefer safe defaults; never output secrets.
- Tests use `mock_provider`, so nothing is created in Azure.
- Lock files are **gitignored here on purpose** (they're committed in the live repo). Never commit `.terraform/`.

## Checks (the same ones CI runs)

```
terraform fmt -check -recursive -diff
cd modules/<name>
terraform init -backend=false -input=false
terraform validate
terraform test
```

CI also runs TFLint (`.tflint.hcl`) and a Trivy config scan. An accepted Trivy finding goes in `.trivyignore.yaml` **with a written reason**.

## Releasing

A merged change is released by the student: `git tag -a vX.Y.Z -m "..."`, `git push origin vX.Y.Z`, `gh release create vX.Y.Z ...`. Then a live-repo PR moves `module_version` in `common.hcl`. New module or input: minor version. Fix: patch.

## Project rules (all four repos)

This is a beginner DevOps learning project built from a teacher's brief. Explain plainly and step by step before doing anything.

- **Azure resources are created only by GitHub Actions.** Never locally, never by a script. Only exceptions: the Terraform state storage (`rg-tfstate`) and the bootstrap scripts, which the student runs.
- **Never run a local `apply` or `destroy`.** Read-only commands (`az ... show/list`, `kubectl get/describe/logs`, `validate`, `test`, plans) are fine.
- **Plan before every apply**, and read the plan with the student.
- **Ask before installing anything.**
- **The student merges PRs, pushes tags, creates releases and runs pipelines and bootstrap scripts.** Claude prepares branches and PRs and gives the exact commands.
- **This repo is public:** no secrets, and no private IDs (email, subscription, tenant or object IDs) in code, docs or outputs. Object IDs go in GitHub environment variables.
- Pin everything: module and workflow versions, actions by commit SHA, tools, chart versions. "Latest" is never used.
- Subscription **lopez-test**, region **eastus2**.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`; PR bodies end with `🤖 Generated with [Claude Code](https://claude.com/claude-code)`.
- Don't run commands or deploy configurations you don't understand (teacher, Section 13).

The other repos: `terraform-azure-modules` (modules), `terraform-azure-live` (environments), `github-reusable-workflows` (shared CI/CD), `python-demo-app` (the app). They live side by side in `~/azure-platform`.
