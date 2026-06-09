param(
    [string]$Environment = "dev",
    [string]$Location = "eastus",
    [string]$Project = "alz",
    [switch]$EnableBastion,
    [switch]$AutoApprove
)

$ErrorActionPreference = "Stop"
$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$planFile = "landing-zone-$Environment.tfplan"
$envFile = Join-Path $repoRoot ".deploy.env"

az account show --only-show-errors | Out-Null

Push-Location $repoRoot
try {
    if (Test-Path "backend.hcl") {
        terraform init -backend-config="backend.hcl"
    }
    else {
        terraform init -backend=false
    }

    terraform fmt -recursive
    terraform validate
    terraform plan `
        -var "environment=$Environment" `
        -var "location=$Location" `
        -var "project=$Project" `
        -var "enable_bastion=$($EnableBastion.IsPresent.ToString().ToLowerInvariant())" `
        -out $planFile

    if ($AutoApprove) {
        terraform apply -auto-approve $planFile
    }
    else {
        terraform apply $planFile
    }

    $outputs = terraform output -json | ConvertFrom-Json
    @(
        "LANDING_ZONE_RESOURCE_GROUP=$($outputs.resource_group_name.value)"
        "HUB_VNET_ID=$($outputs.hub_virtual_network_id.value)"
        "LOG_ANALYTICS_WORKSPACE_ID=$($outputs.log_analytics_workspace_id.value)"
        "KEY_VAULT_NAME=$($outputs.key_vault_name.value)"
        "KEY_VAULT_URI=$($outputs.key_vault_uri.value)"
    ) | Set-Content -Path $envFile -Encoding utf8

    Write-Host "Deployment values written to $envFile"
}
finally {
    Pop-Location
}

