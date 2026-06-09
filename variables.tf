variable "environment" {
  description = "Environment name used in resource naming."
  type        = string
  default     = "dev"
}

variable "location" {
  description = "Azure region for the landing zone resources."
  type        = string
  default     = "eastus"
}

variable "project" {
  description = "Short project name used in resource naming."
  type        = string
  default     = "alz"
}

variable "address_space" {
  description = "CIDR range for the hub virtual network."
  type        = list(string)
  default     = ["10.40.0.0/16"]
}

variable "key_vault_name" {
  description = "Optional globally unique Key Vault name. Leave null to generate one."
  type        = string
  default     = null
}

variable "log_retention_in_days" {
  description = "Retention period for the Log Analytics workspace."
  type        = number
  default     = 30
}

variable "enable_key_vault_diagnostics" {
  description = "Send Key Vault audit logs and metrics to Log Analytics."
  type        = bool
  default     = true
}

variable "enable_bastion" {
  description = "Deploy Azure Bastion into AzureBastionSubnet. Disabled by default to control cost."
  type        = bool
  default     = false
}

variable "subnets" {
  description = "Subnet definitions for the landing zone hub network."
  type = map(object({
    address_prefixes = list(string)
  }))
  default = {
    workload = {
      address_prefixes = ["10.40.1.0/24"]
    }
    shared = {
      address_prefixes = ["10.40.2.0/24"]
    }
    AzureBastionSubnet = {
      address_prefixes = ["10.40.10.0/26"]
    }
  }
}

variable "tags" {
  description = "Common tags applied to all supported resources."
  type        = map(string)
  default = {
    owner      = "cloud-platform"
    costCenter = "portfolio"
  }
}
