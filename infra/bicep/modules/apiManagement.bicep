// Parameters
@description('Specifies the name of the API Management service.')
@minLength(1)
@maxLength(50)
param name string

@description('Specifies the location.')
param location string = resourceGroup().location

@description('Specifies the resource tags.')
param tags object = {}

@description('Specifies the email address of the publisher.')
@maxLength(100)
param publisherEmail string

@description('Specifies the name of the publisher.')
@maxLength(100)
param publisherName string

@description('Specifies the sku of the API Management service.')
@allowed([
  'Developer'
  'Basic'
  'Standardv2'
  'Premiumv2'
])
param apimSkuName string = 'Standardv2'

@description('Specifies the resource id of the Log Analytics workspace.')
param workspaceId string

@description('Specifies the resource id of the user-assigned managed identity.')
param managedIdentityId string

@description('Specifies the resource id of the subnet used for API Management outbound integration.')
param apimSubnetResourceId string

@description('Specifies whether public network access is enabled.')
@allowed([
  'Enabled'
  'Disabled'
])
param publicNetworkAccess string = 'Enabled' // Can only be 'Enabled' after integrating with VNet

@description('Specifies the capacity (number of units) for the API Management service.')
param capacity int = 1

@description('Specifies availability zones for the API Management instance.')
param availabilityZones array = []

@description('Specifies custom hostname configurations for the API Management service.')
param hostnameConfigurations array = []

// Variables
var diagnosticSettingsName = 'diagnosticSettings'
var apimLogCategories = [
  'GatewayLogs'
  'WebSocketConnectionLogs'
]
var apimMetricCategories = [
  'AllMetrics'
]
var apimLogs = [
  for category in apimLogCategories: {
    category: category
    enabled: true
  }
]
var apimMetrics = [
  for category in apimMetricCategories: {
    category: category
    enabled: true
  }
]

// Resources
resource apiManagement 'Microsoft.ApiManagement/service@2025-03-01-preview' = {
  name: name
  location: location
  tags: tags
  zones: !empty(availabilityZones) ? availabilityZones : []
  sku: {
    name: apimSkuName
    capacity: capacity
  }
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${managedIdentityId}': {}
    }
  }
  properties: {
    publisherEmail: publisherEmail
    publisherName: publisherName
    publicNetworkAccess: publicNetworkAccess
    virtualNetworkType: 'External'
    virtualNetworkConfiguration: {
      subnetResourceId: apimSubnetResourceId
    }
    hostnameConfigurations: !empty(hostnameConfigurations) ? hostnameConfigurations : null
  }
}

// Diagnostic Settings
resource apimDiagnosticSettings 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: diagnosticSettingsName
  scope: apiManagement
  properties: {
    workspaceId: workspaceId
    logs: apimLogs
    metrics: apimMetrics
  }
}

// Outputs
output id string = apiManagement.id
output name string = apiManagement.name
// output gatewayUrl string = apiManagement.properties.gatewayUrl
// output managementApiUrl string = apiManagement.properties.managementApiUrl
// output portalUrl string = apiManagement.properties.portalUrl
output managedIdentityId string = managedIdentityId
