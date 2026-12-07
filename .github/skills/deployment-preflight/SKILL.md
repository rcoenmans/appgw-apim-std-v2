---
name: deployment-preflight
description: Check this Bicep repository before an Azure deployment without deploying it. Use for readiness checks, local compilation, placeholder review, or planning explicitly approved Azure validation and what-if operations.
---

# Deployment preflight

## 1. Establish scope

Read `.github/copilot-instructions.md` and the README deployment prerequisites. Confirm the chosen deployment tool. For Bicep, read `infra/bicep/deploy.sh`, `infra/bicep/main.bicep`, and `infra/bicep/main.bicepparam`. For Terraform, follow `terraform-change` and `infra/terraform/README.md`: check state ownership, run fmt/init-without-backend/validate when tools and provider downloads are available, and obtain an agreed Azure scope before planning. Never run both tools on the same environment without a migration plan. The Bicep-specific steps below do not substitute for Terraform validation.

Clarify whether the user wants local checks only or also Azure-side validation. Before Azure operations, confirm the intended tenant/subscription, resource group, location, resource names, and permission to inspect the relevant resources. Do not select or change subscriptions automatically.

## 2. Run local checks

From the repository root, check installed tools without installing or upgrading them:

```bash
az version
az bicep version
bash -n infra/bicep/deploy.sh
az bicep build --file infra/bicep/main.bicep --stdout > /dev/null
git diff --check
```

Review placeholders in the script and parameter file. Check the custom hostname, certificate name, existing Key Vault name/resource group, publisher details, prefix, APIM name, and location. Keep real deployment configuration out of tracked example files unless explicitly requested.

Check that script overrides and parameters agree. The script's `location` controls resource-group creation, while the template defaults to that group's location; do not assume it overrides the template location for an existing group.

Review permissions for resource deployment and role assignment, existing Key Vault RBAC configuration and certificate availability, SKU/region compatibility, address-range overlaps, and quota/capacity assumptions. Mark items that cannot be established locally as unverified.

## 3. Optional Azure-side checks

Only with an agreed scope, inspect account context and prerequisites. Use direct `az deployment group validate` and/or `az deployment group what-if` commands against the confirmed existing resource group and intended parameter values. Present the exact commands with their overrides before running them; do not invent deployable values or treat placeholder parameters as ready.

- Account for the deployed script's `prefix`, `apiManagementName`, and `userId` overrides when constructing an equivalent preview.
- If the target resource group does not exist, stop and request approval before creating it.
- Distinguish template/schema checks from provider validation, authorization checks, quota checks, and runtime verification. None alone guarantees a successful deployment.
- Inspect proposed replacements, deletions, public-access changes, WAF changes, and RBAC changes. Explain what-if limitations and uncertainty rather than declaring every diff authoritative.

## 4. Stop before deployment

**Never execute `infra/bicep/deploy.sh` as a preflight check.** It may create a resource group and runs `az deployment group create` after its preview. Its validation flags are not a dry-run guarantee.

Report passed, failed, and skipped checks; outstanding prerequisites; expected cost/security impacts; and the what-if summary if one was obtained. Request separate explicit approval before resource creation, deployment, deletion, or role changes. Do not proceed automatically after a successful what-if.
