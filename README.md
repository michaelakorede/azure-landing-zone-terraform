# Azure Landing Zone with Terraform

This repository deploys a practical starter Azure landing zone with Terraform. It gives a cloud team a repeatable foundation for workload teams: resource grouping, hub networking, subnets, network security groups, central logging, Key Vault, optional Azure Bastion, remote Terraform state, and GitHub Actions deployment.

This is a portfolio-sized implementation, not a full enterprise-scale landing zone. It is designed to be small enough to deploy and understand, while still following real-life deployment practices.

## What You Will Build

- Azure resource group for shared landing zone services
- Hub virtual network
- Workload subnet
- Shared services subnet
- `AzureBastionSubnet`
- Network security groups
- Log Analytics workspace
- Key Vault with RBAC authorization, soft delete, and purge protection
- Key Vault diagnostic settings to Log Analytics
- Optional Azure Bastion host
- Azure Storage remote state backend for Terraform
- GitHub Actions workflow using Azure OpenID Connect

## Architecture

```mermaid
flowchart LR
    Dev["Engineer or GitHub Actions"] --> TF["Terraform"]
    TF --> RG["Landing zone resource group"]
    RG --> VNET["Hub virtual network"]
    VNET --> Workload["Workload subnet"]
    VNET --> Shared["Shared services subnet"]
    VNET --> BastionSubnet["AzureBastionSubnet"]
    RG --> LAW["Log Analytics workspace"]
    RG --> KV["Key Vault"]
    KV --> Diag["Diagnostic settings"]
    Diag --> LAW
    BastionSubnet --> Bastion["Optional Azure Bastion"]
```

## Repository Structure

```text
.
├── .github/workflows/
│   ├── deploy-landing-zone.yml
│   └── terraform-validate.yml
├── scripts/
│   ├── bootstrap-tfstate.ps1
│   ├── configure-github-oidc.ps1
│   └── deploy-landing-zone.ps1
├── backend.hcl.example
├── backend.tf
├── main.tf
├── outputs.tf
├── providers.tf
├── terraform.tfvars.example
└── variables.tf
```

## Prerequisites

Install these tools:

- Azure CLI
- Terraform 1.6 or later
- Git
- PowerShell 7 or Windows PowerShell

You need Azure permissions to create:

- Resource groups
- Virtual networks, subnets, public IPs, and network security groups
- Log Analytics workspaces
- Key Vaults and diagnostic settings
- Azure Bastion if enabled
- Storage accounts and containers for Terraform state
- Microsoft Entra app registrations and role assignments if using GitHub Actions OIDC

## Step 1: Clone the Repository

```powershell
git clone https://github.com/michaelakorede/azure-landing-zone-terraform.git
cd azure-landing-zone-terraform
```

## Step 2: Sign In to Azure

```powershell
az login
az account show --output table
```

If you have multiple subscriptions, select the right one:

```powershell
az account set --subscription "<subscription-id>"
```

## Step 3: Bootstrap Remote Terraform State

For a real project, do not keep Terraform state only on your laptop. Create an Azure Storage backend:

```powershell
.\scripts\bootstrap-tfstate.ps1 -Environment dev -Location eastus
```

This script creates:

- Resource group for Terraform state
- Storage account
- Private blob container
- `backend.hcl` file for Terraform initialization

The script also prints the GitHub repository variables you need later:

- `TF_STATE_RESOURCE_GROUP`
- `TF_STATE_STORAGE_ACCOUNT`
- `TF_STATE_CONTAINER`
- `TF_STATE_KEY`

## Step 4: Deploy the Landing Zone Locally

Run the deployment script:

```powershell
.\scripts\deploy-landing-zone.ps1 `
  -Environment dev `
  -Location eastus `
  -Project alz
```

The script runs:

- `terraform init`
- `terraform fmt -recursive`
- `terraform validate`
- `terraform plan`
- `terraform apply`
- `terraform output`

It writes useful output values to `.deploy.env`.

To deploy Azure Bastion too:

```powershell
.\scripts\deploy-landing-zone.ps1 `
  -Environment dev `
  -Location eastus `
  -Project alz `
  -EnableBastion
```

To skip the apply confirmation prompt:

```powershell
.\scripts\deploy-landing-zone.ps1 -AutoApprove
```

## Step 5: Deploy Manually with Terraform

```powershell
copy terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:

```hcl
environment = "dev"
location    = "eastus"
project     = "alz"

address_space = ["10.40.0.0/16"]
enable_bastion = false
```

Initialize Terraform:

```powershell
terraform init -backend-config=backend.hcl
```

If you are only testing without remote state:

```powershell
terraform init -backend=false
```

Plan and apply:

```powershell
terraform fmt -recursive
terraform validate
terraform plan -out landing-zone.tfplan
terraform apply landing-zone.tfplan
terraform output
```

## Step 6: Review the Deployment in Azure Portal

