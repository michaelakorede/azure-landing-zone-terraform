locals {
  name_prefix = "${var.project}-${var.environment}"

  common_tags = merge(var.tags, {
    environment = var.environment
    managedBy   = "terraform"
    workload    = "landing-zone"
  })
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
  for_each            = var.subnets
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
  for_each                  = var.subnets
  subnet_id                 = azurerm_subnet.hub[each.key].id
  network_security_group_id = azurerm_network_security_group.subnet[each.key].id
}

resource "azurerm_log_analytics_workspace" "platform" {
  name                = "log-${local.name_prefix}-platform"
  location            = azurerm_resource_group.landing_zone.location
  resource_group_name = azurerm_resource_group.landing_zone.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = local.common_tags
}

resource "azurerm_key_vault" "platform" {
  name                       = "kv-${var.project}-${var.environment}-001"
  location                   = azurerm_resource_group.landing_zone.location
  resource_group_name        = azurerm_resource_group.landing_zone.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  soft_delete_retention_days = 7
  purge_protection_enabled   = true
  enable_rbac_authorization  = true
  tags                       = local.common_tags
}

data "azurerm_client_config" "current" {}

