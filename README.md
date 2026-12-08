# Azure API Management Standard v2 Secure Baseline

Choose either **[Bicep](#bicep-deployment)** (`infra/bicep/`) or **[Terraform](#terraform-deployment)** (`infra/terraform/`) to deploy the same reference architecture. Use one tool per environment; these are alternative deployments, not steps to run together.

This reference implementation demonstrates a secure baseline infrastructure architecture for provisioning Azure API Management Standard v2. Specifically this scenario addresses deploying Azure API Management with a [private virtual network for outbound connections](https://learn.microsoft.com/en-us/azure/api-management/integrate-vnet-outbound) and a [private endpoint for inbound connections](https://learn.microsoft.com/en-us/azure/api-management/private-endpoint). This allows secure communication between Azure API Management and other services within the same virtual network, as well as secure access to Azure API Management from on-premises networks or other virtual networks.

This is intended to be a starting point for customers who want to deploy Azure API Management in a **cost-effective** and **secure** manner, following best practices for network isolation and access control.

### Limitations

- Only the API Management instance's **Gateway endpoint** supports inbound Private Link connections.
- Connections aren't supported on the [self-hosted gateway](https://learn.microsoft.com/en-us/azure/api-management/self-hosted-gateway-overview) or on a [workspace gateway](https://learn.microsoft.com/en-us/azure/api-management/workspaces-overview#workspace-gateway).


## Prerequisites

- An active Azure subscription.
- The Owner [Azure built-in role](https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles) or the User Access Administrator and Contributor built-in roles, on a subscription in your Azure account.
- [Azure CLI](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli) version 2.61.0 or later.
- [Visual Studio Code](https://code.visualstudio.com/) installed on one of the supported platforms along with the [Bicep extension](https://marketplace.visualstudio.com/items?itemName=ms-azuretools.vscode-bicep).
- An existing Azure Key Vault resource with a valid TLS certificate for the application gateway.
- An existing Azure DNS Zone or equivalent DNS server for the name resolution of the application gateway.

## Architecture

![Architecture Diagram](./docs/assets/architecture.png)

The solution architecture is designed as follows:

- The Application Gateway handles TLS termination and communicates with API Management over HTTPS.
- The Application Gateway Listener utilizes an SSL certificate obtained from Azure Key Vault.
- The Azure WAF Policy associated to the Listener is used to run OWASP rules and custom rules against the incoming request and block malicous attacks.
- The Application Gateway Backend HTTP Settings are configured to invoke API Management via HTTPS on port 443.
- The Application Gateway Backend Pool and Health Probe are set to call the API Management's status endpoint.
- API Management is deployed with a dedicated subnet, ensuring that all outbound traffic is routed through the virtual network.
- A Private Endpoint is created for API Management, allowing secure inbound connections from the Application Gateway.
- Azure Key Vault is used to securely store the TLS certificate for the Application Gateway.

You can find the `architecture.vsdx` file used for this diagram under the docs/assets folder.

## Message Flow

The following diagram shows the steps for the message flow during deployment and runtime.

![Message Flow Diagram](./docs/assets/message-flow.png)

### Deployment workflow

1. A security engineer generates a certificate for the custom domain that the workload uses and saves it in an Azure key vault.

2. A platform engineer specifies the necessary information in the main.bicepparams Bicep parameters file and deploys the Bicep modules to create the Azure resources. The necessary information includes:
    - A prefix for the Azure resources.
    - A location for the Azure resources.
    - The name and resource group of the existing key vault that holds the TLS certificate for the Application Gateway custom domain.
    - The name of the certificate in the key vault.

3. The Application Gateway Listener is configured to use the TLS certificate from the key vault. This certificate is used by the custom domain that's associated with the Application Gateway endpoint. The Application Gateway uses a user-assigned managed identity to access the key vault and retrieve the TLS certificate.

4. A developer can deploy APIs to App Services or other backend services that are secured with a private endpoint.

5. A developer or platform engineer can then publish those APIs to the API Management instance.

### Runtime workflow

1. The client application calls the backend web application using its hostname and path. The DNS zone that's associated with the custom domain of the Application Gateway Listener uses an A record to resolve the DNS query with the addres of the Azure Public IP used by the Frontend IP Configuration of the Application Gateway.

2. The request is sent to the Azure Public IP used by the Frontend IP Configuration of the Application Gateway.

3. The Application Gateway performs thw following actions.
    - The Application Gateway handles TLS termination and communicates with the backend application over HTTPS.
    - The Azure WAF Policy associated to the Listener is used to run OWASP rules and custom rules against the incoming request and block malicous attacks.
    - The Application Gateway Backend HTTP Settings are configured to forward the request to API Management via HTTPS on port 443.

4. The Application Gateway Backend Pool forwards the request to API Management using its Private Endpoint.

5. API Management processes the request and forwards it to the corresponding backend web application. The request is sent over a private connection within the virtual network.

## Deployment

```text
infra/
├── bicep/                 # Existing Bicep implementation
│   ├── deploy.sh
│   ├── main.bicep
│   ├── main.bicepparam
│   └── modules/
└── terraform/             # Terraform implementation using Azure AzAPI
    ├── versions.tf
    ├── variables.tf
    ├── main.tf
    ├── network.tf
    ├── gateway.tf
    ├── outputs.tf
    └── terraform.tfvars.example
```

Both options require the existing Key Vault and TLS certificate described above. Review the [Terraform guide](infra/terraform/README.md) for resource parity, deliberate differences, state management, and validation limitations. The Bicep extension prerequisite applies only to the Bicep option; Terraform requires Terraform CLI instead.

> **Do not run both options against the same resources.** Terraform is not an automatic migration path for an existing Bicep deployment. Import and state/ownership planning are required before changing tools.

### Bicep deployment

You can deploy the Bicep modules in the `infra/bicep` folder using the `deploy.sh` Bash script in the same folder. Specify a value for the following parameters in the `deploy.sh` script and `main.bicepparam` parameter files before deploying the Bicep modules.

- `prefix`: A prefix for the resource names.
- `apimName`: The globally unique name of the API Management instance.
- `apimResourceGroupName`: The name of the resource group where the API Management instance will be deployed.
- `location`: The Azure region where the resources will be deployed.
- `hostnames`: The custom domain name(s) for the Application Gateway instance.

Prior to deployment, ensure you have an Azure Key Vault deployed with the TLS certificate for the Application Gateway and the following parameters set in the `main.bicepparam` file:

- `keyVaultName`: The name of the Key Vault containing the SSL certificate.
- `keyVaultResourceGroupName`: The resource group name of the Key Vault.
- `keyVaultCertificateName`: The name of the SSL certificate in the Key Vault.

This is the full list of the parameters.

| Name                                | Type   | Description |
|-------------------------------------|--------|-------------|
| prefix                              | string | Specifies the prefix for all the Azure resources. |
| location                            | string | Specifies the location of the AKS cluster. |
| tags                                | object | Specifies the resource tags. |
| userId                              | string | Specifies the object id of an Azure Active Directory user (typically the deploying admin). |
| applicationGatewayName              | string | Specifies the name of the Application Gateway. |
| applicationGatewaySkuName           | string | Specifies the sku of the Application Gateway. |
| applicationGatewayPrivateIpAddress  | string | Specifies the private IP address of the Application Gateway. |
| applicationGatewayFrontendIpConfigurationType | string | Specifies the frontend IP configuration type. |
| applicationGatewayPublicIpAddressName | string | Specifies the name of the public IP adddress used by the Application Gateway. |
| applicationGatewayAvailabilityZones | array  | Specifies the availability zones of the Application Gateway. |
| applicationGatewayMinCapacity       | int    | Specifies the lower bound on number of Application Gateway capacity. |
| applicationGatewayMaxCapacity       | int    | Specifies the upper bound on number of Application Gateway capacity. |
| trustedRootCertificates             | array  | Specifies an array containing trusted root certificates. |
| frontendPorts                       | array  | Specifies an array containing frontend ports. |
| probes                              | array  | Specifies an array containing custom probes. |
| backendAddressPoolName              | string | Specifies the name of the backend address pool for Application Gateway. |
| backendHttpSettings                 | array  | Specifies an array containing backend http settings. |
| httpListeners                       | array  | Specifies an array containing http listeners. |
| requestRoutingRules                 | array  | Specifies an array containing request routing rules. |
| redirectConfigurations              | array  | Specifies an array containing redirect configurations. |
| wafPolicyName                       | string | Specifies the name of the WAF policy. |
| wafPolicyMode                       | string | Specifies the mode of the WAF policy. |
| wafPolicyState                      | string | Specifies the state of the WAF policy. |
| wafPolicyFileUploadLimitInMb        | int    | Specifies the maximum file upload size in Mb for the WAF policy. |
| wafPolicyMaxRequestBodySizeInKb     | int    | Specifies the maximum request body size in Kb for the WAF policy. |
| wafPolicyRequestBodyCheck           | bool   | Specifies the whether to allow WAF to check request Body. |
| virtualNetworkName                  | string | Specifies the name of the virtual network. |
| virtualNetworkAddressPrefixes       | string | Specifies the address prefixes of the virtual network. |
| applicationGatewaySubnetName        | string | Specifies the name of the subnet which contains the Application Gateway. |
| applicationGatewaySubnetAddressPrefix | string | Specifies the address prefix of the subnet which contains the Application Gateway. |
| apimSkuName                         | string | Specifies the sku of the API Management service. |
| apimSubnetName                      | string | Specifies the name of the subnet which contains API Management. |
| apimSubnetAddressPrefix             | string | Specifies the address prefix of the subnet which contains API Management. |
| privateEndpointSubnetName           | string | Specifies the name of the subnet which contains the private endpoints. |
| privateEndpointSubnetAddressPrefix  | string | Specifies the address prefix of the subnet which contains the private endpoints. |
| keyVaultName                        | string | Specifies the name of an existing Key Vault resource holding the TLS certificate. |
| keyVaultResourceGroupName           | string | Specifies the name of the resource group that contains the existing Key Vault resource. |
| apiManagementName                   | string | Specifies the name of the API Management service. |
| apiManagementPublisherEmail         | string | Specifies the email address of the API Management publisher. |
| apiManagementPublisherName          | string | Specifies the name of the API Management publisher. |
| apiManagementHostnameConfigurations | array  | Specifies custom hostname configurations for the API Management service. |
| logAnalyticsWorkspaceName           | string | Specifies the name of the Log Analytics Workspace. |
| logAnalyticsSku                     | string | Specifies the service tier of the workspace. |
| logAnalyticsRetentionInDays         | int    | Specifies the workspace data retention in days. |
| keyVaultCertificateName             | string | Specifies the name of the Key Vault certificate. |

For more information, see [Create parameters files for Bicep deployment](https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/parameter-files?tabs=Bicep).

Once you have set the parameters, you can run the `deploy.sh` script to deploy the Bicep modules.

```bash
cd infra/bicep
./deploy.sh
```

The script can create a resource group and proceeds from validation/what-if to an actual deployment. It is not a dry-run command.

Once the deployment is complete, you can verify the network configuration of Azure API Management in the Azure portal.

![Azure API Management Network Configuration](./docs/assets/apim-network-configuration.png)

> [!IMPORTANT]
> You can only disable public network access for Azure API Management after you have configured a private endpoint for inbound connections.

### Terraform deployment

See [the full Terraform deployment guide](infra/terraform/README.md). From the repository root:

```bash
cd infra/terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your subscription, an existing deployment resource
# group, Key Vault details, certificate name (in both places), and custom hostname.
az login
terraform init
terraform fmt -check
terraform validate
terraform plan -out=tfplan
# Review the plan before provisioning billable resources or changing RBAC.
terraform apply tfplan
```

Terraform uses an existing deployment resource group and Key Vault, and manages the resources inside the group plus scoped Key Vault role assignments. APIM public network access remains enabled in both baseline implementations. Private-only ingress requires a separately reviewed, staged change after private endpoint configuration.

## Cleanup

For Terraform, review `terraform plan -destroy` and use `terraform destroy` from `infra/terraform` with the same configuration, backend, and workspace used to deploy. Terraform also removes its role assignments on the existing Key Vault, but does not delete the vault or the pre-existing deployment resource group. Do not delete the resource group manually and leave Terraform state unmanaged.

For Bicep, to delete all the resources created by this deployment, you can delete the resource group where the resources were deployed. You can do this using the Azure CLI with the following command:

```bash
az group delete --name <resource-group-name> --yes --no-wait
```

## References

- [Integrate an Azure API Management instance with a private virtual network for outbound connections](https://learn.microsoft.com/en-us/azure/api-management/integrate-vnet-outbound)
- [Connect privately to API Management by using an inbound private endpoint](https://learn.microsoft.com/en-us/azure/api-management/private-endpoint)