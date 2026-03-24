# Authentication & Service Principal Setup Guide

**Document ID:** DOC-002
**Owner:** Endpoint Security Engineering
**Last Updated:** 2026-03-24

---

## Overview

Two service principals are required before the pipeline can operate:

| SP | Purpose | Who Provisions |
|---|---|---|
| **UTCM Service Principal** | Allows UTCM to read Intune configuration | One-time Microsoft provisioning |
| **Pipeline Service Principal** (`UTCM-Pipeline-SP`) | Allows GitHub Actions to call Graph API | Endpoint Security Engineer |

---

## Step 1: Provision the UTCM Service Principal

The UTCM service requires two Microsoft-managed service principals to be present in your tenant. These are provisioned by consenting to the UTCM application.

### 1a. Verify or add the TCM Service Principal

App ID: `03b07b79-c5bc-4b5e-9bfa-13acf4a99998`

```powershell
# Install Microsoft Graph PowerShell if needed
Install-Module Microsoft.Graph -Scope CurrentUser

Connect-MgGraph -Scopes "Application.ReadWrite.All"

# Check if already present
$sp = Get-MgServicePrincipal -Filter "appId eq '03b07b79-c5bc-4b5e-9bfa-13acf4a99998'"

if (-not $sp) {
    New-MgServicePrincipal -AppId '03b07b79-c5bc-4b5e-9bfa-13acf4a99998'
    Write-Host "TCM Service Principal created."
} else {
    Write-Host "TCM Service Principal already exists: $($sp.Id)"
}
```

### 1b. Verify the M365 Admin Services Service Principal

App ID: `6b91db1b-f05b-405a-a0b2-e3f60b28d645`

```powershell
$sp2 = Get-MgServicePrincipal -Filter "appId eq '6b91db1b-f05b-405a-a0b2-e3f60b28d645'"
if (-not $sp2) {
    Write-Warning "M365 Admin Services SP not found — this may indicate UTCM is not yet enabled for your tenant."
} else {
    Write-Host "M365 Admin Services SP present: $($sp2.Id)"
}
```

### 1c. Grant required permissions to UTCM SP

In **Entra ID > Enterprise Applications > TCM Service Principal > Permissions**, grant:

| Permission | Type |
|---|---|
| `DeviceManagementConfiguration.ReadWrite.All` | Application |
| `Group.Read.All` | Application |

---

## Step 2: Create the Pipeline Service Principal

This SP is used exclusively by GitHub Actions to manage UTCM monitors and read drift data.

### 2a. Create the App Registration

```powershell
Connect-MgGraph -Scopes "Application.ReadWrite.All", "AppRoleAssignment.ReadWrite.All"

$app = New-MgApplication -DisplayName "UTCM-Pipeline-SP" `
    -SignInAudience "AzureADMyOrg"

$sp = New-MgServicePrincipal -AppId $app.AppId

Write-Host "App ID (AZURE_CLIENT_ID): $($app.AppId)"
Write-Host "SP Object ID: $($sp.Id)"
```

### 2b. Grant API permissions

```powershell
# Get Microsoft Graph service principal
$graphSp = Get-MgServicePrincipal -Filter "appId eq '00000003-0000-0000-c000-000000000000'"

# ConfigurationMonitoring.ReadWrite.All
$monitoringRole = $graphSp.AppRoles | Where-Object { $_.Value -eq 'ConfigurationMonitoring.ReadWrite.All' }
New-MgServicePrincipalAppRoleAssignment -ServicePrincipalId $sp.Id `
    -PrincipalId $sp.Id `
    -ResourceId $graphSp.Id `
    -AppRoleId $monitoringRole.Id

# DeviceManagementConfiguration.Read.All
$deviceMgmtRole = $graphSp.AppRoles | Where-Object { $_.Value -eq 'DeviceManagementConfiguration.Read.All' }
New-MgServicePrincipalAppRoleAssignment -ServicePrincipalId $sp.Id `
    -PrincipalId $sp.Id `
    -ResourceId $graphSp.Id `
    -AppRoleId $deviceMgmtRole.Id

Write-Host "Permissions granted."
```

### 2c. Create a client secret

```powershell
$secret = Add-MgApplicationPassword -ApplicationId $app.Id `
    -PasswordCredential @{
        DisplayName = "UTCM-Pipeline-SP-Secret"
        EndDateTime = (Get-Date).AddDays(90)
    }

Write-Host "Client Secret (AZURE_CLIENT_SECRET): $($secret.SecretText)"
Write-Host "Expiry: $($secret.EndDateTime)"
Write-Host ""
Write-Host "IMPORTANT: Copy the secret now — it will not be shown again."
```

---

## Step 3: Add GitHub Secrets

In your GitHub repository, go to **Settings > Secrets and variables > Actions > New repository secret** and add:

| Secret Name | Value |
|---|---|
| `AZURE_TENANT_ID` | Your M365 tenant GUID |
| `AZURE_CLIENT_ID` | Pipeline SP App ID (from Step 2a) |
| `AZURE_CLIENT_SECRET` | Client secret value (from Step 2c) |
| `TEAMS_WEBHOOK_URL` | Incoming webhook URL from your Teams channel |

### Creating a Teams Incoming Webhook

1. In Microsoft Teams, go to the target channel
2. Click **...** > **Connectors**
3. Search for **Incoming Webhook** > **Configure**
4. Name it `UTCM Drift Alerts` and copy the webhook URL
5. Paste into the `TEAMS_WEBHOOK_URL` GitHub Secret

---

## Step 4: Secret Rotation Policy

- Client secret expires every **90 days**
- The `monitor-health-report.yml` workflow alerts **14 days before expiry** via Teams
- To rotate:
  1. Create a new secret in Entra ID (Step 2c)
  2. Update `AZURE_CLIENT_SECRET` in GitHub Secrets
  3. Verify next workflow run succeeds
  4. Delete the old secret from Entra ID

---

## Permissions Summary

| SP | Permission | Type | Scope |
|---|---|---|---|
| UTCM SP | `DeviceManagementConfiguration.ReadWrite.All` | Application | Tenant |
| UTCM SP | `Group.Read.All` | Application | Tenant |
| Pipeline SP | `ConfigurationMonitoring.ReadWrite.All` | Application | Tenant |
| Pipeline SP | `DeviceManagementConfiguration.Read.All` | Application | Tenant |
