@description('Specifies the name of the virtual network.')
param virtualNetworkName string

@description('Specifies the address prefixes of the virtual network.')
param virtualNetworkAddressPrefixes string = '10.0.0.0/8'

@description('Specifies the name of the subnet which contains the Application Gateway.')
param applicationGatewaySubnetName string = 'AppGatewaySubnet'

@description('Specifies the address prefix of the subnet which contains the Application Gateway.')
param applicationGatewaySubnetAddressPrefix string = '10.4.0.0/24'

@description('Specifies the name of the subnet which contains API Management.')
param apimSubnetName string = 'ApimSubnet'

@description('Specifies the address prefix of the subnet which contains API Management.')
param apimSubnetAddressPrefix string = '10.5.0.0/24'

@description('Specifies the name of the subnet which contains the Private Endpoints.')
param privateEndpointSubnetName string = 'PrivateEndpointSubnet'

@description('Specifies the address prefix of the subnet which contains the Private Endpoints.')
param privateEndpointSubnetAddressPrefix string = '10.6.0.0/24'

@description('Specifies the resource id of the Log Analytics workspace.')
param workspaceId string

@description('Specifies the location.')
param location string = resourceGroup().location

@description('Specifies the resource tags.')
param tags object

// Variables
var diagnosticSettingsName = 'diagnosticSettings'

var vnetMetricCategories = [
  'AllMetrics'
]
var vnetLogCategories = [
  'VMProtectionAlerts'
]
var vnetLogs = [for category in vnetLogCategories: {
  category: category
  enabled: true
  retentionPolicy: {
    enabled: true
    days: 0
  }
}]
var vnetMetrics = [for category in vnetMetricCategories: {
  category: category
  enabled: true
  retentionPolicy: {
    enabled: true
    days: 0
  }
}]

var subnets = [
  {
    name: privateEndpointSubnetName
    properties: {
      addressPrefix: privateEndpointSubnetAddressPrefix
      privateEndpointNetworkPolicies: 'Disabled'
      privateLinkServiceNetworkPolicies: 'Disabled'
    }
  }
  {
    name: applicationGatewaySubnetName
    properties: {
      addressPrefix: applicationGatewaySubnetAddressPrefix
      privateEndpointNetworkPolicies: 'Enabled'
      privateLinkServiceNetworkPolicies: 'Disabled'
    }
  }
  {
    name: apimSubnetName
    properties: {
      addressPrefix: apimSubnetAddressPrefix
      networkSecurityGroup: {
        id: apimNetworkSecurityGroup.id
      }
      privateEndpointNetworkPolicies: 'Enabled'
      delegations: [
        {
          name: 'ApimDelegation'
          properties: {
            serviceName: 'Microsoft.Web/serverFarms'
          }
        }
      ]
    }
  }
]

resource vnet 'Microsoft.Network/virtualNetworks@2024-01-01' = {
  name: virtualNetworkName
  location: location
  tags: tags
  properties: {
    addressSpace: {
      addressPrefixes: [
        virtualNetworkAddressPrefixes
      ]
    }
    subnets: subnets
  }
}

// Network Security Groups

resource apimNetworkSecurityGroup 'Microsoft.Network/networkSecurityGroups@2024-01-01' = {
  name: '${apimSubnetName}-nsg'
  location: location
  tags: tags
  properties: {
    securityRules: [
      {
        name: 'AllowInternetOutboundHttp'
        properties: {
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '80'
          sourceAddressPrefix: '*'
          destinationAddressPrefix: 'Internet'
          access: 'Allow'
          priority: 100
          direction: 'Outbound'
        }
      }
      {
        name: 'AllowAzureActiveDirectoryOutbound'
        properties: {
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '443'
          sourceAddressPrefix: '*'
          destinationAddressPrefix: 'AzureActiveDirectory'
          access: 'Allow'
          priority: 110
          direction: 'Outbound'
        }
      }
      {
        name: 'AllowAzureStorageOutbound'
        properties: {
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '443'
          sourceAddressPrefix: apimSubnetAddressPrefix
          destinationAddressPrefix: 'Storage'
          access: 'Allow'
          priority: 120
          direction: 'Outbound'
        }
      }
      {
        name: 'AllowAzureKeyVaultOutbound'
        properties: {
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '443'
          sourceAddressPrefix: apimSubnetAddressPrefix
          destinationAddressPrefix: 'AzureKeyVault'
          access: 'Allow'
          priority: 130
          direction: 'Outbound'
        }
      }
      {
        name: 'AllowAzureSqlOutbound'
        properties: {
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '1433'
          sourceAddressPrefix: apimSubnetAddressPrefix
          destinationAddressPrefix: 'Sql'
          access: 'Allow'
          priority: 140
          direction: 'Outbound'
        }
      }
      {
        name: 'AllowAzureMonitorOutbound'
        properties: {
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRanges: ['443', '1886', '12000']
          sourceAddressPrefix: apimSubnetAddressPrefix
          destinationAddressPrefix: 'AzureMonitor'
          access: 'Allow'
          priority: 150
          direction: 'Outbound'
        }
      }
      // {
      //   name: 'AllowApiManagementOutbound'
      //   properties: {
      //     protocol: 'Tcp'
      //     sourcePortRange: '*'
      //     destinationPortRange: '443'
      //     sourceAddressPrefix: apimSubnetAddressPrefix
      //     destinationAddressPrefix: 'ApiManagement'
      //     access: 'Allow'
      //     priority: 160
      //     direction: 'Outbound'
      //   }
      // }
    ]
  }
}


resource vnetDiagnosticSettings 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: diagnosticSettingsName
  scope: vnet
  properties: {
    workspaceId: workspaceId
    logs: vnetLogs
    metrics: vnetMetrics
  }
}

// Outputs
output virtualNetworkId string = vnet.id
output virtualNetworkName string = vnet.name
output applicationGatewaySubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', vnet.name, applicationGatewaySubnetName)
output apimSubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', vnet.name, apimSubnetName)
output privateEndpointSubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', vnet.name, privateEndpointSubnetName)
