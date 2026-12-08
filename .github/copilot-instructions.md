# Repository instructions

## Purpose and layout

This repository provides alternative Bicep and Terraform reference implementations for Azure Application Gateway WAF v2 in front of Azure API Management Standard v2. APIM uses an inbound private endpoint and outbound VNet integration. Application Gateway obtains its TLS certificate from an existing Azure Key Vault using a user-assigned managed identity.

- `infra/bicep/main.bicep`: resource-group-scoped orchestration and public parameters.
- `infra/bicep/main.bicepparam`: sample configuration with placeholders; not production configuration.
- `infra/bicep/modules/`: networking, private endpoints/DNS, identities, Key Vault role assignments, Application Gateway/WAF, APIM, and diagnostics.
- `infra/bicep/deploy.sh`: Azure CLI deployment script; assumes its working directory is `infra/bicep/`.
- `infra/terraform/`: alternative deployment using Azure AzAPI; see its README for resource parity and deliberate differences. The existing resource group and Key Vault are not Terraform-owned.
- Use one IaC owner per environment. Never apply Terraform over a Bicep deployment without a reviewed import/migration plan.
- `README.md`: architecture, prerequisites, parameter reference, and deployment guidance.
- `docs/assets/`: architecture diagrams and source Visio file.
- `.github/skills/`: shared task-specific Agent Skills for GitHub Copilot and Pi.

## Working conventions

- Read the affected modules and their callers before editing. Follow existing Bicep formatting and naming conventions.
- Keep module interfaces, `main.bicep`, sample parameters, deployment-script overrides, and README documentation consistent when changing parameters.
- Use minimal, focused changes. Do not introduce azd, application code, or another deployment framework unless requested. Consider parity between Bicep and Terraform when changing the shared architecture; document deliberate differences.
- Verify current Azure documentation for SKU, API-version, region, and networking compatibility. An allowed parameter value is not proof that the architecture supports that SKU.
- Distinguish intended architecture from implemented behavior. Do not describe a security control as enforced unless the code enforces it.
- Keep architecture documentation aligned with changes; identify diagrams requiring manual updates rather than silently leaving them misleading.

## Security and deployment boundaries

- Never commit certificates, private keys, tokens, credentials, or real environment-specific secrets. Keep sample placeholders intact unless explicitly asked otherwise.
- Preserve HTTPS between Application Gateway and APIM, WAF protection, private DNS links, managed-identity certificate access, and diagnostic settings unless the requested change explicitly revisits them.
- APIM public network access currently defaults to `Enabled`. Disabling it requires a staged workflow after the inbound private endpoint is configured; do not claim the current template enforces private-only access.
- Treat the existing Key Vault as shared infrastructure. Review access changes carefully: the Key Vault module can grant the deploying user Key Vault Administrator in addition to Secrets User assignments for managed identities.
- Obtain explicit approval before Azure mutations, including resource-group creation, deployment, deletion, role assignments, or changing the active subscription. Confirm subscription, resource group, location, scope, and likely cost impact first.
- Never run `infra/bicep/deploy.sh` as a validation shortcut. It can create a resource group and continues from what-if to actual deployment.
- Do not use complete-mode deployments or cleanup commands without explicit approval for their destructive impact.

## Skills and validation

Use the relevant skill in `.github/skills/`:

- `bicep-change`: Bicep, module, parameter, or deployment-script changes.
- `secure-ingress-review`: networking, private access, TLS, WAF, identity, or security reviews.
- `deployment-preflight`: local validation and preparation for an explicitly approved Azure deployment.
- `terraform-change`: Terraform implementation, parity, state, and validation changes.

Never commit Terraform state, real variable files, saved plans, backend credentials, or `.terraform/`. Commit the provider lock file after successful initialization. `terraform plan` can contact Azure; `apply`, `destroy`, and state migration require explicit approval.

Start with local checks from the repository root:

```bash
az bicep build --file infra/bicep/main.bicep --stdout > /dev/null
bash -n infra/bicep/deploy.sh
terraform -chdir=infra/terraform fmt -check
# Requires provider downloads; does not initialize a remote backend:
terraform -chdir=infra/terraform init -backend=false
terraform -chdir=infra/terraform validate
git diff --check
```

These require Azure CLI/Bicep, Bash, and Terraform as applicable. They do not prove Azure deployment success or runtime connectivity. Do not automatically install or upgrade tools. Report missing tools, errors, and warnings honestly; never claim checks passed when they were skipped.

In the final summary, list changed files, checks run and their results, and remaining risks or unverified assumptions. Never deploy solely because local validation passed.
