using './main.bicep'

// Variables
var httpFrontendPortName = 'HttpFrontendPort'
var httpListenerName = 'DefaultHttpListener'
var requestRoutingRuleName = 'DefaultRequestRoutingRule'
var backendHttpSettingsName = 'DefaultBackendHttpSettings'
var probeName = 'DefaultProbe'
var hostnames = ['<your-custom-domain>']

// Parameters
param logAnalyticsSku = 'PerGB2018'
param logAnalyticsRetentionInDays = 60

param keyVaultName = '<your-key-vault-name>'
param keyVaultResourceGroupName = '<your-key-vault-resource-group>'
param keyVaultCertificateName = '<your-certificate-name>'

param apiManagementPublisherEmail = '<your-publisher-email>'
param apiManagementPublisherName = '<your-publisher-name>'
param apiManagementHostnameConfigurations = []
param backendAddressPoolName = 'DefaultBackendAddressPool'
param frontendPorts = [
  {
    name: httpFrontendPortName
    port: 443
  }
]
param httpListeners = [
  {
    name: httpListenerName
    protocol: 'Https'
    frontendPort: httpFrontendPortName
    sslCertificate: keyVaultCertificateName
    hostNames: hostnames
    firewallPolicy: 'Enabled'
  }
]
param requestRoutingRules = [
  {
    name: requestRoutingRuleName
    ruleType: 'Basic'
    priority: 1000
    listener: httpListenerName
    backendPool: backendAddressPoolName
    backendHttpSettings: backendHttpSettingsName
  }
]
param backendHttpSettings = [
  {
    name: backendHttpSettingsName
    port: 443
    protocol: 'Https'
    cookieBasedAffinity: 'Disabled'
    probeName: probeName
    probeEnabled: true
    pickHostNameFromBackendAddress: true
    requestTimeout: 300
  }
]
param probes = [
  {
    name: probeName
    protocol: 'Https'
    path: '/status-0123456789abcdef'
    port: 443
    interval: 30
    timeout: 30
    unhealthyThreshold: 3
    pickHostNameFromBackendHttpSettings: true
    match: {
      statusCodes: [
        '200-399'
      ]
    }
  }
]
