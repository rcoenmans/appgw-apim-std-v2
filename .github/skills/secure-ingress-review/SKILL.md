---
name: secure-ingress-review
description: Review the Application Gateway WAF v2 to APIM Standard v2 ingress architecture. Use for security reviews or changes involving TLS, probes, private endpoints, DNS, subnets, public access, managed identities, Key Vault permissions, or WAF rules.
---

# Secure ingress review

## Scope

Read `.github/copilot-instructions.md`, `README.md`, `infra/bicep/main.bicep`, `infra/bicep/main.bicepparam`, and the modules relevant to the request. For Terraform changes, also trace `infra/terraform/main.tf`, `network.tf`, `gateway.tf`, and `terraform.tfvars.example` and consult its README's deliberate differences. Review source code first; do not query or change live Azure resources without an agreed scope.

## Trace the request path

1. **Client to Application Gateway:** review hostname resolution assumptions, frontend exposure, HTTPS listener/certificate binding, routing rules, and WAF policy attachment, mode, rule sets, and exclusions. Flag protection disabled or weakened by a change.
2. **Application Gateway to APIM:** verify HTTPS on port 443, backend FQDN/host-header behavior, TLS hostname validation assumptions, and the health probe. The sample probe uses `/status-0123456789abcdef`; check its configuration rather than substituting a generic root-path probe.
3. **Private connectivity:** verify the APIM Gateway private endpoint, DNS zone group, `privatelink.azure-api.net` zone, and VNet link. Trace how the APIM backend FQDN resolves privately from the gateway network. Do not equate an endpoint resource with proven connectivity.
4. **APIM outbound connectivity:** review the integration subnet, delegation, address ranges, NSGs, and service-specific requirements. Distinguish outbound VNet integration from inbound Private Link and from classic APIM VNet injection.
5. **Certificates and identity:** trace the gateway's user-assigned identity to the Key Vault secret reference, RBAC assignment, and network/DNS path. Check certificate rotation behavior and avoid version-pinning secrets unintentionally.
6. **Exposure and operations:** review APIM public network access, diagnostic settings, shared Key Vault access, and privileges assigned to the deploying user.

## Repository-specific cautions

- APIM public network access is `Enabled` in both baselines; `main.bicep` does not currently expose the module's public-access parameter, and Terraform sets it explicitly. Explain this gap rather than assuming private-only ingress is enforced.
- Disable APIM public access only through a supported staged workflow after private endpoint configuration. Validate current service behavior with Microsoft Learn before proposing sequencing changes.
- The Key Vault module grants Secrets User to managed identities and can grant Key Vault Administrator to the deploying user. Identify both scope and principal in privilege findings.
- The presence of several allowed APIM SKUs does not establish that each supports this deployment's networking settings.
- Do not infer that all outbound traffic is forced through the VNet merely because outbound integration is configured; verify the service's routing behavior.
- Never fix a failed probe by disabling TLS checks, widening accepted status codes indiscriminately, or exposing APIM publicly without explaining the security impact and obtaining approval.

## Evidence and output

Report findings by severity with file paths, relevant code/configuration, impact, and a concrete recommendation. Separate confirmed source-code findings from hypotheses requiring runtime checks.

For approved runtime diagnostics, propose DNS resolution, private endpoint approval-state, backend health, TLS, and APIM connectivity checks from an appropriate network vantage point. Do not claim runtime health from static analysis alone. Do not make remediations unless requested.
