// Parameters
@description('Specifies the location.')
param location string = resourceGroup().location

@description('Specifies the resource tags.')
param tags object

@description('Specifies the resource id of the virtual network.')
param virtualNetworkId string

@description('Specifies the name of the virtual network.')
param virtualNetworkName string

@description('Specifies the resource id of the subnet for private endpoints.')
param privateEndpointSubnetId string

@description('Specifies the resource id of the Azure Key Vault.')
param keyVaultId string

@description('Specifies the name of the private endpoint to Key Vault.')
param keyVaultPrivateEndpointName string = 'KeyVaultPrivateEndpoint'

@description('Specifies the name of the API Management private endpoint.')
param apimPrivateEndpointName string = 'ApimPrivateEndpoint'

@description('Specifies the resource id of the API Management service.')
param apimId string = ''

// Private DNS Zones
resource keyVaultPrivateDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' = {
  name: 'privatelink.${toLower(environment().name) == 'azureusgovernment' ? 'vaultcore.usgovcloudapi.net' : 'vaultcore.azure.net'}'
  location: 'global'
  tags: tags
}

resource apimPrivateDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' = if (!empty(apimId)) {
  name: 'privatelink.azure-api.net'
  location: 'global'
  tags: tags
}

// Virtual Network Links
resource keyVaultPrivateDnsZoneVirtualNetworkLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  parent: keyVaultPrivateDnsZone
  name: 'link_to_${toLower(virtualNetworkName)}'
  location: 'global'
  properties: {
    registrationEnabled: false
    virtualNetwork: {
      id: virtualNetworkId
    }
  }
}

resource apimPrivateDnsZoneVirtualNetworkLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = if (!empty(apimId)) {
  parent: apimPrivateDnsZone
  name: 'link_to_${toLower(virtualNetworkName)}'
  location: 'global'
  properties: {
    registrationEnabled: false
    virtualNetwork: {
      id: virtualNetworkId
    }
  }
}

// Private Endpoints
resource keyVaultPrivateEndpoint 'Microsoft.Network/privateEndpoints@2024-01-01' = {
  name: keyVaultPrivateEndpointName
  location: location
  tags: tags
  properties: {
    privateLinkServiceConnections: [
      {
        name: keyVaultPrivateEndpointName
        properties: {
          privateLinkServiceId: keyVaultId
          groupIds: [ 'vault' ]
        }
      }
    ]
    subnet: {
      id: privateEndpointSubnetId
    }
  }
}

resource keyVaultPrivateDnsZoneGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-01-01' = {
  parent: keyVaultPrivateEndpoint
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'kv-dns-config'
        properties: {
          privateDnsZoneId: keyVaultPrivateDnsZone.id
        }
      }
    ]
  }
}

resource apimPrivateEndpoint 'Microsoft.Network/privateEndpoints@2024-01-01' = if (!empty(apimId)) {
  name: apimPrivateEndpointName
  location: location
  tags: tags
  properties: {
    privateLinkServiceConnections: [
      {
        name: apimPrivateEndpointName
        properties: {
          privateLinkServiceId: apimId
          groupIds: [ 'Gateway' ]
        }
      }
    ]
    subnet: {
      id: privateEndpointSubnetId
    }
  }
}

resource apimPrivateDnsZoneGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-01-01' = if (!empty(apimId)) {
  parent: apimPrivateEndpoint
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'apim-dns-config'
        properties: {
          privateDnsZoneId: apimPrivateDnsZone.id
        }
      }
    ]
  }
}

// Outputs
output keyVaultPrivateEndpointId string = keyVaultPrivateEndpoint.id
output keyVaultPrivateDnsZoneId string = keyVaultPrivateDnsZone.id
output apimPrivateEndpointId string = !empty(apimId) ? apimPrivateEndpoint.id : ''
output apimPrivateDnsZoneId string = !empty(apimId) ? apimPrivateDnsZone.id : ''
