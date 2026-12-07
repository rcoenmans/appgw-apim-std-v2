---
name: bicep-change
description: Make coordinated changes to this repository's Bicep modules, parameters, and deployment script. Use when adding or modifying Azure resources, module interfaces, parameter defaults, API versions, or deployment behavior.
---

# Bicep change

## Preparation

1. Read `.github/copilot-instructions.md` at the repository root.
2. Read `infra/bicep/main.bicep`, the affected modules, `infra/bicep/main.bicepparam`, and relevant README sections. For script changes, also read `infra/bicep/deploy.sh`. Review `infra/terraform/README.md` for parity implications.
3. Trace each affected value from sample parameters or script overrides through the main template into its module. Identify affected outputs and dependencies.
4. Check current Microsoft Learn documentation for resource-schema, API-version, SKU, and regional support when changing service capabilities. Do not copy classic APIM networking assumptions into Standard v2 without verification. If documentation cannot be checked, state that limitation.

## Implementation

- Follow the existing parameter descriptions, decorators, indentation, module boundaries, and naming patterns.
- Preserve implicit dependencies through resource and module references; add explicit dependencies only when required.
- Keep role-assignment names deterministic and scopes narrow. Do not broaden Key Vault privileges to resolve access errors without review.
- Keep `main.bicep`, affected module parameters/outputs, sample parameters, deployment-script overrides, and README parameter documentation synchronized.
- Preserve existing example placeholders. Do not store compiled templates or environment-specific parameter files in version control.
- If changing `deploy.sh`, retain a clear distinction between preview and deployment. Treat resource-group creation as a mutation, not validation.

## Verification

Run from the repository root, when the tools are available:

```bash
az bicep build --file infra/bicep/main.bicep --stdout > /dev/null
bash -n infra/bicep/deploy.sh
git diff --check
```

Inspect warnings as well as errors. Check modified sample parameter names and types against the template; template compilation alone does not validate all sample values. Review the diff for unexpected API-version, RBAC, network-access, WAF, or diagnostic changes.

If security-sensitive behavior changed, also use `secure-ingress-review`. If Azure-side validation is requested, use `deployment-preflight`; do not run the deployment script to test compilation.

## Expected result

Summarize changed interfaces, affected resources, documentation changes, validation results, and any Azure compatibility assumptions that remain unverified.
