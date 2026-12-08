---
name: terraform-change
description: Modify or validate the Terraform alternative to this repository's Bicep deployment. Use for Terraform resources, AzAPI API versions, variable examples, resource parity, provider configuration, or state ownership changes.
---

# Terraform change

1. Read `.github/copilot-instructions.md`, `infra/terraform/README.md`, and the Terraform files relevant to the task. Compare with `infra/bicep/main.bicep` and the corresponding modules before changing shared architecture.
2. Retain the individual AzAPI resource model; do not replace it with an embedded ARM/Bicep deployment without a specific request. Verify provider schema and current Azure documentation when changing API versions or service capabilities.
3. Keep variables, the example variable file, resource dependencies, outputs, and the parity/differences documentation aligned. CamelCase service inputs intentionally match Bicep parameters.
4. Preserve HTTPS, WAF rules, private DNS links, delegated subnets, managed identities, certificate RBAC, and diagnostics. Use `secure-ingress-review` for security-sensitive changes. APIM public access remains enabled in this baseline; changing it needs staged design.
5. The existing deployment resource group and Key Vault are data sources, not managed resources. Never take ownership, duplicate a role assignment, or run imports/state mutations without explicit approval and a migration plan. Use one IaC owner per environment.
6. Keep state, local variable files, saved plans, backend credentials, and `.terraform/` out of Git. Review and commit `.terraform.lock.hcl` after a successful init. Use an approved remote backend for shared environments.
7. When tools and provider-download access are available, run from the repository root:

   ```bash
   terraform -chdir=infra/terraform fmt -check
   terraform -chdir=infra/terraform init -backend=false
   terraform -chdir=infra/terraform validate
   git diff --check
   ```

   Do not automatically install Terraform or fabricate provider lock files. Report missing tools and skipped checks. These checks do not prove Azure deployability. Obtain an agreed subscription/resource-group scope before an authenticated plan. Require explicit approval for apply, destroy, resource creation, RBAC changes, and state migration.
8. Summarize changed resources and interfaces, Bicep parity implications, checks performed, and any unverified provider or Azure behavior. Never deploy solely because validation passed.
