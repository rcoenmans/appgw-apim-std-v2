resource "azapi_resource" "public_ip" {
  count                  = var.applicationGatewayFrontendIpConfigurationType == "Private" ? 0 : 1
  type                   = "Microsoft.Network/publicIPAddresses@2024-01-01"
  response_export_values = ["properties.ipAddress"]
  name                   = local.public_ip_name
  parent_id              = data.azapi_resource.group.id
  location               = local.location
  body = {
    zones      = var.applicationGatewayAvailabilityZones
    sku        = { name = "Standard" }
    properties = { publicIPAllocationMethod = "Static" }
  }
}

resource "azapi_resource" "waf" {
  type      = "Microsoft.Network/ApplicationGatewayWebApplicationFirewallPolicies@2024-01-01"
  name      = local.waf_name
  parent_id = data.azapi_resource.group.id
  location  = local.location
  tags      = var.tags
  body = {
    properties = {
      customRules = [
        {
          name = "BlockMe", priority = 1, ruleType = "MatchRule", action = "Block"
          matchConditions = [{
            matchVariables = [{ variableName = "QueryString" }]
            operator       = "Contains", negationConditon = false, matchValues = ["blockme"]
          }]
        },
        {
          name = "BlockEvilBot", priority = 2, ruleType = "MatchRule", action = "Block"
          matchConditions = [{
            matchVariables = [{ variableName = "RequestHeaders", selector = "User-Agent" }]
            operator       = "Contains", negationConditon = false, matchValues = ["evilbot"], transforms = ["Lowercase"]
          }]
        }
      ]
      policySettings = {
        requestBodyCheck       = var.wafPolicyRequestBodyCheck
        maxRequestBodySizeInKb = var.wafPolicyMaxRequestBodySizeInKb
        fileUploadLimitInMb    = var.wafPolicyFileUploadLimitInMb
        mode                   = var.wafPolicyMode
        state                  = var.wafPolicyState
      }
      managedRules = {
        managedRuleSets = [
          { ruleSetType = "Microsoft_DefaultRuleSet", ruleSetVersion = "2.2" },
          { ruleSetType = "Microsoft_BotManagerRuleSet", ruleSetVersion = "1.0" }
        ]
      }
    }
  }
}

