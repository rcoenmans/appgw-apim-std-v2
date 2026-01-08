@description('Specifies the prefix for all the Azure resources.')
param prefix string = uniqueString(resourceGroup().id)

@description('Specifies the location of the AKS cluster.')
param location string = resourceGroup().location

@description('Specifies the resource tags.')
param tags object = {
  IaC: 'Bicep'
}

@description('Specifies the object id of an Azure Active Directory user. In general, this the object id of the system administrator who deploys the Azure resources.')
param userId string = ''

@description('Specifies the name of the Application Gateway.')
param applicationGatewayName string = '${toLower(prefix)}-application-gateway'

@description('Specifies the sku of the Application Gateway.')
param applicationGatewaySkuName string = 'WAF_v2'

@description('Specifies the private IP address of the Application Gateway.')
param applicationGatewayPrivateIpAddress string = ''

@description('Specifies the frontend IP configuration type.')
@allowed([
  'Public'
  'Private'
  'Both'
])
param applicationGatewayFrontendIpConfigurationType string = 'Public'

@description('Specifies the name of the public IP adddress used by the Application Gateway.')
param applicationGatewayPublicIpAddressName string = '${applicationGatewayName}-public-ip'

@description('Specifies the availability zones of the Application Gateway.')
param applicationGatewayAvailabilityZones array = [
  '1'
  '2'
  '3'
]

@description('Specifies the lower bound on number of Application Gateway capacity.')
param applicationGatewayMinCapacity int = 1

@description('Specifies the upper bound on number of Application Gateway capacity.')
param applicationGatewayMaxCapacity int = 10

@description('Specifies an array containing trusted root certificates.')
param trustedRootCertificates array = []

@description('Specifies an array containing frontend ports.')
param frontendPorts array = []

@description('Specifies an array containing custom probes.')
param probes array = []

@description('Specifies the name of the backend address pool for Application Gateway.')
param backendAddressPoolName string = 'apim-backend-pool'

@description('Specifies an array containing backend http settings.')
param backendHttpSettings array = []

@description('Specifies an array containing http listeners.')
param httpListeners array = []

@description('Specifies an array containing request routing rules.')
param requestRoutingRules array = []

@description('Specifies an array containing redirect configurations.')
param redirectConfigurations array = []

@description('Specifies the name of the WAF policy.')
param wafPolicyName string = '${applicationGatewayName}WafPolicy'

@description('Specifies the mode of the WAF policy.')
@allowed([
  'Detection'
  'Prevention'
])
param wafPolicyMode string = 'Prevention'

@description('Specifies the state of the WAF policy.')
@allowed([
  'Enabled'
  'Disabled '
])
param wafPolicyState string = 'Enabled'

@description('Specifies the maximum file upload size in Mb for the WAF policy.')
param wafPolicyFileUploadLimitInMb int = 100

@description('Specifies the maximum request body size in Kb for the WAF policy.')
param wafPolicyMaxRequestBodySizeInKb int = 128

@description('Specifies the whether to allow WAF to check request Body.')
param wafPolicyRequestBodyCheck bool = true

@description('Specifies the rule set type.')
param wafPolicyRuleSetType string = 'OWASP'

@description('Specifies the rule set version.')
param wafPolicyRuleSetVersion string = '3.2'

@description('Specifies the name of the virtual network.')
param virtualNetworkName string = '${toLower(prefix)}-vnet'

@description('Specifies the address prefixes of the virtual network.')
param virtualNetworkAddressPrefixes string = '10.0.0.0/8'

@description('Specifies the name of the subnet which contains the Application Gateway.')
param applicationGatewaySubnetName string = 'AppGatewaySubnet'

@description('Specifies the address prefix of the subnet which contains the Application Gateway.')
param applicationGatewaySubnetAddressPrefix string = '10.4.0.0/24'

@description('Specifies the sku of the API Management service.')
@allowed([
  'Developer'
  'Basic'
  'Standardv2'
  'Premiumv2'
])
param apimSkuName string = 'Standardv2'

@description('Specifies the name of the subnet which contains API Management.')
param apimSubnetName string = 'ApimSubnet'

@description('Specifies the address prefix of the subnet which contains API Management.')
param apimSubnetAddressPrefix string = '10.5.0.0/24'

@description('Specifies the name of the subnet which contains the private endpoints.')
param privateEndpointSubnetName string = 'PrivateEndpointSubnet'

@description('Specifies the address prefix of the subnet which contains the private endpoints.')
param privateEndpointSubnetAddressPrefix string = '10.6.0.0/24'

@description('Specifies the name of an existing Key Vault resource holding the TLS certificate.')
param keyVaultName string

@description('Specifies the name of the resource group that contains the existing Key Vault resource.')
param keyVaultResourceGroupName string

@description('Specifies the name of the API Management service.')
param apiManagementName string = '${toLower(prefix)}-apim'

@description('Specifies the email address of the API Management publisher.')
param apiManagementPublisherEmail string = 'publisher@example.com'

@description('Specifies the name of the API Management publisher.')
param apiManagementPublisherName string = 'API Publisher'

@description('Specifies custom hostname configurations for the API Management service.')
param apiManagementHostnameConfigurations array = []

@description('Specifies the name of the Log Analytics Workspace.')
param logAnalyticsWorkspaceName string = '${toLower(prefix)}-workspace'

@description('Specifies the service tier of the workspace: Free, Standalone, PerNode, Per-GB.')
@allowed([
  'Free'
  'Standalone'
  'PerNode'
  'PerGB2018'
])
param logAnalyticsSku string = 'PerNode'

