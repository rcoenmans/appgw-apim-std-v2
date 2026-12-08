# Terraform deployment

This is an alternative to [the Bicep deployment](../bicep/main.bicep), not a wrapper around it. Terraform manages individual Azure resources through [Azure AzAPI](https://registry.terraform.io/providers/Azure/azapi/latest/docs). AzAPI permits the same ARM resource shapes and API versions, including `Microsoft.ApiManagement/service@2025-03-01-preview`, as the Bicep reference. No Bicep CLI is needed for this option.

## Prerequisites

- Terraform CLI >= 1.6 and < 2.0, Azure CLI for local login, and an active Azure subscription.
- An **existing deployment resource group**, and an existing RBAC-enabled Key Vault (possibly in another resource group in the same subscription) containing a gateway TLS certificate. The vault and its certificate are data/prerequisites, not Terraform-owned resources.
- Deployment permissions plus permission to assign roles at the vault scope. Owner, or Contributor plus an appropriate role-assignment role, may satisfy this; confirm your organization's policy.
- A valid custom hostname and permission to configure its DNS record after provisioning. Public DNS is not managed by either implementation.
- Available regional SKU, zone, and quota support for APIM Standard v2 and Application Gateway WAF v2.

This Terraform configuration targets Azure public cloud. The Bicep code contains a partial government-cloud Key Vault DNS adjustment; do not assume either implementation is fully sovereign-cloud portable.

## Deploy

Choose a new environment that is not already owned by Bicep or another Terraform state. If the deployment resource group does not exist, create it through your approved process before planning. Resource-group creation is an Azure mutation and may require separate approval.

```bash
cd infra/terraform
cp terraform.tfvars.example terraform.tfvars
```

Edit the copied file. Supply the intended subscription, existing resource group, prefix, Key Vault details, publisher information, custom domain, and certificate name. **Update both `keyVaultCertificateName` and the listener's `sslCertificate` to the same value.** The example corresponds to `../bicep/main.bicepparam` and includes all gateway routing/probe settings required for the baseline.

Variable names intentionally match the Bicep parameter names, with `subscription_id` and `resource_group_name` added for Terraform. `variables.tf` documents all supported inputs. Optional resource names derive from `prefix`; `location = null` uses the existing resource group's location. Collection inputs retain the Bicep object shape rather than AzureRM-specific block shapes. Empty gateway collections are not a deployable sample: use the example file.

```bash
az login
terraform init
terraform fmt -check
terraform validate
terraform plan -out=tfplan
# Inspect all changes, especially network exposure, identities, and vault RBAC.
terraform apply tfplan
terraform output
```

The provider receives the subscription explicitly. Authenticate to the correct tenant using Azure CLI or supported AzAPI environment credentials; do not put credentials in the tracked files. For automation, prefer workload identity federation to stored client secrets.

Commit the generated `.terraform.lock.hcl` after a successful `init` and review; it pins the actual provider version and checksums for reproducibility. No lock file is fabricated in this initial implementation. `init` downloads providers and may require network access. Neither `validate` nor a successful plan proves runtime connectivity or regional capacity.

After deployment, configure your public hostname's A record to the `public_ip_address` output for the public frontend. Verify private DNS resolution, private endpoint approval, gateway backend health, certificate retrieval, TLS, and the APIM status probe from the appropriate network.

## Resource parity

| Bicep module | Terraform ownership | Mirrored behavior |
|---|---|---|
| `applicationGatewayIdentity`, `apiManagementIdentity` | `main.tf`: `identity` | Separate user-assigned managed identities |
| `keyVault` | `main.tf`: `secrets_access`, `vault_admin` | Vault-scoped Secrets User per identity; optional user Administrator |
| `logAnalytics` | `main.tf`: `workspace` | Workspace with sample SKU PerGB2018 and 60-day retention |
| `vnet` | `network.tf`: `vnet`, `nsg` | Three subnets, APIM delegation, six outbound NSG rules, private endpoint policies |
| `apiManagement` | `main.tf`: `apim` | Standardv2, one unit, outbound VNet integration, optional hostnames, public access enabled |
| `privateEndpoints` | `network.tf`: `private_endpoint`, `private_dns`, `dns_link`, `dns_group` | APIM Gateway and Key Vault endpoints with private DNS and VNet links |
| `applicationGateway` | `gateway.tf`: `gateway`, `public_ip`, `waf` | WAF_v2, autoscale 1–10, zones 1/2/3, versionless certificate secret, APIM FQDN backend, HTTPS settings/probe/listener |
| Diagnostic settings in service modules | `main.tf`: `diagnostics` | Same VNet, APIM, gateway log and metric categories and workspace destination |

WAF includes the same `BlockMe` query-string and `BlockEvilBot` User-Agent rules, Microsoft Default Rule Set 2.2, and Bot Manager Rule Set 1.0, with Prevention/Enabled defaults. The gateway-level policy is always attached, as in the main Bicep deployment. Public/Private/Both frontends and custom routing, redirects, probes, backend settings, and trusted-root references are supported. As in Bicep, Both creates two frontends but binds listeners to the private frontend.

### Deliberate differences and inherited limitations

- Terraform **does not create or delete the deployment resource group**. Bicep's shell script may create it before deployment. Both reference an existing vault and neither provisions the certificate or public DNS.
- Terraform requires an explicit `prefix`; it does not reproduce ARM's `uniqueString(resourceGroup().id)`. Tags default to `IaC = Terraform`. Workspace SKU defaults to PerGB2018 to match the Bicep sample rather than the main template's legacy PerNode default.
- `userId` is empty by default and grants no user role. If set, it grants **Key Vault Administrator**, not Secrets User. Bicep's script automatically supplies the deploying user's ID; Terraform never discovers and elevates a user implicitly.
- Role-assignment names are deterministic UUIDv5 values but are **not ARM `guid()` compatible**. Existing assignments require careful import/migration planning, not duplicate creation.
- Terraform uses the correctly cased `pickHostNameFromBackendHttpSettings` probe property. The Bicep module tests an uppercase `PickHostName...` property before reading the lowercase value; this can suppress the intended setting. Terraform honors the sample's intended host-name selection. It also honors explicit listener SNI booleans and uses the corrected `Disabled` WAF-state spelling instead of copying those Bicep expression/spelling defects.
- Gateway creation waits for certificate role assignments, private DNS links, and private endpoint DNS groups. RBAC/DNS propagation can still take time; investigate transient failures before broadening permissions or disabling protections.
- APIM public network access remains **Enabled**, matching the main Bicep deployment. The existence of a private endpoint does not enforce private-only ingress. Disabling access requires a separately designed staged workflow and must not be changed out of band without reconciling IaC.
- APIM capacity is one and zones are empty, matching what the Bicep main template passes. Allowed alternative APIM tiers are not a guarantee of networking compatibility.
- The inherited VNet/diagnostic configuration and private-only gateway options need Azure-side validation against current service support. No live deployment is claimed by this implementation.

## State and switching tools

Local state is ignored by Git, but is still sensitive. Before shared or production use, configure an approved remote backend with locking and access controls. Add a Terraform backend block and supply backend configuration through your organization's secure process; this repository does not provision backend infrastructure. Keep backend credentials, `.tfvars`, saved plans, state, and `.terraform/` out of Git.

Do **not** apply this to a Bicep-managed environment simply by matching names. Terraform will attempt creation, and duplicate ownership can cause conflicts or destructive updates. Migration requires a resource inventory, imports (including scoped role assignments, private DNS children, and diagnostic settings), a clean no-change plan, and a single agreed owner. This repository does not automate that migration.

## Cleanup

```bash
terraform plan -destroy
# Review the destructive impact before proceeding.
terraform destroy
```

Use the same backend/workspace and variables as the original apply. This deletes Terraform-managed resources and its scoped vault role assignments, but retains the existing vault, certificate, and deployment resource group. Keep state until destruction completes. Never use cleanup as a connectivity troubleshooting step.

## Validation references

- [APIM outbound VNet integration](https://learn.microsoft.com/azure/api-management/integrate-vnet-outbound)
- [APIM private endpoints](https://learn.microsoft.com/azure/api-management/private-endpoint)
- [AzAPI resource reference](https://registry.terraform.io/providers/Azure/azapi/latest/docs/resources/resource)

From the repository root, `python -m unittest discover -s tests` runs standard-library static inventory checks for parameter coverage, variable references, resource type/API-version coverage, and example input names. These checks do not parse HCL, prove property-level equivalence, or replace Terraform validation.

Before merging or deploying, run `terraform fmt -check`, `terraform init -backend=false`, and `terraform validate` from this directory with the supported Terraform CLI, then review an authenticated plan for the target environment. Compilation/static review is not an Azure integration test.