resource "azapi_resource" "gateway" {
  ignore_null_property = true
  type                 = "Microsoft.Network/applicationGateways@2024-01-01"
  name                 = local.gateway_name
  parent_id            = data.azapi_resource.group.id
  location             = local.location
  tags                 = var.tags
  identity {
    type         = "UserAssigned"
    identity_ids = [azapi_resource.identity["gateway"].id]
  }
  body = {
    zones = var.applicationGatewayAvailabilityZones
    properties = {
      sku                    = { name = var.applicationGatewaySkuName, tier = var.applicationGatewaySkuName }
      autoscaleConfiguration = { minCapacity = var.applicationGatewayMinCapacity, maxCapacity = var.applicationGatewayMaxCapacity }
      firewallPolicy         = { id = azapi_resource.waf.id }
      trustedRootCertificates = [for cert in var.trustedRootCertificates : {
        name = cert.name, properties = { keyVaultSecretId = try(cert.keyVaultSecretId, null) }
      }]
      sslCertificates = [{
        name       = var.keyVaultCertificateName
        properties = { keyVaultSecretId = "${data.azapi_resource.vault.output.properties.vaultUri}secrets/${var.keyVaultCertificateName}" }
      }]
      gatewayIPConfigurations = [{
        name = "DefaultGatewayIpConfiguration", properties = { subnet = { id = local.gateway_subnet_id } }
      }]
      frontendIPConfigurations = concat(
        var.applicationGatewayFrontendIpConfigurationType != "Private" ? [{
          name = "PublicFrontendIPConfiguration"
          properties = {
            privateIPAllocationMethod = "Dynamic"
            publicIPAddress           = { id = azapi_resource.public_ip[0].id }
          }
        }] : [],
        var.applicationGatewayFrontendIpConfigurationType != "Public" ? [{
          name = "PrivateFrontendIPConfiguration"
          properties = {
            privateIPAllocationMethod = "Static"
            privateIPAddress          = var.applicationGatewayPrivateIpAddress
            subnet                    = { id = local.gateway_subnet_id }
          }
        }] : []
      )
      frontendPorts = [for port in var.frontendPorts : {
        name = port.name, properties = { port = port.port }
      }]
      probes = [for probe in var.probes : {
        name = probe.name
        properties = {
          protocol                            = try(probe.protocol, null)
          path                                = try(probe.path, null)
          host                                = try(probe.host, null)
          interval                            = coalesce(try(probe.interval, null), 30)
          timeout                             = coalesce(try(probe.timeout, null), 30)
          unhealthyThreshold                  = coalesce(try(probe.unhealthyThreshold, null), 3)
          pickHostNameFromBackendHttpSettings = coalesce(try(probe.pickHostNameFromBackendHttpSettings, null), false)
          match                               = try(probe.match, null)
        }
      }]
      backendAddressPools = [{
        name = var.backendAddressPoolName
        properties = {
          backendAddresses = [{ fqdn = "${local.apim_name}.azure-api.net" }]
        }
      }]
      backendHttpSettingsCollection = [for setting in var.backendHttpSettings : {
        name = setting.name
        properties = {
          authenticationCertificates     = try([{ id = "${local.gateway_id}/authenticationCertificates/${setting.authenticationCertificates}" }], null)
          affinityCookieName             = try(setting.affinityCookieName, null)
          connectionDraining             = try(setting.connectionDraining, null)
          cookieBasedAffinity            = coalesce(try(setting.cookieBasedAffinity, null), "Disabled")
          hostName                       = try(setting.hostName, null)
          path                           = try(setting.path, null)
          pickHostNameFromBackendAddress = coalesce(try(setting.pickHostNameFromBackendAddress, null), false)
          port                           = coalesce(try(setting.port, null), 80)
          protocol                       = coalesce(try(setting.protocol, null), "Http")
          probe                          = try({ id = "${local.gateway_id}/probes/${setting.probeName}" }, null)
          probeEnabled                   = coalesce(try(setting.probeEnabled, null), false)
          requestTimeout                 = coalesce(try(setting.requestTimeout, null), 30)
          trustedRootCertificates        = try([{ id = "${local.gateway_id}/trustedRootCertificates/${setting.trustedRootCertificate}" }], null)
        }
      }]
      httpListeners = [for listener in var.httpListeners : {
        name = listener.name
        properties = {
          frontendIPConfiguration     = { id = "${local.gateway_id}/frontendIPConfigurations/${local.frontend_name}" }
          frontendPort                = { id = "${local.gateway_id}/frontendPorts/${listener.frontendPort}" }
          protocol                    = coalesce(try(listener.protocol, null), "Http")
          sslCertificate              = try({ id = "${local.gateway_id}/sslCertificates/${listener.sslCertificate}" }, null)
          hostNames                   = try(listener.hostNames, null)
          hostName                    = try(listener.hostName, null)
          requireServerNameIndication = coalesce(try(listener.protocol == "Https" && listener.requireServerNameIndication, null), false)
          firewallPolicy              = try(listener.firewallPolicy == "Enabled", false) ? { id = azapi_resource.waf.id } : null
        }
      }]
      requestRoutingRules = [for rule in var.requestRoutingRules : {
        name = rule.name
        properties = {
          ruleType              = rule.ruleType
          priority              = coalesce(try(rule.priority, null), 1000)
          httpListener          = try({ id = "${local.gateway_id}/httpListeners/${rule.listener}" }, null)
          backendAddressPool    = try({ id = "${local.gateway_id}/backendAddressPools/${rule.backendPool}" }, null)
          backendHttpSettings   = try({ id = "${local.gateway_id}/backendHttpSettingsCollection/${rule.backendHttpSettings}" }, null)
          redirectConfiguration = try({ id = "${local.gateway_id}/redirectConfigurations/${rule.redirectConfiguration}" }, null)
        }
      }]
      redirectConfigurations = [for redirect in var.redirectConfigurations : {
        name = redirect.name
        properties = {
          redirectType        = redirect.redirectType
          targetUrl           = try(redirect.targetUrl, null)
          targetListener      = try({ id = "${local.gateway_id}/httpListeners/${redirect.targetListener}" }, null)
          includePath         = redirect.includePath
          includeQueryString  = redirect.includeQueryString
          requestRoutingRules = [{ id = "${local.gateway_id}/requestRoutingRules/${redirect.requestRoutingRule}" }]
        }
      }]
    }
  }
  lifecycle {
    precondition {
      condition     = var.applicationGatewayFrontendIpConfigurationType == "Public" || can(cidrhost("${var.applicationGatewayPrivateIpAddress}/32", 0))
      error_message = "Private and Both frontends require a valid static IPv4 address in the gateway subnet."
    }
    precondition {
      condition     = var.applicationGatewayMinCapacity >= 0 && var.applicationGatewayMaxCapacity >= var.applicationGatewayMinCapacity
      error_message = "Gateway capacity must satisfy 0 <= min <= max."
    }
  }
  # Ensure certificate RBAC and private DNS exist before gateway provisioning.
  depends_on = [azapi_resource.secrets_access, azapi_resource.dns_group, azapi_resource.dns_link]
  timeouts {
    create = "120m"
    update = "120m"
    delete = "120m"
  }
}
