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

