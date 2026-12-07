# camelCase names deliberately match the public Bicep parameters.
variable "subscription_id" {
  description = "Azure subscription containing the deployment and existing Key Vault."
  type        = string
}
variable "resource_group_name" {
  description = "Existing resource group in which to deploy. Terraform does not own it."
  type        = string
}
variable "prefix" {
  description = "Explicit resource-name prefix (unlike Bicep's generated default)."
  type        = string
  validation {
    condition     = length(trimspace(var.prefix)) > 0
    error_message = "Provide a nonempty resource prefix."
  }
}
variable "location" {
  description = "Azure region; null uses the existing resource group's location."
  type        = string
  default     = null
}
variable "tags" {
  description = "Resource tags."
  type        = map(string)
  default     = { IaC = "Terraform" }
}
variable "userId" {
  description = "Optional user object ID to grant Key Vault Administrator. Empty grants no user role."
  type        = string
  default     = ""
}
variable "applicationGatewayName" {
  description = "Gateway name; null derives it from prefix."
  type        = string
  default     = null
}
variable "applicationGatewaySkuName" {
  description = "Application Gateway SKU and tier."
  type        = string
  default     = "WAF_v2"
}
variable "applicationGatewayPrivateIpAddress" {
  description = "Static frontend IP required for Private or Both frontends."
  type        = string
  default     = ""
}
variable "applicationGatewayFrontendIpConfigurationType" {
  description = "Public, Private, or Both. With Both, listeners bind to the private frontend, as in Bicep."
  type        = string
  default     = "Public"
  validation {
    condition     = contains(["Public", "Private", "Both"], var.applicationGatewayFrontendIpConfigurationType)
    error_message = "Choose Public, Private, or Both."
  }
}
variable "applicationGatewayPublicIpAddressName" {
  description = "Public IP name; null derives it from the gateway name."
  type        = string
  default     = null
}
variable "applicationGatewayAvailabilityZones" {
  description = "Availability zones for the gateway and public IP."
  type        = list(string)
  default     = ["1", "2", "3"]
}
variable "applicationGatewayMinCapacity" {
  description = "Gateway autoscale minimum."
  type        = number
  default     = 1
}
variable "applicationGatewayMaxCapacity" {
  description = "Gateway autoscale maximum."
  type        = number
  default     = 10
}
variable "trustedRootCertificates" {
  description = "ARM-shaped trusted root certificate objects: name and keyVaultSecretId."
  type        = any
  default     = []
}
variable "frontendPorts" {
  description = "Frontend ports: name and port. See terraform.tfvars.example."
  type        = list(object({ name = string, port = number }))
  default     = []
}
variable "probes" {
  description = "Bicep-compatible probe objects with optional ARM properties."
  type        = any
  default     = []
}
variable "backendAddressPoolName" {
  description = "APIM backend pool name."
  type        = string
  default     = "apim-backend-pool"
}
variable "backendHttpSettings" {
  description = "Bicep-compatible backend settings objects, including probeName and optional TLS properties."
  type        = any
  default     = []
}
variable "httpListeners" {
  description = "Bicep-compatible listener objects."
  type        = any
  default     = []
}
variable "requestRoutingRules" {
  description = "Bicep-compatible routing rules referencing listener, backendPool, and backendHttpSettings names."
  type        = any
  default     = []
}
variable "redirectConfigurations" {
  description = "Bicep-compatible redirect configurations."
  type        = any
  default     = []
}
variable "wafPolicyName" {
  description = "WAF policy name; null derives it from the gateway name."
  type        = string
  default     = null
}
variable "wafPolicyMode" {
  description = "WAF operating mode."
  type        = string
  default     = "Prevention"
  validation {
    condition     = contains(["Detection", "Prevention"], var.wafPolicyMode)
    error_message = "Choose Detection or Prevention."
  }
}
variable "wafPolicyState" {
  description = "WAF enabled state. Uses the corrected Disabled spelling."
  type        = string
  default     = "Enabled"
  validation {
    condition     = contains(["Enabled", "Disabled"], var.wafPolicyState)
    error_message = "Choose Enabled or Disabled."
  }
}
variable "wafPolicyFileUploadLimitInMb" {
  description = "WAF file upload limit in MB."
  type        = number
  default     = 100
}
variable "wafPolicyMaxRequestBodySizeInKb" {
  description = "WAF maximum request body size in KB."
  type        = number
  default     = 128
}
variable "wafPolicyRequestBodyCheck" {
  description = "Whether WAF checks request bodies."
  type        = bool
  default     = true
}
variable "virtualNetworkName" {
  description = "VNet name; null derives it from prefix."
  type        = string
  default     = null
}
variable "virtualNetworkAddressPrefixes" {
  description = "VNet CIDR (a single string, matching Bicep)."
  type        = string
  default     = "10.0.0.0/8"
}
variable "applicationGatewaySubnetName" {
  description = "Dedicated gateway subnet name."
  type        = string
  default     = "AppGatewaySubnet"
}
variable "applicationGatewaySubnetAddressPrefix" {
  description = "Gateway subnet CIDR."
  type        = string
  default     = "10.4.0.0/24"
}
variable "apimSkuName" {
  description = "APIM SKU. Standardv2 is the reference baseline; other tiers need networking compatibility review."
  type        = string
  default     = "Standardv2"
  validation {
    condition     = contains(["Developer", "Basic", "Standardv2", "Premiumv2"], var.apimSkuName)
    error_message = "Use a SKU allowed by the Bicep implementation; confirm its networking support separately."
  }
}
variable "apimSubnetName" {
  description = "APIM outbound integration subnet name."
  type        = string
  default     = "ApimSubnet"
}
variable "apimSubnetAddressPrefix" {
  description = "APIM subnet CIDR."
  type        = string
  default     = "10.5.0.0/24"
}
variable "privateEndpointSubnetName" {
  description = "Private endpoint subnet name."
  type        = string
  default     = "PrivateEndpointSubnet"
}
variable "privateEndpointSubnetAddressPrefix" {
  description = "Private endpoint subnet CIDR."
  type        = string
  default     = "10.6.0.0/24"
}
variable "keyVaultName" {
  description = "Existing RBAC-enabled Key Vault containing the certificate."
  type        = string
}
variable "keyVaultResourceGroupName" {
  description = "Existing Key Vault resource group in the same subscription."
  type        = string
}
variable "apiManagementName" {
  description = "Globally unique APIM name; null derives it from prefix."
  type        = string
  default     = null
}
variable "apiManagementPublisherEmail" {
  description = "APIM publisher email address."
  type        = string
  default     = "publisher@example.com"
}
variable "apiManagementPublisherName" {
  description = "APIM publisher display name."
  type        = string
  default     = "API Publisher"
}
variable "apiManagementHostnameConfigurations" {
  description = "APIM custom hostname configurations in ARM shape."
  type        = any
  default     = []
}
variable "logAnalyticsWorkspaceName" {
  description = "Workspace name; null derives it from prefix."
  type        = string
  default     = null
}
variable "logAnalyticsSku" {
  description = "Workspace SKU. PerGB2018 matches the Bicep sample parameter file."
  type        = string
  default     = "PerGB2018"
}
variable "logAnalyticsRetentionInDays" {
  description = "Workspace retention in days."
  type        = number
  default     = 60
}
variable "keyVaultCertificateName" {
  description = "Existing certificate's backing secret name; used in a versionless URI for rotation."
  type        = string
  default     = "TlsCertificate"
}
