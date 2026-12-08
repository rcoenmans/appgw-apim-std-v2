locals {
  outbound_rules = [
    { name = "AllowInternetOutboundHttp", priority = 100, source = "*", destination = "Internet", ports = ["80"] },
    { name = "AllowAzureActiveDirectoryOutbound", priority = 110, source = "*", destination = "AzureActiveDirectory", ports = ["443"] },
    { name = "AllowAzureStorageOutbound", priority = 120, source = var.apimSubnetAddressPrefix, destination = "Storage", ports = ["443"] },
    { name = "AllowAzureKeyVaultOutbound", priority = 130, source = var.apimSubnetAddressPrefix, destination = "AzureKeyVault", ports = ["443"] },
    { name = "AllowAzureSqlOutbound", priority = 140, source = var.apimSubnetAddressPrefix, destination = "Sql", ports = ["1433"] },
    { name = "AllowAzureMonitorOutbound", priority = 150, source = var.apimSubnetAddressPrefix, destination = "AzureMonitor", ports = ["443", "1886", "12000"] }
  ]
}

resource "azapi_resource" "nsg" {
  ignore_null_property = true
  type                 = "Microsoft.Network/networkSecurityGroups@2024-01-01"
  name                 = "${var.apimSubnetName}-nsg"
  parent_id            = data.azapi_resource.group.id
  location             = local.location
  tags                 = var.tags
  body = {
    properties = {
      securityRules = [for rule in local.outbound_rules : {
        name = rule.name
        properties = {
          destinationPortRange     = length(rule.ports) == 1 ? rule.ports[0] : null
          destinationPortRanges    = length(rule.ports) > 1 ? rule.ports : null
          protocol                 = "Tcp"
          sourcePortRange          = "*"
          sourceAddressPrefix      = rule.source
          destinationAddressPrefix = rule.destination
          access                   = "Allow"
          direction                = "Outbound"
          priority                 = rule.priority
        }
      }]
    }
  }
}

resource "azapi_resource" "vnet" {
  type      = "Microsoft.Network/virtualNetworks@2024-01-01"
  name      = local.vnet_name
  parent_id = data.azapi_resource.group.id
  location  = local.location
  tags      = var.tags
  body = {
    properties = {
      addressSpace = { addressPrefixes = [var.virtualNetworkAddressPrefixes] }
      subnets = [
        {
          name = var.privateEndpointSubnetName
          properties = {
            addressPrefix                     = var.privateEndpointSubnetAddressPrefix
            privateEndpointNetworkPolicies    = "Disabled"
            privateLinkServiceNetworkPolicies = "Disabled"
          }
        },
        {
          name = var.applicationGatewaySubnetName
          properties = {
            addressPrefix                     = var.applicationGatewaySubnetAddressPrefix
            privateEndpointNetworkPolicies    = "Enabled"
            privateLinkServiceNetworkPolicies = "Disabled"
          }
        },
        {
          name = var.apimSubnetName
          properties = {
            addressPrefix                  = var.apimSubnetAddressPrefix
            privateEndpointNetworkPolicies = "Enabled"
            networkSecurityGroup           = { id = azapi_resource.nsg.id }
            delegations = [{
              name       = "ApimDelegation"
              properties = { serviceName = "Microsoft.Web/serverFarms" }
            }]
          }
        }
      ]
    }
  }
}

locals {
  private_services = {
    vault = { name = "KeyVaultPrivateEndpoint", id = data.azapi_resource.vault.id, group = "vault", zone = "privatelink.vaultcore.azure.net", config = "kv-dns-config" }
    apim  = { name = "ApimPrivateEndpoint", id = azapi_resource.apim.id, group = "Gateway", zone = "privatelink.azure-api.net", config = "apim-dns-config" }
  }
}

resource "azapi_resource" "private_dns" {
  for_each  = local.private_services
  type      = "Microsoft.Network/privateDnsZones@2020-06-01"
  name      = each.value.zone
  parent_id = data.azapi_resource.group.id
  location  = "global"
  tags      = var.tags
}

resource "azapi_resource" "dns_link" {
  for_each  = local.private_services
  type      = "Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01"
  name      = "link_to_${lower(local.vnet_name)}"
  parent_id = azapi_resource.private_dns[each.key].id
  location  = "global"
  body = {
    properties = {
      registrationEnabled = false
      virtualNetwork      = { id = azapi_resource.vnet.id }
    }
  }
}

resource "azapi_resource" "private_endpoint" {
  for_each  = local.private_services
  type      = "Microsoft.Network/privateEndpoints@2024-01-01"
  name      = each.value.name
  parent_id = data.azapi_resource.group.id
  location  = local.location
  tags      = var.tags
  body = {
    properties = {
      subnet = { id = local.pe_subnet_id }
      privateLinkServiceConnections = [{
        name = each.value.name
        properties = {
          privateLinkServiceId = each.value.id
          groupIds             = [each.value.group]
        }
      }]
    }
  }
}

resource "azapi_resource" "dns_group" {
  for_each  = local.private_services
  type      = "Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-01-01"
  name      = "default"
  parent_id = azapi_resource.private_endpoint[each.key].id
  body = {
    properties = {
      privateDnsZoneConfigs = [{
        name       = each.value.config
        properties = { privateDnsZoneId = azapi_resource.private_dns[each.key].id }
      }]
    }
  }
}
