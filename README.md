# Azure Landing Zone with Terraform

This project builds a small Azure landing zone foundation using Terraform. It is designed to show how an organization can create a repeatable base for workloads before application teams deploy anything.

## What It Deploys

- Resource group with consistent tags
- Hub virtual network
- Workload, shared services, and Azure Bastion subnets
- Network security groups with least-open defaults
- Log Analytics workspace
- Key Vault configured for RBAC authorization

## Architecture

```mermaid
flowchart LR
    DevOps["Terraform pipeline"] --> RG["Landing zone resource group"]
    RG --> VNET["Hub virtual network"]
    VNET --> Workload["Workload subnet"]
    VNET --> Shared["Shared services subnet"]
    VNET --> Bastion["AzureBastionSubnet"]
    RG --> LAW["Log Analytics workspace"]
    RG --> KV["Key Vault"]
```

## Quick Start

```powershell
az login
terraform init
terraform fmt -recursive
terraform validate
terraform plan -out landing-zone.tfplan
terraform apply landing-zone.tfplan
```

## Portfolio Talking Points

- Uses variables and locals to keep naming and tagging consistent.
- Separates network ranges by workload purpose.
- Enables observability early with a central Log Analytics workspace.
- Uses RBAC-based Key Vault access instead of legacy access policies.

