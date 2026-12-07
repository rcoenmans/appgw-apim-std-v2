# The resource group and certificate vault are prerequisites, not Terraform-owned.
data "azapi_resource" "group" {
  type        = "Microsoft.Resources/resourceGroups@2022-09-01"
  resource_id = "/subscriptions/${var.subscription_id}/resourceGroups/${var.resource_group_name}"
}

data "azapi_resource" "vault" {
  type                   = "Microsoft.KeyVault/vaults@2023-07-01"
  resource_id            = "/subscriptions/${var.subscription_id}/resourceGroups/${var.keyVaultResourceGroupName}/providers/Microsoft.KeyVault/vaults/${var.keyVaultName}"
  response_export_values = ["properties.vaultUri"]
}

locals {
  location          = coalesce(var.location, data.azapi_resource.group.location)
  gateway_name      = coalesce(var.applicationGatewayName, "${lower(var.prefix)}-application-gateway")
  apim_name         = coalesce(var.apiManagementName, "${lower(var.prefix)}-apim")
  vnet_name         = coalesce(var.virtualNetworkName, "${lower(var.prefix)}-vnet")
  workspace_name    = coalesce(var.logAnalyticsWorkspaceName, "${lower(var.prefix)}-workspace")
  public_ip_name    = coalesce(var.applicationGatewayPublicIpAddressName, "${local.gateway_name}-public-ip")
  waf_name          = coalesce(var.wafPolicyName, "${local.gateway_name}WafPolicy")
  gateway_id        = "${data.azapi_resource.group.id}/providers/Microsoft.Network/applicationGateways/${local.gateway_name}"
  gateway_subnet_id = "${azapi_resource.vnet.id}/subnets/${var.applicationGatewaySubnetName}"
  apim_subnet_id    = "${azapi_resource.vnet.id}/subnets/${var.apimSubnetName}"
  pe_subnet_id      = "${azapi_resource.vnet.id}/subnets/${var.privateEndpointSubnetName}"
  frontend_name     = var.applicationGatewayFrontendIpConfigurationType == "Public" ? "PublicFrontendIPConfiguration" : "PrivateFrontendIPConfiguration"
  secrets_role_id   = "/subscriptions/${var.subscription_id}/providers/Microsoft.Authorization/roleDefinitions/4633458b-17de-408a-b874-0445c86b69e6"
  admin_role_id     = "/subscriptions/${var.subscription_id}/providers/Microsoft.Authorization/roleDefinitions/00482a5a-887f-4fb3-b363-3b7fe8e74483"
}

resource "azapi_resource" "identity" {
  for_each               = { gateway = local.gateway_name, apim = local.apim_name }
  type                   = "Microsoft.ManagedIdentity/userAssignedIdentities@2023-07-31-preview"
  name                   = "${each.value}-identity"
  parent_id              = data.azapi_resource.group.id
  location               = local.location
  tags                   = var.tags
  response_export_values = ["properties.principalId"]
}

resource "azapi_resource" "secrets_access" {
  for_each  = azapi_resource.identity
  type      = "Microsoft.Authorization/roleAssignments@2022-04-01"
  name      = uuidv5("url", "${data.azapi_resource.vault.id}|${each.value.output.properties.principalId}|${local.secrets_role_id}")
  parent_id = data.azapi_resource.vault.id
  body = {
    properties = {
      roleDefinitionId = local.secrets_role_id
      principalType    = "ServicePrincipal"
      principalId      = each.value.output.properties.principalId
    }
  }
}

# Opt-in: mirrors the Bicep userId behavior. Leave empty to avoid granting admin.
resource "azapi_resource" "vault_admin" {
  count     = var.userId == "" ? 0 : 1
  type      = "Microsoft.Authorization/roleAssignments@2022-04-01"
  name      = uuidv5("url", "${data.azapi_resource.vault.id}|${var.userId}|${local.admin_role_id}")
  parent_id = data.azapi_resource.vault.id
  body = {
    properties = {
      roleDefinitionId = local.admin_role_id
      principalType    = "User"
      principalId      = var.userId
    }
  }
}

resource "azapi_resource" "workspace" {
  type      = "Microsoft.OperationalInsights/workspaces@2023-09-01"
  name      = local.workspace_name
  parent_id = data.azapi_resource.group.id
  location  = local.location
  tags      = var.tags
  body = {
    properties = {
      sku             = { name = var.logAnalyticsSku }
      retentionInDays = var.logAnalyticsRetentionInDays
    }
  }
}

resource "azapi_resource" "apim" {
  ignore_null_property = true
  type                 = "Microsoft.ApiManagement/service@2025-03-01-preview"
  name                 = local.apim_name
  parent_id            = data.azapi_resource.group.id
  location             = local.location
  tags                 = var.tags
  identity {
    type         = "UserAssigned"
    identity_ids = [azapi_resource.identity["apim"].id]
  }
  body = {
    sku   = { name = var.apimSkuName, capacity = 1 }
    zones = []
    properties = {
      publisherEmail              = var.apiManagementPublisherEmail
      publisherName               = var.apiManagementPublisherName
      publicNetworkAccess         = "Enabled"
      virtualNetworkType          = "External"
      virtualNetworkConfiguration = { subnetResourceId = local.apim_subnet_id }
      hostnameConfigurations      = length(var.apiManagementHostnameConfigurations) > 0 ? var.apiManagementHostnameConfigurations : null
    }
  }
  timeouts {
    create = "120m"
    update = "120m"
    delete = "120m"
  }
}

locals {
  diagnostics = {
    vnet = {
      id   = azapi_resource.vnet.id
      logs = ["VMProtectionAlerts"]
    }
    gateway = {
      id   = azapi_resource.gateway.id
      logs = ["ApplicationGatewayAccessLog", "ApplicationGatewayFirewallLog", "ApplicationGatewayPerformanceLog"]
    }
    apim = {
      id   = azapi_resource.apim.id
      logs = ["GatewayLogs", "WebSocketConnectionLogs"]
    }
  }
}

resource "azapi_resource" "diagnostics" {
  for_each  = local.diagnostics
  type      = "Microsoft.Insights/diagnosticSettings@2021-05-01-preview"
  name      = "diagnosticSettings"
  parent_id = each.value.id
  body = {
    properties = {
      workspaceId = azapi_resource.workspace.id
      logs = [for category in each.value.logs : merge({ category = category, enabled = true }, each.key == "vnet" ? {
        retentionPolicy = { enabled = true, days = 0 }
      } : {})]
      metrics = [merge({ category = "AllMetrics", enabled = true }, each.key == "vnet" ? {
        retentionPolicy = { enabled = true, days = 0 }
      } : {})]
    }
  }
}