Open [Azure Portal](https://portal.azure.com), then:

1. Go to **Resource groups**.
2. Open `rg-alz-dev-core`.
3. Confirm the virtual network exists.
4. Open the virtual network and confirm these subnets:
   - `workload`
   - `shared`
   - `AzureBastionSubnet`
5. Confirm each subnet has a network security group association.
6. Open the Log Analytics workspace.
7. Open Key Vault and confirm:
   - RBAC authorization is enabled.
   - Soft delete is enabled.
   - Purge protection is enabled.
8. Open Key Vault **Diagnostic settings** and confirm logs are sent to Log Analytics.
9. If `enable_bastion = true`, confirm Azure Bastion and its public IP exist.

## Step 7: Configure GitHub Actions Deployment

This repository includes `.github/workflows/deploy-landing-zone.yml` for GitHub Actions deployment with Azure OpenID Connect.

Run this once from your workstation:

```powershell
.\scripts\configure-github-oidc.ps1 `
  -GitHubOwner "michaelakorede" `
  -GitHubRepo "azure-landing-zone-terraform" `
  -Environment dev
```

The script creates:

- Microsoft Entra app registration
- Service principal
- Federated credential for the `main` branch
- Contributor role assignment

For production, use a narrower `-RoleAssignmentScope` instead of subscription-wide Contributor.

## Step 8: Create GitHub Secrets and Variables

In GitHub:

1. Open the repository.
2. Go to **Settings**.
3. Go to **Secrets and variables**.
4. Select **Actions**.

Create these repository secrets:

| Secret | Value |
| --- | --- |
| `AZURE_CLIENT_ID` | App/client ID from `configure-github-oidc.ps1` |
| `AZURE_TENANT_ID` | Azure tenant ID |
| `AZURE_SUBSCRIPTION_ID` | Azure subscription ID |

Create these repository variables from `bootstrap-tfstate.ps1` output:

| Variable | Value |
| --- | --- |
| `TF_STATE_RESOURCE_GROUP` | Terraform state resource group |
| `TF_STATE_STORAGE_ACCOUNT` | Terraform state storage account |
| `TF_STATE_CONTAINER` | Terraform state blob container |
| `TF_STATE_KEY` | Terraform state key, for example `azure-landing-zone-terraform/dev.tfstate` |

## Step 9: Run GitHub Actions Deployment

1. Open GitHub.
2. Go to **Actions**.
3. Select **Deploy Landing Zone**.
4. Select **Run workflow**.
5. Set environment, region, project prefix, and Bastion option.
6. Keep `auto_apply` as `false` for the first run.
7. Review the Terraform plan logs.
8. Run it again with `auto_apply` set to `true` when the plan is correct.

## Verification Commands

Show the resource group:

```powershell
az group show --name rg-alz-dev-core --output table
```

List landing zone resources:

```powershell
az resource list --resource-group rg-alz-dev-core --output table
```

Check subnets:

```powershell
az network vnet subnet list `
  --resource-group rg-alz-dev-core `
  --vnet-name vnet-alz-dev-hub `
  --output table
```

Check Key Vault:

```powershell
az keyvault show --name "<key-vault-name>" --query "{name:name, rbac:properties.enableRbacAuthorization, purgeProtection:properties.enablePurgeProtection}" --output table
```

Check Terraform outputs:

```powershell
terraform output
```

## Cost Notes

- Log Analytics charges for ingestion and retention.
- Azure Bastion has hourly and data transfer costs, so it is disabled by default.
- Key Vault and public IP resources may create small ongoing charges.
- Destroy resources when you finish testing.

## Troubleshooting

### Key Vault Name Already Exists

Key Vault names are globally unique. This project generates a suffix automatically, but if you set `key_vault_name`, choose a unique value.

### Terraform Backend Init Fails

Confirm the backend values:

```powershell
Get-Content .\backend.hcl
az storage account show --name "<storage-account-name>" --resource-group "<state-resource-group>"
```

### GitHub Actions Cannot Login to Azure

Check these values:

- `AZURE_CLIENT_ID`
- `AZURE_TENANT_ID`
- `AZURE_SUBSCRIPTION_ID`
- Federated credential subject: `repo:michaelakorede/azure-landing-zone-terraform:ref:refs/heads/main`

### Bastion Deployment Fails

Confirm `AzureBastionSubnet` exists and uses at least a `/26` subnet. This project defaults to `10.40.10.0/26`.

### Diagnostic Setting Fails

Confirm the deployment identity has permission to write diagnostic settings and Log Analytics resources.

## Cleanup

Destroy the landing zone:

```powershell
terraform destroy
```

If you also want to remove the Terraform state storage resources:

```powershell
az group delete --name rg-tfstate-dev
```

## Real-World Improvements

For production, add:

- Management group and subscription vending strategy
- Azure Policy initiatives and assignments
- Separate connectivity, identity, management, and workload subscriptions
- Firewall or secure hub design
- Private DNS zones and private endpoints
- Defender for Cloud configuration
- Centralized diagnostic settings for all production services
- Azure Monitor alerting and action groups
- Separate dev, test, and prod Terraform state keys
- Pull request approvals and required Terraform plan checks

## References

- [Azure landing zone overview](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/landing-zone/)
- [Azure landing zone design areas](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/landing-zone/design-areas)
- [Deploy Azure landing zones](https://learn.microsoft.com/azure/architecture/landing-zones/landing-zone-deploy)
- [Store Terraform state in Azure Storage](https://learn.microsoft.com/azure/developer/terraform/store-state-in-azure-storage)
- [Azure Key Vault security features](https://learn.microsoft.com/azure/key-vault/general/security-features)
- [Azure Key Vault RBAC guide](https://learn.microsoft.com/azure/key-vault/general/rbac-guide)
