locals {
  name_prefix = "${var.project}-${var.environment}"
  key_vault_name = var.key_vault_name != null ? var.key_vault_name : substr(
    replace("kv-${var.project}-${var.environment}-${random_string.suffix.result}", "_", "-"),
    0,
    24
  )
  nsg_subnets = {
    for name, subnet in var.subnets : name => subnet
    if !(var.enable_bastion && name == "AzureBastionSubnet")
  }

  common_tags = merge(var.tags, {
    environment = var.environment
    managedBy   = "terraform"
    workload    = "landing-zone"
  })
}

resource "random_string" "suffix" {
  length  = 5
  lower   = true
  numeric = true
  special = false
  upper   = false
}

resource "azurerm_resource_group" "landing_zone" {
  name     = "rg-${local.name_prefix}-core"
  location = var.location
  tags     = local.common_tags
}

resource "azurerm_virtual_network" "hub" {
  name                = "vnet-${local.name_prefix}-hub"
  location            = azurerm_resource_group.landing_zone.location
  resource_group_name = azurerm_resource_group.landing_zone.name
  address_space       = var.address_space
  tags                = local.common_tags
}

resource "azurerm_network_security_group" "subnet" {
  for_each            = local.nsg_subnets
  name                = "nsg-${local.name_prefix}-${lower(each.key)}"
  location            = azurerm_resource_group.landing_zone.location
  resource_group_name = azurerm_resource_group.landing_zone.name
  tags                = local.common_tags

  security_rule {
    name                       = "deny-internet-inbound"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet" "hub" {
  for_each             = var.subnets
  name                 = each.key
  resource_group_name  = azurerm_resource_group.landing_zone.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = each.value.address_prefixes
}

resource "azurerm_subnet_network_security_group_association" "hub" {
  for_each                  = local.nsg_subnets
  subnet_id                 = azurerm_subnet.hub[each.key].id
  network_security_group_id = azurerm_network_security_group.subnet[each.key].id
}

resource "azurerm_log_analytics_workspace" "platform" {
  name                = "log-${local.name_prefix}-platform"
  location            = azurerm_resource_group.landing_zone.location
  resource_group_name = azurerm_resource_group.landing_zone.name
  sku                 = "PerGB2018"
  retention_in_days   = var.log_retention_in_days
  tags                = local.common_tags
}

resource "azurerm_key_vault" "platform" {
  name                       = local.key_vault_name
  location                   = azurerm_resource_group.landing_zone.location
  resource_group_name        = azurerm_resource_group.landing_zone.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  soft_delete_retention_days = 7
  purge_protection_enabled   = true
  enable_rbac_authorization  = true
  tags                       = local.common_tags
}

resource "azurerm_monitor_diagnostic_setting" "key_vault" {
  count                      = var.enable_key_vault_diagnostics ? 1 : 0
  name                       = "diag-${local.name_prefix}-key-vault"
  target_resource_id         = azurerm_key_vault.platform.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.platform.id

  enabled_log {
    category = "AuditEvent"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}

resource "azurerm_public_ip" "bastion" {
  count               = var.enable_bastion ? 1 : 0
  name                = "pip-${local.name_prefix}-bastion"
  location            = azurerm_resource_group.landing_zone.location
  resource_group_name = azurerm_resource_group.landing_zone.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = local.common_tags
}

resource "azurerm_bastion_host" "platform" {
  count               = var.enable_bastion ? 1 : 0
  name                = "bas-${local.name_prefix}-platform"
  location            = azurerm_resource_group.landing_zone.location
  resource_group_name = azurerm_resource_group.landing_zone.name
  sku                 = "Basic"
  tags                = local.common_tags

  ip_configuration {
    name                 = "configuration"
    subnet_id            = azurerm_subnet.hub["AzureBastionSubnet"].id
    public_ip_address_id = azurerm_public_ip.bastion[0].id
  }
}

data "azurerm_client_config" "current" {}