@description('Specifies the workspace data retention in days. -1 means Unlimited retention for the Unlimited Sku. 730 days is the maximum allowed for all other Skus.')
param logAnalyticsRetentionInDays int = 60

@description('Specifies the name of the Key Vault certificate.')
param keyVaultCertificateName string = 'TlsCertificate'

// Modules
module applicationGatewayManageIdentity 'modules/applicationGatewayIdentity.bicep' = {
  name: 'applicationGatewayManageIdentity'
  params: {
    managedIdentityName: '${applicationGatewayName}-identity'
    location: location
    tags: tags
  }
}

module apiManagementIdentity 'modules/apiManagementIdentity.bicep' = {
  name: 'apiManagementIdentity'
  params: {
    managedIdentityName: '${apiManagementName}-identity'
    location: location
    tags: tags
  }
}

module keyVault 'modules/keyVault.bicep' = {
  name: 'keyVault'
  scope: resourceGroup(keyVaultResourceGroupName)
  params: {
    name: keyVaultName
    applicationGatewayManagedIdentityPrincipalId: applicationGatewayManageIdentity.outputs.principalId
    apiManagementManagedIdentityPrincipalId: apiManagementIdentity.outputs.principalId
    userId: userId
  }
}

resource existingKeyVault 'Microsoft.KeyVault/vaults@2022-07-01' existing = {
  name: keyVaultName
  scope: resourceGroup(keyVaultResourceGroupName)
}

module workspace 'modules/logAnalytics.bicep' = {
  name: 'workspace'
  params: {
    name: logAnalyticsWorkspaceName
    location: location
    sku: logAnalyticsSku
    retentionInDays: logAnalyticsRetentionInDays
    tags: tags
  }
}

module network 'modules/vnet.bicep' = {
  name: 'network'
  params: {
    virtualNetworkName: virtualNetworkName
    virtualNetworkAddressPrefixes: virtualNetworkAddressPrefixes
    privateEndpointSubnetName: privateEndpointSubnetName
    privateEndpointSubnetAddressPrefix: privateEndpointSubnetAddressPrefix
    applicationGatewaySubnetName: applicationGatewaySubnetName
    applicationGatewaySubnetAddressPrefix: applicationGatewaySubnetAddressPrefix
    apimSubnetName: apimSubnetName
    apimSubnetAddressPrefix: apimSubnetAddressPrefix
    workspaceId: workspace.outputs.id
    location: location
    tags: tags
  }
}

module apiManagement 'modules/apiManagement.bicep' = {
  name: 'apiManagement'
  params: {
    name: apiManagementName
    publisherEmail: apiManagementPublisherEmail
    publisherName: apiManagementPublisherName
    apimSkuName: apimSkuName
    managedIdentityId: apiManagementIdentity.outputs.id
    workspaceId: workspace.outputs.id
    apimSubnetResourceId: network.outputs.apimSubnetId
    hostnameConfigurations: apiManagementHostnameConfigurations
    location: location
    tags: tags
  }
}

module privateEndpoints 'modules/privateEndpoints.bicep' = {
  name: 'privateEndpoints'
  params: {
    location: location
    tags: tags
    virtualNetworkId: network.outputs.virtualNetworkId
    virtualNetworkName: network.outputs.virtualNetworkName
    privateEndpointSubnetId: network.outputs.privateEndpointSubnetId
    keyVaultId: existingKeyVault.id
    apimId: apiManagement.outputs.id
  }
}

module applicationGateway 'modules/applicationGateway.bicep' = {
  name: 'applicationGateway'
  params: {
    name: applicationGatewayName
    managedIdentityId: applicationGatewayManageIdentity.outputs.id
    skuName: applicationGatewaySkuName
    frontendIpConfigurationType: applicationGatewayFrontendIpConfigurationType
    publicIpAddressName: applicationGatewayPublicIpAddressName
    subnetId: network.outputs.applicationGatewaySubnetId
    privateIpAddress: applicationGatewayPrivateIpAddress
    availabilityZones: applicationGatewayAvailabilityZones
    minCapacity: applicationGatewayMinCapacity
    maxCapacity: applicationGatewayMaxCapacity
    trustedRootCertificates: trustedRootCertificates
    sslCertificates: [
      {
        name: keyVaultCertificateName
        keyVaultSecretId: '${keyVault.outputs.vaultUri}secrets/${keyVaultCertificateName}'
      }
    ]
    frontendPorts: frontendPorts
    probes: probes
    backendAddressPools: [
      {
        name: backendAddressPoolName
        backendAddresses: [
          {
            fqdn: '${apiManagementName}.azure-api.net'
          }
        ]
      }
    ]
    backendHttpSettings: backendHttpSettings
    httpListeners: httpListeners
    requestRoutingRules: requestRoutingRules
    redirectConfigurations: redirectConfigurations
    wafPolicyName: wafPolicyName
    wafPolicyMode: wafPolicyMode
    wafPolicyState: wafPolicyState
    wafPolicyFileUploadLimitInMb: wafPolicyFileUploadLimitInMb
    wafPolicyMaxRequestBodySizeInKb: wafPolicyMaxRequestBodySizeInKb
    wafPolicyRequestBodyCheck: wafPolicyRequestBodyCheck
    wafPolicyRuleSetType: wafPolicyRuleSetType
    wafPolicyRuleSetVersion: wafPolicyRuleSetVersion
    workspaceId: workspace.outputs.id
    location: location
    tags: tags
  }
}
