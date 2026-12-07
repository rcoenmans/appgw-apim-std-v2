# Repository instructions

## Purpose and layout

This repository is a Bicep reference implementation for Azure Application Gateway WAF v2 in front of Azure API Management Standard v2. APIM uses an inbound private endpoint and outbound VNet integration. Application Gateway obtains its TLS certificate from an existing Azure Key Vault using a user-assigned managed identity.

- `infra/main.bicep`: resource-group-scoped orchestration and public parameters.
- `infra/main.bicepparam`: sample configuration with placeholders; not production configuration.
- `infra/modules/`: networking, private endpoints/DNS, identities, Key Vault role assignments, Application Gateway/WAF, APIM, and diagnostics.
- `infra/deploy.sh`: Azure CLI deployment script; assumes its working directory is `infra/`.
- `README.md`: architecture, prerequisites, parameter reference, and deployment guidance.
- `docs/assets/`: architecture diagrams and source Visio file.
- `.github/skills/`: shared task-specific Agent Skills for GitHub Copilot and Pi.

## Working conventions

- Read the affected modules and their callers before editing. Follow existing Bicep formatting and naming conventions.
- Keep module interfaces, `main.bicep`, sample parameters, deployment-script overrides, and README documentation consistent when changing parameters.
- Use minimal, focused changes. Do not introduce azd, Terraform, application code, or a new deployment framework unless requested.
- Verify current Azure documentation for SKU, API-version, region, and networking compatibility. An allowed parameter value is not proof that the architecture supports that SKU.
- Distinguish intended architecture from implemented behavior. Do not describe a security control as enforced unless the code enforces it.
- Keep architecture documentation aligned with changes; identify diagrams requiring manual updates rather than silently leaving them misleading.

## Security and deployment boundaries

- Never commit certificates, private keys, tokens, credentials, or real environment-specific secrets. Keep sample placeholders intact unless explicitly asked otherwise.
- Preserve HTTPS between Application Gateway and APIM, WAF protection, private DNS links, managed-identity certificate access, and diagnostic settings unless the requested change explicitly revisits them.
- APIM public network access currently defaults to `Enabled`. Disabling it requires a staged workflow after the inbound private endpoint is configured; do not claim the current template enforces private-only access.
- Treat the existing Key Vault as shared infrastructure. Review access changes carefully: the Key Vault module can grant the deploying user Key Vault Administrator in addition to Secrets User assignments for managed identities.
- Obtain explicit approval before Azure mutations, including resource-group creation, deployment, deletion, role assignments, or changing the active subscription. Confirm subscription, resource group, location, scope, and likely cost impact first.
- Never run `infra/deploy.sh` as a validation shortcut. It can create a resource group and continues from what-if to actual deployment.
- Do not use complete-mode deployments or cleanup commands without explicit approval for their destructive impact.

## Skills and validation

Use the relevant skill in `.github/skills/`:

- `bicep-change`: Bicep, module, parameter, or deployment-script changes.
- `secure-ingress-review`: networking, private access, TLS, WAF, identity, or security reviews.
- `deployment-preflight`: local validation and preparation for an explicitly approved Azure deployment.

Start with local checks from the repository root:

```bash
az bicep build --file infra/main.bicep --stdout > /dev/null
bash -n infra/deploy.sh
git diff --check
```

These require Azure CLI/Bicep and Bash as applicable. They do not prove Azure deployment success or runtime connectivity. Do not automatically install or upgrade tools. Report missing tools, errors, and warnings honestly; never claim checks passed when they were skipped.

In the final summary, list changed files, checks run and their results, and remaining risks or unverified assumptions. Never deploy solely because local validation passed.
