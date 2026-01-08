#!/bin/bash

# Template
template="main.bicep"
parameters="main.bicepparam"

# Prefix for the resource group and Azure resources
prefix="<your-prefix>"
apimName="${prefix}-<your-apim-name>"

# Name and location of the resource group for the App Gateway & API Management instance
apimResourceGroupName="${prefix}-rg"
location="<your-location>"

# Subscription id, subscription name, and tenant id of the current subscription
subscriptionId=$(az account show --query id --output tsv)
subscriptionName=$(az account show --query name --output tsv)
tenantId=$(az account show --query tenantId --output tsv)

# Other Variables
validateTemplate=1
useWhatIf=1
update=1

# Check if the resource group already exists
echo "Checking if [$apimResourceGroupName] resource group actually exists in the [$subscriptionName] subscription..."

az group show --name $apimResourceGroupName &>/dev/null

if [[ $? != 0 ]]; then
  echo "No [$apimResourceGroupName] resource group actually exists in the [$subscriptionName] subscription"
  echo "Creating [$apimResourceGroupName] resource group in the [$subscriptionName] subscription..."

  # Create the resource group
  az group create --name $apimResourceGroupName --location $location 1>/dev/null
  if [[ $? == 0 ]]; then
    echo "[$apimResourceGroupName] resource group successfully created in the [$subscriptionName] subscription"
  else
    echo "Failed to create [$apimResourceGroupName] resource group in the [$subscriptionName] subscription"
    exit
  fi
else
  echo "[$apimResourceGroupName] resource group already exists in the [$subscriptionName] subscription"
fi

# Get the user principal name of the current user
echo "Retrieving the user principal name of the current user from the [$tenantId] Azure AD tenant..."
userPrincipalName=$(az account show --query user.name --output tsv)
if [[ -n $userPrincipalName ]]; then
  echo "[$userPrincipalName] user principal name successfully retrieved from the [$tenantId] Azure AD tenant"
else
  echo "Failed to retrieve the user principal name of the current user from the [$tenantId] Azure AD tenant"
  exit
fi

# Retrieve the objectId of the user in the Azure AD tenant used by AKS for user authentication
echo "Retrieving the objectId of the [$userPrincipalName] user principal name from the [$tenantId] Azure AD tenant..."
userObjectId=$(az ad user show --id $userPrincipalName --query id --output tsv 2>/dev/null)

if [[ -n $userObjectId ]]; then
  echo "[$userObjectId] objectId successfully retrieved for the [$userPrincipalName] user principal name"
else
  echo "Failed to retrieve the objectId of the [$userPrincipalName] user principal name"
  exit
fi

# Create API Management if does not exist
echo "Checking if [$apimName] API Management instance actually exists in the [$apimResourceGroupName] resource group..."

az apim show --name $apimName --resource-group $apimResourceGroupName &>/dev/null
notExists=$?

if [[ $notExists != 0 || $update == 1 ]]; then

  if [[ $notExists != 0 ]]; then
    echo "No [$apimName] API Management instance actually exists in the [$apimResourceGroupName] resource group"
  else
    echo "[$apimName] API Management instance already exists in the [$apimResourceGroupName] resource group. Updating the instance..."
  fi

  # Validate the Bicep template
  if [[ $validateTemplate == 1 ]]; then
    if [[ $useWhatIf == 1 ]]; then
      # Execute a deployment What-If operation at resource group scope.
      echo "Previewing changes deployed by [$template] Bicep template..."
      az deployment group what-if \
        --resource-group $apimResourceGroupName \
        --template-file $template \
        --parameters $parameters \
        --parameters \
        prefix=$prefix \
        apiManagementName=$apimName \
        userId=$userObjectId

      if [[ $? == 0 ]]; then
        echo "[$template] Bicep template validation succeeded"
      else
        echo "Failed to validate [$template] Bicep template"
        exit
      fi
    else
      # Validate the Bicep template
      echo "Validating [$template] Bicep template..."
      output=$(az deployment group validate \
        --resource-group $apimResourceGroupName \
        --template-file $template \
        --parameters $parameters \
        --parameters \
        prefix=$prefix \
        apiManagementName=$apimName \
        userId=$userObjectId)

      if [[ $? == 0 ]]; then
        echo "[$template] Bicep template validation succeeded"
      else
        echo "Failed to validate [$template] Bicep template"
        echo $output
        exit
      fi
    fi
  fi

  # Deploy the Bicep template
  echo "Deploying [$template] Bicep template..."
  az deployment group create \
    --resource-group $apimResourceGroupName \
    --only-show-errors \
    --template-file $template \
    --parameters $parameters \
    --parameters \
    prefix=$prefix \
    apiManagementName=$apimName \
    userId=$userObjectId 1>/dev/null

  if [[ $? == 0 ]]; then
    echo "[$template] Bicep template successfully provisioned"
  else
    echo "Failed to provision the [$template] Bicep template"
    exit
  fi
else
  echo "[$apimName] API Management instance already exists in the [$apimResourceGroupName] resource group"
fi